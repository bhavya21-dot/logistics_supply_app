# functions/main.py
#
# Cloud Function triggered by Firestore document creation:
# artifacts/{appId}/users/{userId}/shipments/{shipmentId}
#
# Reads environment variables:
#   GOOGLE_GEOCODING_API_KEY
#   GOOGLE_ROUTES_API_KEY
#
# Deploy with:
#   firebase deploy --only functions

import datetime
import logging
import math
import os
import sys
from typing import Any, Dict, Optional

import firebase_admin
import requests
from firebase_admin import firestore
from firebase_functions import firestore_fn

firebase_admin.initialize_app()

logging.basicConfig(
    level=logging.INFO,
    stream=sys.stdout,
    format="%(asctime)s - %(levelname)s - %(message)s",
)
logger = logging.getLogger(__name__)

GOOGLE_GEOCODING_API_KEY = os.getenv("GOOGLE_GEOCODING_API_KEY")
GOOGLE_ROUTES_API_KEY = os.getenv("GOOGLE_ROUTES_API_KEY")

GOOGLE_GEOCODE_URL = "https://maps.googleapis.com/maps/api/geocode/json"
GOOGLE_ROUTES_URL = "https://routes.googleapis.com/directions/v2:computeRoutes"


# Geocoding
# -------------------------------------------------------------------------
def get_coordinates_for_address(address: str, api_key: Optional[str]) -> Optional[Dict[str, float]]:
    """Geocodes a country name to get its latitude and longitude."""
    if not api_key or not address:
        logger.warning("Geocoding skipped: missing key or address")
        return None

    params = {"address": address, "key": api_key}
    try:
        resp = requests.get(GOOGLE_GEOCODE_URL, params=params, timeout=10)
        resp.raise_for_status()
        data = resp.json()

        if data.get("status") == "OK" and data.get("results"):
            loc = data["results"][0]["geometry"]["location"]
            return {"latitude": loc["lat"], "longitude": loc["lng"]}

        logger.warning(f"Geocoding failed for '{address}'. Status: {data.get('status')}")
        return None
    except requests.RequestException as e:
        logger.error(f"Geocoding request error: {e}")
        return None

def get_country_from_coords(lat: float, lng: float, api_key: Optional[str]) -> str:
    if not api_key:
        logger.warning("Reverse geocoding skipped: missing key.")
        return "Unknown"
    
    params = {"latlng": f"{lat},{lng}", "key": api_key, "result_type": "country"}
    try:
        resp = requests.get(GOOGLE_GEOCODE_URL, params=params, timeout=10)
        resp.raise_for_status()
        data = resp.json()
        
        if data.get("status") == "OK" and data.get("results"):
            for component in data["results"][0].get("address_components", []):
                if "country" in component["types"]:
                    return component.get("long_name", "Unknown")
        return "Unknown"
    except requests.RequestException as e:
        logger.error(f"Reverse geocoding error: {e}")
        return "Unknown"

# Distance helpers
# -------------------------------------------------------------------------
def haversine_distance(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    """Calculates the distance between two lat/lng coordinates using the Haversine formula."""
    R = 6371000  # metres
    φ1, φ2 = math.radians(lat1), math.radians(lat2)
    Δφ = math.radians(lat2 - lat1)
    Δλ = math.radians(lon2 - lon1)

    a = math.sin(Δφ / 2) ** 2 + math.cos(φ1) * math.cos(φ2) * math.sin(Δλ / 2) ** 2
    c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))
    return R * c

# Google Routes API (Road)
# -------------------------------------------------------------------------
def get_real_route_option(
    origin_lat: float,
    origin_lng: float,
    destination_lat: float,
    destination_lng: float,
    api_key: Optional[str],
) -> Optional[Dict[str, Any]]:
    """Calls Google Routes API for a real road route."""
    if not api_key:
        logger.warning("Routes API key missing")
        return None

    headers = {
        "Content-Type": "application/json",
        "X-Goog-Api-Key": api_key,
        "X-Goog-FieldMask": "routes.duration,routes.distanceMeters,routes.polyline.encodedPolyline",
    }

    departure_time = (
        datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(seconds=30)
    ).isoformat(timespec="seconds")

    body = {
        "origin": {
            "location": {"latLng": {"latitude": origin_lat, "longitude": origin_lng}}
        },
        "destination": {
            "location": {"latLng": {"latitude": destination_lat, "longitude": destination_lng}}
        },
        "travelMode": "DRIVE",
        "routingPreference": "TRAFFIC_AWARE",
        "departureTime": departure_time,
        "computeAlternativeRoutes": False,
        "languageCode": "en-US",
        "units": "METRIC",
    }

    try:
        resp = requests.post(GOOGLE_ROUTES_URL, headers=headers, json=body, timeout=15)
        resp.raise_for_status()
        data = resp.json()

        if data.get("routes"):
            route = data["routes"][0]
            return {
                "distance": route.get("distanceMeters"),
                "duration": route.get("duration"),
                "polyline": route.get("polyline", {}).get("encodedPolyline"),
                "source": "Google Routes API (Road)",
            }
        logger.warning("No routes returned from Google")
        return None
    except requests.RequestException as e:
        logger.error(f"Routes API error: {e}")
        return None

# -------------------------------------------------------------------------
# Simulated fallback
def get_simulated_route_option(
    mode_of_transport: str,
    origin_coords: Dict[str, float],
    destination_coords: Dict[str, float],
) -> Dict[str, Any]:
    distance_m = haversine_distance(
        origin_coords["latitude"],
        origin_coords["longitude"],
        destination_coords["latitude"],
        destination_coords["longitude"],
    )

    speeds_mps = {
        "Flight": 250,
        "Train": 22.2,
        "Seaway": 8.33,
        "Road": 22.2,
    }
    speed = speeds_mps.get(mode_of_transport, 5.56)
    duration_s = int(distance_m / speed)

    return {
        "distance": int(distance_m),
        "duration": f"{duration_s}s",
        "polyline": "straight_line_polyline",
        "source": f"Simulated ({mode_of_transport})",
    }

# -------------------------------------------------------------------------
# Cloud Function trigger
# -------------------------------------------------------------------------
@firestore_fn.on_document_created(
    document="artifacts/{appId}/users/{userId}/shipments/{shipmentId}"
)
def on_new_shipment_created(
    event: firestore_fn.Event[firestore_fn.DocumentSnapshot],
) -> None:
    """
    Triggers when a new shipment is created and populates the routeSegments
    with real or simulated data for each segment.
    """
    logger.info("=== SHIPMENT PROCESSING STARTED ===")

    db = firestore.client()
    shipment_ref = event.data.reference
    data = event.data.to_dict()

    # Debug: Log the actual data structure
    logger.info(f"Shipment data keys: {list(data.keys())}")
    if "availableRoutes" in data:
        logger.info(f"AvailableRoutes keys: {list(data['availableRoutes'].keys())}")
        if "shortestPath" in data["availableRoutes"]:
            logger.info(f"ShortestPath type: {type(data['availableRoutes']['shortestPath'])}")
            logger.info(f"ShortestPath content: {data['availableRoutes']['shortestPath']}")
            if isinstance(data['availableRoutes']['shortestPath'], list):
                logger.info(f"ShortestPath length: {len(data['availableRoutes']['shortestPath'])}")
                if len(data['availableRoutes']['shortestPath']) > 0:
                    logger.info(f"First segment keys: {list(data['availableRoutes']['shortestPath'][0].keys())}")
    
    # Prefer new structure from Flutter app: availableRoutes.shortestPath
    # The Flutter app saves shortestPath as a direct list, not nested under 'segments'
    segments_raw = (
        data.get("availableRoutes", {})
            .get("shortestPath", [])
        or data.get("routeSegments", [])
    )
    
    logger.info(f"Segments raw type: {type(segments_raw)}")
    logger.info(f"Segments raw length: {len(segments_raw) if isinstance(segments_raw, list) else 'NOT_LIST'}")
    
    if not segments_raw:
        logger.error("No segments found in shipment data. Exiting.")
        logger.error(f"AvailableRoutes: {data.get('availableRoutes', 'NOT_FOUND')}")
        logger.error(f"RouteSegments: {data.get('routeSegments', 'NOT_FOUND')}")
        shipment_ref.update({"status": "error_no_segments"})
        return

    processed_segments = []
    has_real_route = False
    shipment_scope = data.get("shipmentScope", "Global")

    # Process each segment individually for shortestPath (based on provided modes)
    for segment_data in segments_raw:
        start_coords = segment_data.get("startLocation")
        end_coords = segment_data.get("endLocation")
        mode = segment_data.get("modeOfTransport", "Road")

        if not start_coords or not end_coords:
            logger.error(f"Missing start or end coordinates for a segment.")
            processed_segments.append({
                "startCountryName": segment_data.get("startCountryName", "Unknown"),
                "endCountryName": segment_data.get("endCountryName", "Unknown"),
                "providerName": "Error",
                "providerId": "auto_generated",
                "routeDescription": "Error processing segment",
                "estimatedCost": 0.0,
                "estimatedTurns": 0,
                "estimatedDeliveryTime": datetime.datetime.now(datetime.timezone.utc),
                "modeOfTransport": mode,
                "startLocation": start_coords or {},
                "endLocation": end_coords or {},
                "distance": 0.0,
            })
            continue

        start_lat = start_coords.get("latitude")
        start_lng = start_coords.get("longitude")
        end_lat = end_coords.get("latitude")
        end_lng = end_coords.get("longitude")

        route_info = None
        # For local shipments (India Metros), we still prefer a real road route when possible.
        if mode == "Road" and GOOGLE_ROUTES_API_KEY:
            route_info = get_real_route_option(start_lat, start_lng, end_lat, end_lng, GOOGLE_ROUTES_API_KEY)
            if route_info:
                has_real_route = True
        
        if not route_info:
            route_info = get_simulated_route_option(mode, start_coords, end_coords)

        # Create a new dictionary for the processed segment, including country names
        processed_segments.append({
            "providerName": route_info["source"],
            "providerId": "auto_generated",
            "routeDescription": route_info["polyline"],
            "estimatedCost": route_info["distance"] * 0.001,
            "estimatedTurns": 0,
            "estimatedDeliveryTime": datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(seconds=int(route_info["duration"].rstrip("s"))),
            "modeOfTransport": mode,
            "startLocation": start_coords,
            "endLocation": end_coords,
            "distance": route_info["distance"],
            "startCountryName": segment_data.get("startCountryName", "Unknown"),
            "endCountryName": segment_data.get("endCountryName", "Unknown"),
        })

    # --- Build safestPath using a simple risk heuristic ---
    def choose_safest_mode(distance_m: float, scope: str) -> str:
        # Lower risk preferred: Flight < Train < Seaway < Road
        if scope == "India Metros":
            if distance_m >= 800_000:
                return "Flight"
            return "Train"
        # Global heuristic
        if distance_m >= 1_500_000:
            return "Flight"
        if distance_m >= 300_000:
            return "Train"
        return "Road"

    safest_segments = []
    for seg in processed_segments:
        start_coords = seg.get("startLocation")
        end_coords = seg.get("endLocation")
        # compute safest mode by distance and scope
        distance_m = seg.get("distance") or haversine_distance(
            start_coords.get("latitude"), start_coords.get("longitude"),
            end_coords.get("latitude"), end_coords.get("longitude")
        )
        safest_mode = choose_safest_mode(distance_m, shipment_scope)

        route_info = None
        if safest_mode == "Road" and GOOGLE_ROUTES_API_KEY:
            route_info = get_real_route_option(
                start_coords["latitude"], start_coords["longitude"],
                end_coords["latitude"], end_coords["longitude"],
                GOOGLE_ROUTES_API_KEY,
            )
            if route_info:
                has_real_route = True
        if not route_info:
            route_info = get_simulated_route_option(safest_mode, start_coords, end_coords)

        safest_segments.append({
            "providerName": route_info["source"],
            "providerId": "auto_generated",
            "routeDescription": route_info["polyline"],
            "estimatedCost": route_info["distance"] * 0.001,
            "estimatedTurns": 0,
            "estimatedDeliveryTime": datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(seconds=int(route_info["duration"].rstrip("s"))),
            "modeOfTransport": safest_mode,
            "startLocation": start_coords,
            "endLocation": end_coords,
            "distance": route_info["distance"],
            "startCountryName": seg.get("startCountryName", "Unknown"),
            "endCountryName": seg.get("endCountryName", "Unknown"),
        })

    # Update the entire shipment document using availableRoutes structure expected by the app
    new_status = "route_found" if has_real_route else "simulated_route_used"

    # Start from existing availableRoutes if present to avoid overwriting unrelated fields
    existing_available_routes = data.get("availableRoutes") or {}
    shortest_path = existing_available_routes.get("shortestPath", {})
    safest_path = existing_available_routes.get("safestPath", {})

    # Update shortestPath.segments with processed segments
    shortest_path = processed_segments

    # Update safestPath.segments with heuristic output
    safest_path = safest_segments

    updated_available_routes = {
        "shortestPath": {"segments": shortest_path},
        "safestPath": {"segments": safest_path},
    }

    shipment_ref.update({
        "availableRoutes": updated_available_routes,
        "status": new_status,
        # preserve scope for analytics/filters; function is scope-aware but does not change it
        "shipmentScope": shipment_scope,
    })

    logger.info("=== SHIPMENT PROCESSING FINISHED ===")
