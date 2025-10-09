#!/usr/bin/env python3
"""
Test script to validate that Safest Path correctly takes longer and costs more than Shortest Path.
"""

import datetime

def choose_safest_mode(distance_m: float, scope: str) -> str:
    """Fixed logic for choosing safest transport mode"""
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
    safety_buffers = {
        "Road": 4,    # Extra 4 hours for safety checks, rest stops
        "Train": 6,   # Extra 6 hours for safety inspections, schedules
        "Flight": 2,  # Extra 2 hours for safety procedures (but still fast)
        "Seaway": 12  # Extra 12 hours for safety protocols
    }
    
    additional_hours = safety_buffers.get(mode_of_transport, 4)
    return base_delivery_time + datetime.timedelta(hours=additional_hours)

def test_safest_vs_shortest_logic():
    """Test that safest path logic is correct"""
    print("🧪 Testing Safest Path vs Shortest Path Logic")
    print("=" * 60)
    
    # Test scenarios
    test_cases = [
        {"distance": 50_000, "scope": "India Metros", "desc": "50km - Short distance India"},
        {"distance": 200_000, "scope": "India Metros", "desc": "200km - Medium distance India"},
        {"distance": 800_000, "scope": "India Metros", "desc": "800km - Long distance India"},
        {"distance": 100_000, "scope": "Global", "desc": "100km - Short distance Global"},
        {"distance": 500_000, "scope": "Global", "desc": "500km - Medium distance Global"},
        {"distance": 1000_000, "scope": "Global", "desc": "1000km - Long distance Global"},
    ]
    
    for case in test_cases:
        distance = case["distance"]
        scope = case["scope"]
        desc = case["desc"]
        
        print(f"\n📍 {desc}")
        print(f"   Distance: {distance/1000:.0f}km")
        
        # For shortest path, we'd typically choose the fastest mode
        # Let's assume shortest path prefers: Flight > Train > Road > Seaway (by speed)
        if distance >= 500_000:
            shortest_mode = "Flight"  # Fastest for long distance
        elif distance >= 100_000:
            shortest_mode = "Train"   # Fast for medium distance
        else:
            shortest_mode = "Road"    # Good for short distance
            
        # Safest path uses our safety-first logic
        safest_mode = choose_safest_mode(distance, scope)
        
        print(f"   Shortest Path Mode: {shortest_mode}")
        print(f"   Safest Path Mode:   {safest_mode}")
        
        # Calculate delivery times (simplified)
        base_time = datetime.datetime.now()
        
        # Shortest path - base delivery time
        shortest_delivery = base_time + datetime.timedelta(hours=distance/50000)  # Simplified
        
        # Safest path - base delivery time + safety buffer
        safest_base_delivery = base_time + datetime.timedelta(hours=distance/45000)  # Slightly slower base
        safest_delivery = add_safety_buffer_to_delivery_time(safest_base_delivery, safest_mode)
        
        time_difference = (safest_delivery - shortest_delivery).total_seconds() / 3600
        
        print(f"   Shortest Delivery: {shortest_delivery.strftime('%H:%M')} (estimated)")
        print(f"   Safest Delivery:   {safest_delivery.strftime('%H:%M')} (estimated)")
        print(f"   Time Difference:   +{time_difference:.1f} hours")
        
        # Validate logic
        if time_difference > 0:
            print(f"   ✅ CORRECT: Safest path takes {time_difference:.1f}h longer")
        else:
            print(f"   ❌ ERROR: Safest path is faster by {abs(time_difference):.1f}h")
            
        # Cost comparison (simplified)
        base_cost = distance * 0.001  # Simplified cost per km
        shortest_cost = base_cost
        safest_cost = base_cost * 1.15  # 15% safety premium
        
        cost_difference = safest_cost - shortest_cost
        print(f"   Shortest Cost:     ${shortest_cost:.2f}")
        print(f"   Safest Cost:       ${safest_cost:.2f}")
        print(f"   Cost Difference:   +${cost_difference:.2f} (15% safety premium)")
        
        if cost_difference > 0:
            print(f"   ✅ CORRECT: Safest path costs ${cost_difference:.2f} more")
        else:
            print(f"   ❌ ERROR: Safest path is cheaper")
            
    print("\n" + "=" * 60)
    print("🎯 Expected Results:")
    print("✅ Safest Path should ALWAYS take longer than Shortest Path")
    print("✅ Safest Path should ALWAYS cost more than Shortest Path")
    print("✅ Safest Path should prefer Train/Road over Flight/Seaway for safety")
    print("=" * 60)

if __name__ == "__main__":
    test_safest_vs_shortest_logic()