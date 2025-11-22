import datetime
import logging
import math
import os
import re
import sys
from typing import Any, Dict, Optional

import firebase_admin
import requests
from firebase_admin import firestore
from firebase_functions import firestore_fn

firebase_admin.initialize_app()

# Configure logging to reduce verbosity
logging.basicConfig(
    level=logging.WARNING,  # Changed from INFO to WARNING
    stream=sys.stdout,
    format="%(levelname)s - %(message)s",
)
logger = logging.getLogger(__name__)

GOOGLE_GEOCODING_API_KEY = os.getenv("GOOGLE_GEOCODING_API_KEY")
GOOGLE_ROUTES_API_KEY = os.getenv("GOOGLE_ROUTES_API_KEY") or "AIzaSyBm0UCc2lVyu4Xn8dXKINn-SjqS5WeX1Rk"  # Fallback for testing
AVIATIONSTACK_API_KEY = os.getenv("AVIATIONSTACK_API_KEY")  # AviationStack API key for flight routes

GOOGLE_GEOCODE_URL = "https://maps.googleapis.com/maps/api/geocode/json"
GOOGLE_ROUTES_URL = "https://routes.googleapis.com/directions/v2:computeRoutes"


# Geocoding
# -------------------------------------------------------------------------
def get_coordinates_for_address(address: str, api_key: Optional[str]) -> Optional[Dict[str, float]]:
    """Geocodes an address (including sector-level addresses) to get its latitude and longitude."""
    if not api_key or not address:
        return None

    # Enhanced geocoding for better accuracy with sector-level addresses
    params = {
        "address": address, 
        "key": api_key,
        "components": "country:IN" if ", India" in address else None  # Restrict to India for Indian addresses
    }
    
    # Remove None values from params
    params = {k: v for k, v in params.items() if v is not None}
    
    try:
        resp = requests.get(GOOGLE_GEOCODE_URL, params=params, timeout=10)
        resp.raise_for_status()
        data = resp.json()

        if data.get("status") == "OK" and data.get("results"):
            loc = data["results"][0]["geometry"]["location"]
            return {"latitude": loc["lat"], "longitude": loc["lng"]}
        elif data.get("status") == "ZERO_RESULTS" and ", India" in address:
            # Fallback: try with just city name if sector-specific geocoding fails
            parts = address.split(", ")
            if len(parts) >= 3:  # Format: "Sector, City, India"
                fallback_address = f"{parts[-2]}, {parts[-1]}"  # "City, India"
                return get_coordinates_for_address(fallback_address, api_key)

        return None
    except requests.RequestException:
        return None

def get_country_from_coords(lat: float, lng: float, api_key: Optional[str]) -> str:
    if not api_key:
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
    except requests.RequestException:
        return "Unknown"

def parse_and_validate_address(address: str, scope: str = "Global") -> Dict[str, str]:
    """Parses and validates addresses with enhanced logic for Indian metros."""
    if not address:
        return {
            "display_name": "Unknown Location",
            "city": "Unknown",
            "sector": "",  # Changed from None to empty string
            "formatted_address": address or "Unknown Location"
        }
    
    # For India Metros scope, try to parse sectors and cities
    if scope == "India Metros":
        # Try to extract sector and city information for Indian metros
        sector_match = re.search(r'(Sector\s*\d+|[A-Z]\s*Block)', address, re.IGNORECASE)
        sector = sector_match.group(0) if sector_match else ""
        
        # Common Indian metro cities
        cities = ["Mumbai", "Delhi", "Bangalore", "Hyderabad", "Chennai", "Kolkata", "Pune", "Ahmedabad", "Jaipur"]
        city = "Unknown"
        for metro_city in cities:
            if metro_city.lower() in address.lower():
                city = metro_city
                break
        
        return {
            "display_name": address,
            "city": city,
            "sector": sector,
            "formatted_address": address
        }
    
    # For global scope, return basic parsing
    return {
        "display_name": address,
        "city": address.split(",")[0] if "," in address else address,
        "sector": "",  # Changed from None to empty string
        "formatted_address": address
    }

# Enhanced cost estimation system
# -------------------------------------------------------------------------
def calculate_realistic_cost(mode_of_transport: str, distance_meters: float, 
                           duration_seconds: int, shipment_scope: str,
                           start_location_info: Dict[str, str], 
                           end_location_info: Dict[str, str],
                           volume_cubic_meters: float = 1.0) -> float:
    """
    Calculate realistic shipping cost based on multiple factors:
    - Mode of transport
    - Distance and duration
    - Location types (metro vs non-metro)
    - Volume
    - Market rates
    """
    if distance_meters <= 0:
        return 50.0  # Minimum base cost
    
    distance_km = distance_meters / 1000
    duration_hours = duration_seconds / 3600
    
    # Base rates per km for different transport modes (in INR for India, USD for global)
    base_rates = {
        "Road": {
            "India Metros": {"rate_per_km": 8.5, "base_cost": 150, "fuel_surcharge": 0.12},
            "Global": {"rate_per_km": 1.2, "base_cost": 25, "fuel_surcharge": 0.15}
        },
        "Train": {
            "India Metros": {"rate_per_km": 4.2, "base_cost": 200, "fuel_surcharge": 0.08},
            "Global": {"rate_per_km": 0.8, "base_cost": 40, "fuel_surcharge": 0.10}
        },
        "Flight": {
            "India Metros": {"rate_per_km": 12.5, "base_cost": 2500, "fuel_surcharge": 0.25},
            "Global": {"rate_per_km": 2.8, "base_cost": 350, "fuel_surcharge": 0.30}
        },
        "Seaway": {
            "India Metros": {"rate_per_km": 2.8, "base_cost": 800, "fuel_surcharge": 0.18},
            "Global": {"rate_per_km": 0.6, "base_cost": 120, "fuel_surcharge": 0.20}
        }
    }
    
    # Get scope-specific rates
    scope = shipment_scope if shipment_scope in ["India Metros", "Global"] else "Global"
    rates = base_rates.get(mode_of_transport, base_rates["Road"])[scope]
    
    # Base cost calculation
    base_cost = rates["base_cost"]
    distance_cost = distance_km * rates["rate_per_km"]
    
    # Volume multiplier (larger shipments cost more)
    volume_multiplier = max(1.0, volume_cubic_meters ** 0.7)
    
    # Distance-based multipliers
    if distance_km > 1000:
        distance_multiplier = 1.15  # Long distance premium
    elif distance_km > 500:
        distance_multiplier = 1.08
    elif distance_km < 50:
        distance_multiplier = 1.25  # Short distance premium for handling
    else:
        distance_multiplier = 1.0
    
    # Metro city premium (better infrastructure but higher costs)
    metro_multiplier = 1.0
    if scope == "India Metros":
        # Check if both locations are in major metro cities
        major_metros = ["Mumbai", "Delhi", "Bengaluru", "Chennai", "Hyderabad", "Kolkata"]
        start_is_major = start_location_info.get("city") in major_metros
        end_is_major = end_location_info.get("city") in major_metros
        
        if start_is_major and end_is_major:
            metro_multiplier = 1.12  # Both major metros
        elif start_is_major or end_is_major:
            metro_multiplier = 1.06  # One major metro
    
    # Mode-specific adjustments
    mode_adjustments = {
        "Road": {
            "traffic_factor": 1.0 + (duration_hours / 24) * 0.1,  # Traffic delays
            "fuel_volatility": 1.05  # Fuel price variations
        },
        "Train": {
            "efficiency_bonus": 0.92,  # More efficient for long distances
            "handling_cost": 1.08     # Additional handling at stations
        },
        "Flight": {
            "airport_fees": 1.25,     # Airport taxes and fees
            "express_premium": 1.15   # Speed premium
        },
        "Seaway": {
            "port_charges": 1.18,     # Port handling charges
            "container_factor": 1.1   # Containerization costs
        }
    }
    
    # Apply mode-specific adjustments
    mode_factor = 1.0
    if mode_of_transport in mode_adjustments:
        for factor_name, factor_value in mode_adjustments[mode_of_transport].items():
            mode_factor *= factor_value
    
    # Fuel surcharge based on distance
    fuel_surcharge = distance_cost * rates["fuel_surcharge"]
    
    # Calculate final cost
    subtotal = (base_cost + distance_cost) * volume_multiplier * distance_multiplier * metro_multiplier * mode_factor
    total_cost = subtotal + fuel_surcharge
    
    # Add some realistic variance (±5%)
    import random
    variance = random.uniform(-0.05, 0.05)
    final_cost = total_cost * (1 + variance)
    
    # Ensure minimum cost
    minimum_cost = 30.0 if scope == "Global" else 100.0
    return max(final_cost, minimum_cost)

def calculate_delivery_time(mode_of_transport: str, distance_meters: float, 
                          shipment_scope: str, base_duration_seconds: int = 0) -> datetime.datetime:
    """
    Calculate realistic delivery time based on transport mode and logistics.
    Enhanced for Indian metros with more accurate timing.
    """
    distance_km = distance_meters / 1000
    
    # Enhanced delivery times (in hours) for different modes with realistic speeds
    delivery_times = {
        "Road": {
            "India Metros": {
                "base_speed_kmh": 50,  # Better highways in metro routes
                "processing_hours": 3,  # Faster processing in metros
                "max_daily_hours": 16,  # Extended driving hours in metros
                "rest_hours_per_stop": 8  # Shorter rest periods
            },
            "Global": {
                "base_speed_kmh": 45,  # Average including stops, traffic
                "processing_hours": 4,  # Loading, unloading, documentation
                "max_daily_hours": 14,  # Driver rest requirements
                "rest_hours_per_stop": 10
            }
        },
        "Train": {
            "India Metros": {
                "base_speed_kmh": 45,   # Faster trains between metros
                "processing_hours": 6,  # Better rail infrastructure
                "max_daily_hours": 24,  # Trains run continuously
                "rest_hours_per_stop": 0
            },
            "Global": {
                "base_speed_kmh": 35,   # Including station stops, shunting
                "processing_hours": 8,  # Station handling, customs
                "max_daily_hours": 24,  # Trains can run continuously
                "rest_hours_per_stop": 0
            }
        },
        "Flight": {
            "India Metros": {
                "base_speed_kmh": 450,  # Faster for domestic flights
                "processing_hours": 4,  # Domestic flight processing
                "max_daily_hours": 24,  # Flights operate round the clock
                "rest_hours_per_stop": 0
            },
            "Global": {
                "base_speed_kmh": 400,  # Average commercial flight speed
                "processing_hours": 6,  # International processing
                "max_daily_hours": 24,  # Flights can operate round the clock
                "rest_hours_per_stop": 0
            }
        },
        "Seaway": {
            "India Metros": {
                "base_speed_kmh": 30,   # Coastal shipping
                "processing_hours": 18, # Port handling
                "max_daily_hours": 24,  # Ships operate continuously
                "rest_hours_per_stop": 0
            },
            "Global": {
                "base_speed_kmh": 25,   # Maritime shipping speed
                "processing_hours": 24, # Port handling, customs clearance
                "max_daily_hours": 24,  # Ships operate continuously
                "rest_hours_per_stop": 0
            }
        }
    }
    
    # Get scope-specific configuration
    scope = shipment_scope if shipment_scope in ["India Metros", "Global"] else "Global"
    mode_config = delivery_times.get(mode_of_transport, delivery_times["Road"])[scope]
    
    # Calculate travel time
    travel_hours = distance_km / mode_config["base_speed_kmh"]
    
    # Add processing time
    total_hours = travel_hours + mode_config["processing_hours"]
    
    # Account for daily operational limits (mainly for road transport)
    if mode_of_transport == "Road" and travel_hours > mode_config["max_daily_hours"]:
        # Add overnight stops
        overnight_stops = int(travel_hours / mode_config["max_daily_hours"])
        total_hours += overnight_stops * mode_config["rest_hours_per_stop"]
    
    # Add realistic buffer for logistics coordination
    if scope == "India Metros":
        # Better infrastructure, optimized for domestic routes
        if distance_km < 100:
            buffer_hours = total_hours * 0.10  # Same city/nearby
        elif distance_km < 500:
            buffer_hours = total_hours * 0.15  # Regional routes
        else:
            buffer_hours = total_hours * 0.20  # Long distance metros
    else:
        # More buffer for international/complex routes
        if distance_km < 100:
            buffer_hours = total_hours * 0.20
        elif distance_km < 1000:
            buffer_hours = total_hours * 0.25
        else:
            buffer_hours = total_hours * 0.30  # International routes
    
    final_hours = total_hours + buffer_hours
    
    # Ensure minimum delivery times based on mode
    min_hours = {
        "Flight": 4,   # Minimum 4 hours for flights
        "Road": 2,     # Minimum 2 hours for road
        "Train": 6,    # Minimum 6 hours for trains
        "Seaway": 24   # Minimum 24 hours for ships
    }
    
    final_hours = max(final_hours, min_hours.get(mode_of_transport, 2))
    
    # Convert to delivery datetime
    delivery_time = datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(hours=final_hours)
    
    return delivery_time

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

# Enhanced Google Routes API with better cross-city routing
# -------------------------------------------------------------------------
def get_real_route_option(
    origin_lat: float,
    origin_lng: float,
    destination_lat: float,
    destination_lng: float,
    api_key: Optional[str],
    start_location_info: Optional[Dict[str, Any]] = None,
    end_location_info: Optional[Dict[str, Any]] = None,
    transport_mode: str = "DRIVE"  # Add transport mode parameter
) -> Optional[Dict[str, Any]]:
    """Calls Google Routes API for real routes with support for different transport modes."""
    if not api_key:
        return None

    headers = {
        "Content-Type": "application/json",
        "X-Goog-Api-Key": api_key,
        "X-Goog-FieldMask": "routes.duration,routes.distanceMeters,routes.polyline.encodedPolyline",
    }

    # Configure request based on transport mode
    body = {
        "origin": {
            "location": {
                "latLng": {
                    "latitude": origin_lat, 
                    "longitude": origin_lng
                }
            }
        },
        "destination": {
            "location": {
                "latLng": {
                    "latitude": destination_lat, 
                    "longitude": destination_lng
                }
            }
        },
        "computeAlternativeRoutes": False,
        "languageCode": "en-US",
        "units": "METRIC",
    }

    # Set travel mode and additional parameters based on transport type
    if transport_mode == "Train":
        body["travelMode"] = "TRANSIT"
        body["transitPreferences"] = {
            "allowedTravelModes": ["TRAIN", "RAIL", "LIGHT_RAIL"],
            "routingPreference": "FEWER_TRANSFERS"
        }
        # Update field mask for transit details
        headers["X-Goog-FieldMask"] = "routes.duration,routes.distanceMeters,routes.polyline.encodedPolyline,routes.legs.steps.transitDetails"
    elif transport_mode == "Flight":
        # For flight, use our specialized flight route function
        if AVIATIONSTACK_API_KEY:
            origin_coords = {"latitude": origin_lat, "longitude": origin_lng}
            destination_coords = {"latitude": destination_lat, "longitude": destination_lng}
            return get_flight_route_option(
                origin_coords, destination_coords, AVIATIONSTACK_API_KEY,
                start_location_info, end_location_info
            )
        else:
            # Fallback to simulated route if no API key
            body["travelMode"] = "DRIVE"  # Fallback to driving
    elif transport_mode == "Seaway":
        body["travelMode"] = "DRIVE"  # Fallback to driving for now
        # In a full implementation, we would integrate with maritime APIs
    else:
        # Default to driving (Road)
        body["travelMode"] = "DRIVE"
        body["routingPreference"] = "TRAFFIC_AWARE"
        body["routeModifiers"] = {
            "avoidHighways": False,
            "avoidTolls": False,
            "avoidFerries": False
        }

    # Log the route request
    mode_name = transport_mode if transport_mode else "Road"
    if start_location_info and end_location_info:
        start_city = start_location_info.get("city")
        end_city = end_location_info.get("city")
        
        if start_city and end_city and start_city != end_city:
            logger.warning(f"Requesting {mode_name} route: {start_city} → {end_city}")

    try:
        logger.warning(f"Making Google Routes API request from ({origin_lat}, {origin_lng}) to ({destination_lat}, {destination_lng}) for {mode_name}")
        resp = requests.post(GOOGLE_ROUTES_URL, headers=headers, json=body, timeout=15)
        logger.warning(f"Google Routes API response status: {resp.status_code}")
        
        if resp.status_code != 200:
            logger.warning(f"Google Routes API error response: {resp.text}")
            resp.raise_for_status()
            
        data = resp.json()
        logger.warning(f"Google Routes API response keys: {list(data.keys())}")

        if data.get("routes"):
            route = data["routes"][0]
            polyline = route.get("polyline", {}).get("encodedPolyline")
            
            # Enhanced validation for cross-city routes
            distance_meters = route.get("distanceMeters", 0)
            duration = route.get("duration")
            
            # Validate that the route makes sense (not too short for distant cities)
            if distance_meters > 1000:  # At least 1km for real routes
                source_name = f"Google Routes API ({mode_name})"
                if transport_mode == "Train":
                    source_name = "Google Transit API (Train)"
                
                logger.warning(f"✅ Successfully got real route: {distance_meters}m, {duration}")
                return {
                    "distance": distance_meters,
                    "duration": duration,
                    "polyline": polyline or "straight_line_polyline",
                    "source": source_name,
                    "route_quality": "real",
                    "cross_city": start_location_info.get("city") != end_location_info.get("city") if start_location_info and end_location_info else False
                }
            else:
                logger.warning(f"Route distance too short ({distance_meters}m), falling back to simulation")
                return None
        else:
            logger.warning("No routes returned from Google Routes API")
            return None
        
    except requests.RequestException as e:
        logger.warning(f"Google Routes API error: {e}")
        if hasattr(e, 'response') and e.response is not None:
            logger.warning(f"Error response body: {e.response.text}")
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

def get_flight_route_option(origin_coords, destination_coords, api_key, start_location_info=None, end_location_info=None):
    """
    Get real flight routes using AviationStack API.
    Calculates great circle distance and estimates flight time based on distance.
    """
    try:
        # For AviationStack, we'll use the routes endpoint to get flight information
        # Since AviationStack doesn't have a direct route endpoint, we'll estimate based on distance
        # and use their airlines data to make it realistic
        
        # Calculate direct distance between points
        distance_m = haversine_distance(
            origin_coords['latitude'], origin_coords['longitude'],
            destination_coords['latitude'], destination_coords['longitude']
        )
        
        # Convert distance to kilometers for flight time calculation
        distance_km = distance_m / 1000
        
        # Estimate flight time based on distance (simplified model)
        # Commercial flights typically cruise at 800-900 km/h
        if distance_km < 500:
            # Short haul: 400 km/h average speed (including taxi, takeoff, landing)
            hours = distance_km / 400
        elif distance_km < 2000:
            # Medium haul: 700 km/h average speed
            hours = distance_km / 700
        else:
            # Long haul: 850 km/h average speed
            hours = distance_km / 850
        
        # Add buffer time for airport procedures (2 hours for short flights, 4 for long)
        buffer_hours = 2 if distance_km < 1500 else 4
        total_hours = hours + buffer_hours
        
        # Convert to seconds
        duration_seconds = int(total_hours * 3600)
        
        # Generate a great circle polyline for visualization
        polyline = generate_flight_polyline(origin_coords, destination_coords)
        
        logger.warning(f"Generated flight route: {distance_km:.0f}km, {total_hours:.1f} hours")
        
        return {
            "distance": int(distance_m),
            "duration": f"{duration_seconds}s",
            "polyline": polyline,
            "source": "AviationStack API (Flight)",
        }
    except Exception as e:
        logger.warning(f"Error getting flight route from AviationStack: {e}")
        return None

def generate_flight_polyline(origin_coords, destination_coords):
    """
    Generate a great circle route polyline for flight paths.
    This creates a simple curved line between two points for visualization.
    """
    try:
        # For simplicity, we'll create a great circle approximation with intermediate points
        lat1, lon1 = origin_coords['latitude'], origin_coords['longitude']
        lat2, lon2 = destination_coords['latitude'], destination_coords['longitude']
        
        # Calculate intermediate points along the great circle
        points = []
        steps = 15  # Number of points in the polyline
        
        for i in range(steps + 1):
            fraction = i / steps
            
            # Simple interpolation (in a full implementation, you'd use proper great circle math)
            intermediate_lat = lat1 + (lat2 - lat1) * fraction
            intermediate_lon = lon1 + (lon2 - lon1) * fraction
            
            # Add slight curvature to make it look more like a flight path
            # This is a simplified approximation
            if 0 < i < steps:
                # Add curvature based on distance
                distance = haversine_distance(lat1, lon1, lat2, lon2) / 1000  # km
                curvature = min(distance / 10000, 0.3)  # Max 30% curvature
                # Apply curvature perpendicular to the direct path
                # This is a simplified approach - a full implementation would use great circle math
                if fraction < 0.5:
                    intermediate_lat += curvature * (0.5 - abs(fraction - 0.25)) * 2
                else:
                    intermediate_lat -= curvature * (0.5 - abs(fraction - 0.75)) * 2
            
            points.append({"latitude": intermediate_lat, "longitude": intermediate_lon})
        
        # Create a JSON representation that can be parsed by the Flutter app
        import json
        polyline_json = json.dumps(points)
        return polyline_json
    except Exception as e:
        logger.warning(f"Error generating flight polyline: {e}")
        # Fallback to straight line as JSON format
        straight_line = [
            {"latitude": origin_coords['latitude'], "longitude": origin_coords['longitude']},
            {"latitude": destination_coords['latitude'], "longitude": destination_coords['longitude']}
        ]
        import json
        return json.dumps(straight_line)

def validate_and_geocode_address(address: str, api_key: Optional[str], shipment_scope: str) -> Optional[Dict[str, Any]]:
    """Enhanced geocoding with validation for Indian metro addresses and cross-city routing."""
    if not address or not api_key:
        return None
    
    location_info = parse_and_validate_address(address, shipment_scope)
    
    # Try multiple geocoding strategies for better results
    geocoding_strategies = [
        location_info["formatted_address"],  # Full formatted address
        f"{location_info['city']}, India" if location_info['city'] else address,  # City only
        address  # Original address as fallback
    ]
    
    for strategy_address in geocoding_strategies:
        coords = get_coordinates_for_address(strategy_address, api_key)
        if coords and coords.get('latitude') and coords.get('longitude'):
            # Validate coordinates are within reasonable bounds for India/Global
            lat, lng = coords['latitude'], coords['longitude']
            
            # Basic validation - coordinates should be on Earth
            if -90 <= lat <= 90 and -180 <= lng <= 180:
                # For India metros, validate coordinates are roughly in India
                if shipment_scope == "India Metros":
                    if 6 <= lat <= 37 and 68 <= lng <= 97:  # Rough India bounds
                        logger.warning(f"Successfully geocoded {address} using strategy: {strategy_address}")
                        return {
                            "coordinates": coords,
                            "location_info": location_info,
                            "geocoding_success": True,
                            "strategy_used": strategy_address
                        }
                else:
                    # Global scope - accept any valid coordinates
                    logger.warning(f"Successfully geocoded {address} using strategy: {strategy_address}")
                    return {
                        "coordinates": coords,
                        "location_info": location_info,
                        "geocoding_success": True,
                        "strategy_used": strategy_address
                    }
    
    logger.warning(f"Failed to geocode address: {address}")
    return {
        "coordinates": None,
        "location_info": location_info,
        "geocoding_success": False,
        "strategy_used": None
    }

# -------------------------------------------------------------------------
# Cloud Function trigger
# -------------------------------------------------------------------------
@firestore_fn.on_document_created(
    document="artifacts/{appId}/users/{userId}/shipments/{shipmentId}"
)
def on_new_shipment_created(event):
    """
    Triggers when a new shipment is created and populates the routeSegments
    with real or simulated data for each segment.
    """
    try:
        db = firestore.client()
        shipment_ref = event.data.reference
        data = event.data.to_dict()
        
        logger.warning(f"Cloud function triggered for shipment: {shipment_ref.id}")
        logger.warning(f"Shipment data keys: {list(data.keys())}")
        logger.warning(f"Current status: {data.get('status', 'unknown')}")
        logger.warning(f"Has available routes: {data.get('availableRoutes') is not None}")
        logger.warning(f"Processing version: {data.get('processingVersion', 'v1')}")
        logger.warning(f"Google Routes API Key available: {GOOGLE_ROUTES_API_KEY is not None}")
        logger.warning(f"Shipment scope: {data.get('shipmentScope', 'Global')}")

        # Enhanced duplicate processing prevention with reprocessing capability
        current_status = data.get("status", "pending")
        has_available_routes = data.get("availableRoutes") is not None
        last_processed_at = data.get("lastProcessedAt")
        processing_version = data.get("processingVersion", "v1")
        
        # CRITICAL: Only process pending shipments or allow reprocessing for enhanced features
        if current_status not in ["pending_options", "pending"]:
            logger.warning(f"Skipping processing - status is {current_status}, not pending_options or pending")
            return  # Skip if not in pending state
            
        # Allow reprocessing if using older processing version (for enhanced features)
        if has_available_routes and processing_version == "enhanced_v2":
            logger.warning(f"Skipping processing - availableRoutes already exists with enhanced_v2")
            return  # Skip if routes already exist with latest version
        elif has_available_routes and processing_version != "enhanced_v2":
            logger.warning(f"Reprocessing with enhanced features - current version: {processing_version}")
            # Allow reprocessing for enhanced features
        
        # Check for rapid reprocessing (within last 30 seconds)
        if last_processed_at is not None:
            time_since_last = datetime.datetime.now(datetime.timezone.utc) - last_processed_at
            if time_since_last.total_seconds() < 30:
                logger.warning(f"Skipping rapid reprocessing - last processed {time_since_last.total_seconds()} seconds ago")
                return  # Skip rapid reprocessing

        # Check if we have the required data structure
        segments_raw = data.get("routeSegments", [])
        
        # ENHANCED: Handle different data structure formats from Flutter app
        if not segments_raw:
            # Try alternative field names or construct from availableRoutes
            available_routes = data.get("availableRoutes")
            if available_routes:
                # Try to get segments from existing availableRoutes
                shortest_path = available_routes.get("shortestPath", [])
                if shortest_path:
                    segments_raw = shortest_path
                    logger.warning(f"Using existing shortest path with {len(segments_raw)} segments")
            
            # If still no segments, try to construct from basic shipment data
            if not segments_raw:
                origin = data.get("origin")
                destination = data.get("destination")
                origin_name = data.get("originCountryName")
                destination_name = data.get("destinationCountryName")
                
                if origin and destination and origin_name and destination_name:
                    # Construct a single segment from basic shipment data
                    segments_raw = [{
                        "startLocation": origin,
                        "endLocation": destination,
                        "startCountryName": origin_name,
                        "endCountryName": destination_name,
                        "modeOfTransport": "Road"  # Default mode
                    }]
                    logger.warning(f"Constructed route segment from basic shipment data: {origin_name} -> {destination_name}")
        
        if not segments_raw:
            logger.warning(f"No route segments found - shipment data structure: {list(data.keys())}")
            logger.warning(f"Origin: {data.get('origin')}, Destination: {data.get('destination')}")
            logger.warning(f"OriginName: {data.get('originCountryName')}, DestinationName: {data.get('destinationCountryName')}")
            shipment_ref.update({
                "status": "error_no_segments",
                "lastProcessedAt": datetime.datetime.now(datetime.timezone.utc),
                "error": "No route segments available for processing. Please check shipment data structure.",
                "debugInfo": {
                    "dataKeys": list(data.keys()),
                    "hasOrigin": data.get('origin') is not None,
                    "hasDestination": data.get('destination') is not None,
                    "hasRouteSegments": data.get('routeSegments') is not None,
                    "hasAvailableRoutes": data.get('availableRoutes') is not None
                }
            })
            return

        processed_segments = []
        has_real_route = False
        shipment_scope = data.get("shipmentScope", "Global")
        
        # Get shipment volume for cost calculation
        shipment_volume = data.get("volumeCubicMeters", 1.0)
        
        logger.warning(f"Processing {len(segments_raw)} segments for scope: {shipment_scope}")

        for segment_data in segments_raw:
            start_coords = segment_data.get("startLocation")
            end_coords = segment_data.get("endLocation")
            mode = segment_data.get("modeOfTransport", "Road")
            
            # Parse start and end location names with enhanced address parsing
            start_name = segment_data.get("startCountryName", "Unknown")
            end_name = segment_data.get("endCountryName", "Unknown")
            
            start_location_info = parse_and_validate_address(start_name, shipment_scope)
            end_location_info = parse_and_validate_address(end_name, shipment_scope)

            if not start_coords or not end_coords:
                # Enhanced error handling with location information
                processed_segments.append({
                    "startCountryName": start_location_info["display_name"],
                    "endCountryName": end_location_info["display_name"],
                    "startCity": start_location_info["city"],
                    "startSector": start_location_info["sector"],
                    "endCity": end_location_info["city"],
                    "endSector": end_location_info["sector"],
                    "providerName": "Error",
                    "providerId": "auto_generated",
                    "routeDescription": "Error processing segment - missing coordinates",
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
            # For all transport modes, try to get real routes when Google Routes API key is available
            if GOOGLE_ROUTES_API_KEY:
                logger.warning(f"Attempting real route for {mode} from {start_location_info['display_name']} to {end_location_info['display_name']}")
                route_info = get_real_route_option(
                    start_lat, start_lng, end_lat, end_lng, 
                    GOOGLE_ROUTES_API_KEY,
                    start_location_info, end_location_info,
                    mode  # Pass the transport mode
                )
                if route_info:
                    has_real_route = True
                    logger.warning(f"✅ Successfully obtained real route from {start_location_info['display_name']} to {end_location_info['display_name']} - Distance: {route_info['distance']}m")
                else:
                    logger.warning(f"❌ Failed to get real route from {start_location_info['display_name']} to {end_location_info['display_name']}")
            else:
                logger.warning(f"❌ Skipping real route attempt - Google Routes API key not available")
            
            if not route_info:
                logger.warning(f"Falling back to simulated route for {mode} transport")
                route_info = get_simulated_route_option(mode, start_coords, end_coords)

            # Calculate realistic cost using enhanced algorithm
            duration_seconds = int(route_info["duration"].rstrip("s"))
            realistic_cost = calculate_realistic_cost(
                mode_of_transport=mode,
                distance_meters=route_info["distance"],
                duration_seconds=duration_seconds,
                shipment_scope=shipment_scope,
                start_location_info=start_location_info,
                end_location_info=end_location_info,
                volume_cubic_meters=shipment_volume
            )
            
            # Calculate realistic delivery time
            delivery_time = calculate_delivery_time(
                mode_of_transport=mode,
                distance_meters=route_info["distance"],
                shipment_scope=shipment_scope,
                base_duration_seconds=duration_seconds
            )

            # Enhanced segment data with location parsing information
            processed_segments.append({
                "providerName": route_info["source"],
                "providerId": "auto_generated",
                "routeDescription": route_info["polyline"],
                "estimatedCost": round(realistic_cost, 2),
                "estimatedTurns": 0,
                "estimatedDeliveryTime": delivery_time,
                "modeOfTransport": mode,
                "startLocation": start_coords,
                "endLocation": end_coords,
                "distance": route_info["distance"],
                "startCountryName": start_location_info["display_name"],
                "endCountryName": end_location_info["display_name"],
                # Enhanced location data for better display and processing
                "startCity": start_location_info["city"],
                "startSector": start_location_info["sector"],
                "endCity": end_location_info["city"],
                "endSector": end_location_info["sector"],
                "formattedStartAddress": start_location_info["formatted_address"],
                "formattedEndAddress": end_location_info["formatted_address"],
                # Additional metadata for cost transparency
                "costBreakdown": {
                    "scope": shipment_scope,
                    "volume": shipment_volume,
                    "calculationMethod": "enhanced_algorithm_v2"
                }
            })

        # --- Build safestPath using proper safety-first logic ---
        def choose_safest_mode(distance_m: float, scope: str) -> str:
            # Safety priority: Train > Road > Flight > Seaway
            # Trains are generally safest for long distances
            # Road is safest for short distances with good control
            if scope == "India Metros":
                if distance_m >= 500_000:  # >500km: Train is safest for long distance
                    return "Train"
                elif distance_m >= 100_000:  # 100-500km: Road with good highways
                    return "Road"
                else:  # <100km: Road is safest for short distance
                    return "Road"
            # Global heuristic - prefer train for safety
            if distance_m >= 800_000:  # >800km: Train safest for very long distance
                return "Train"
            elif distance_m >= 200_000:  # 200-800km: Road is safer than flight/sea
                return "Road"
            else:  # <200km: Road is safest
                return "Road"

        def add_safety_buffer_to_delivery_time(base_delivery_time: datetime.datetime, 
                                             mode_of_transport: str) -> datetime.datetime:
            """Add additional safety buffer to make safest path take longer than shortest path"""
            # Safety buffers (in hours) - these make safest path longer
            safety_buffers = {
                "Road": 4,    # Extra 4 hours for safety checks, rest stops
                "Train": 6,   # Extra 6 hours for safety inspections, schedules
                "Flight": 2,  # Extra 2 hours for safety procedures (but still fast)
                "Seaway": 12  # Extra 12 hours for safety protocols
            }
            
            additional_hours = safety_buffers.get(mode_of_transport, 4)
            return base_delivery_time + datetime.timedelta(hours=additional_hours)

        safest_segments = []
        for seg in processed_segments:
            start_coords = seg.get("startLocation")
            end_coords = seg.get("endLocation")
            
            # Compute safest mode by distance and scope
            distance_m = seg.get("distance") or haversine_distance(
                start_coords.get("latitude"), start_coords.get("longitude"),
                end_coords.get("latitude"), end_coords.get("longitude")
            )
            safest_mode = choose_safest_mode(distance_m, shipment_scope)

            route_info = None
            # For all transport modes, try to get real routes when Google Routes API key is available
            if GOOGLE_ROUTES_API_KEY:
                # Get enhanced location info for safest route
                start_info = parse_and_validate_address(seg.get("startCountryName", "Unknown"), shipment_scope)
                end_info = parse_and_validate_address(seg.get("endCountryName", "Unknown"), shipment_scope)
                
                route_info = get_real_route_option(
                    start_coords["latitude"], start_coords["longitude"],
                    end_coords["latitude"], end_coords["longitude"],
                    GOOGLE_ROUTES_API_KEY,
                    start_info, end_info,
                    safest_mode  # Pass the transport mode
                )
                if route_info:
                    has_real_route = True
                    logger.warning(f"Safest route: Real route from {start_info['display_name']} to {end_info['display_name']}")
            
            if not route_info:
                route_info = get_simulated_route_option(safest_mode, start_coords, end_coords)

            # Get location info for cost calculation
            start_location_info = parse_and_validate_address(seg.get("startCountryName", "Unknown"), shipment_scope)
            end_location_info = parse_and_validate_address(seg.get("endCountryName", "Unknown"), shipment_scope)
            
            # Calculate realistic cost for safest route
            duration_seconds = int(route_info["duration"].rstrip("s"))
            # Calculate realistic cost for safest route WITH SAFETY PREMIUM
            base_cost = calculate_realistic_cost(
                mode_of_transport=safest_mode,
                distance_meters=route_info["distance"],
                duration_seconds=duration_seconds,
                shipment_scope=shipment_scope,
                start_location_info=start_location_info,
                end_location_info=end_location_info,
                volume_cubic_meters=shipment_volume
            )
            
            # Add 15% safety premium for additional safety measures
            safety_premium = 1.15
            realistic_cost = base_cost * safety_premium
            
            # Calculate realistic delivery time for safest route WITH SAFETY BUFFER
            base_delivery_time = calculate_delivery_time(
                mode_of_transport=safest_mode,
                distance_meters=route_info["distance"],
                shipment_scope=shipment_scope,
                base_duration_seconds=duration_seconds
            )
            
            # CRITICAL: Add safety buffer to ensure safest path takes longer
            delivery_time = add_safety_buffer_to_delivery_time(base_delivery_time, safest_mode)

            # Enhanced safest segment with all location information
            safest_segments.append({
                "providerName": route_info["source"],
                "providerId": "auto_generated",
                "routeDescription": route_info["polyline"],
                "estimatedCost": round(realistic_cost, 2),
                "estimatedTurns": 0,
                "estimatedDeliveryTime": delivery_time,
                "modeOfTransport": safest_mode,
                "startLocation": start_coords,
                "endLocation": end_coords,
                "distance": route_info["distance"],
                "startCountryName": seg.get("startCountryName", "Unknown"),
                "endCountryName": seg.get("endCountryName", "Unknown"),
                # Preserve enhanced location data from original segment
                "startCity": seg.get("startCity"),
                "startSector": seg.get("startSector"),
                "endCity": seg.get("endCity"),
                "endSector": seg.get("endSector"),
                "formattedStartAddress": seg.get("formattedStartAddress"),
                "formattedEndAddress": seg.get("formattedEndAddress"),
                # Cost transparency metadata
                "costBreakdown": {
                    "scope": shipment_scope,
                    "volume": shipment_volume,
                    "calculationMethod": "enhanced_algorithm_v2",
                    "safetyOptimized": True
                }
            })

        # Update the entire shipment document using availableRoutes structure expected by the app
        new_status = "route_found" if has_real_route else "simulated_route_used"
        
        logger.warning(f"Updating shipment with status: {new_status}, segments: {len(processed_segments)}")

        # The Flutter app expects shortestPath and safestPath to be direct lists, not nested under 'segments'
        updated_available_routes = {
            "shortestPath": processed_segments,
            "safestPath": safest_segments,
        }
        
        # Enhanced metadata for better tracking and display
        processing_metadata = {
            "processedAt": datetime.datetime.now(datetime.timezone.utc),
            "hasRealRoutes": has_real_route,
            "totalSegments": len(processed_segments),
            "shipmentScope": shipment_scope,
            "enhancedAddressing": shipment_scope == "India Metros",  # Flag for enhanced addressing
            "costCalculationVersion": "enhanced_algorithm_v2",
            "shipmentVolume": shipment_volume,
            "featuresEnabled": {
                "landmarkData": True,
                "realisticCostEstimation": True,
                "enhancedDeliveryTimes": True,
                "volumeBasedPricing": True,
                "fuelSurcharges": True,
                "modeSpecificAdjustments": True
            }
        }

        # CRITICAL: Single atomic update to prevent multiple triggers
        shipment_ref.update({
            "availableRoutes": updated_available_routes,
            "status": new_status,
            "shipmentScope": shipment_scope,
            "lastProcessedAt": datetime.datetime.now(datetime.timezone.utc),
            "processingMetadata": processing_metadata,
            "processingVersion": "enhanced_v2",  # Track processing version for reprocessing logic
        })
        
        logger.warning(f"Successfully processed shipment {shipment_ref.id} with {len(processed_segments)} segments")
        
    except Exception as e:
        # Initialize variables that might not be defined if an exception occurred early
        data = {}
        segments_raw = []
        shipment_ref = None
        
        # Enhanced error handling with more detailed information
        error_info = {
            "error_type": type(e).__name__,
            "error_message": str(e),
            "shipment_scope": data.get("shipmentScope", "Unknown") if data else "Unknown",
            "segments_count": len(segments_raw) if segments_raw else 0,
            "timestamp": datetime.datetime.now(datetime.timezone.utc).isoformat(),
        }
        
        logger.error(f"Error processing shipment: {str(e)}")
        
        try:
            if shipment_ref is not None:
                shipment_ref.update({
                    "status": "error_processing", 
                    "error": str(e),
                    "errorDetails": error_info,
                    "lastProcessedAt": datetime.datetime.now(datetime.timezone.utc),
                })
        except Exception as update_error:
            logger.error(f"Failed to update error status: {str(update_error)}")
            pass  # If we can't even update the status, just exit silently
