#!/usr/bin/env python3
"""
Test script to validate Google Routes API fix before deployment.
This script tests the corrected API request format.
"""

import requests
import json

# Test API key (same as in cloud function)
GOOGLE_ROUTES_API_KEY = "AIzaSyBm0UCc2lVyu4Xn8dXKINn-SjqS5WeX1Rk"
GOOGLE_ROUTES_URL = "https://routes.googleapis.com/directions/v2:computeRoutes"

def test_routes_api():
    """Test the corrected Google Routes API request format."""
    
    # Test route: Mumbai (Andheri) to Delhi (Karol Bagh)
    origin_lat = 19.1196  # Andheri, Mumbai
    origin_lng = 72.8464
    destination_lat = 28.6519  # Karol Bagh, Delhi  
    destination_lng = 77.1910
    
    headers = {
        "Content-Type": "application/json",
        "X-Goog-Api-Key": GOOGLE_ROUTES_API_KEY,
        "X-Goog-FieldMask": "routes.duration,routes.distanceMeters,routes.polyline.encodedPolyline",
    }

    # Corrected request body format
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
        "travelMode": "DRIVE",
        "routingPreference": "TRAFFIC_AWARE",
        "computeAlternativeRoutes": False,
        "languageCode": "en-US",
        "units": "METRIC",
        "routeModifiers": {
            "avoidHighways": False,
            "avoidTolls": False,
            "avoidFerries": False
        }
    }
    
    print(f"🧪 Testing Google Routes API...")
    print(f"📍 Route: Andheri, Mumbai → Karol Bagh, Delhi")
    print(f"🔗 URL: {GOOGLE_ROUTES_URL}")
    print(f"📦 Request Body:")
    print(json.dumps(body, indent=2))
    print(f"\n🚀 Making API request...")
    
    try:
        response = requests.post(GOOGLE_ROUTES_URL, headers=headers, json=body, timeout=15)
        
        print(f"📊 Response Status: {response.status_code}")
        
        if response.status_code == 200:
            data = response.json()
            print(f"✅ SUCCESS! Routes API returned valid response")
            
            if data.get("routes"):
                route = data["routes"][0]
                distance = route.get("distanceMeters", 0)
                duration = route.get("duration", "N/A")
                
                print(f"🛣️  Distance: {distance:,} meters ({distance/1000:.1f} km)")
                print(f"⏱️  Duration: {duration}")
                print(f"📈 Polyline: {'✅ Available' if route.get('polyline', {}).get('encodedPolyline') else '❌ Missing'}")
                
                if distance > 100000:  # > 100km indicates cross-city route
                    print(f"🎯 Cross-city route detected - this should work for real routes!")
                else:
                    print(f"⚠️  Route distance seems short for cross-city route")
                    
            else:
                print(f"❌ No routes in response")
                print(f"📄 Response: {json.dumps(data, indent=2)}")
                
        else:
            print(f"❌ API Error: {response.status_code}")
            print(f"📄 Error Response: {response.text}")
            
    except requests.RequestException as e:
        print(f"❌ Request Error: {e}")
        return False
        
    return response.status_code == 200

if __name__ == "__main__":
    print("=" * 60)
    print("🔧 Google Routes API Fix Validation")
    print("=" * 60)
    
    success = test_routes_api()
    
    print("\n" + "=" * 60)
    if success:
        print("🎉 TEST PASSED! API fix is working correctly.")
        print("✅ Ready to deploy the updated cloud function.")
    else:
        print("💥 TEST FAILED! API fix needs more work.")
        print("❌ Do not deploy until this test passes.")
    print("=" * 60)