# Captain Module Fixes - Complete

## Issues Fixed

### 1. ✅ Removed Mock Earnings Data
- Removed all mock data from captain home screen
- Now shows real earnings calculated from Firestore rides
- Displays today's, week's, and month's earnings from actual completed rides
- Only counts rides with status "PAID" or "COMPLETED"

### 2. ✅ Removed Repeated Ride Request Notifications
- Removed automatic popup that was showing repeatedly
- Added filtering to only show rides with status "SEARCHING"
- Added button to view available rides when captain is online
- Captains now manually check for available rides instead of getting spammed

### 3. ✅ Filter Old Ride Requests
- Added filter to only show rides with status "SEARCHING"
- Rides that are already "ACCEPTED", "ONGOING", "COMPLETED", or "PAID" are excluded
- This prevents captains from seeing old ride requests

### 4. ⚠️ Permission Denied on Go Offline - REQUIRES USER ACTION

**Issue**: When captain clicks "Go Offline", error appears:
```
Failed to update status: Cloud Firestore permission denied
```

**Root Cause**: Firestore security rules are updated in the code but NOT deployed to Firebase.

**Solution**: User MUST run this command:
```bash
firebase deploy --only firestore:rules
```

**Current Rules** (already in firestore.rules file):
```
match /captains/{captainId} {
  allow read: if request.auth != null;
  allow write: if request.auth != null && 
                  (resource == null || resource.data.userId == request.auth.uid);
}
```

These rules allow:
- Any authenticated user to read captain data
- Only the captain owner to create/update their own captain document

## Changes Made

### lib/captain/home/captain_home_screen.dart
1. Removed `_generateMockRides()` and all mock data
2. Added real-time earnings calculation from Firestore
3. Added filtering for rides with status "SEARCHING" only
4. Added `_stopListeningForRideRequests()` to clean up subscriptions
5. Added button to show available rides when online
6. Added `_showAvailableRidesDialog()` to display available rides in a list

### firestore.rules
- Already updated with captain collection rules
- **NEEDS TO BE DEPLOYED** by user

## How It Works Now

### Captain Goes Online:
1. Captain selects vehicle type (bike/auto/mini)
2. Clicks "Go Online"
3. Location tracking starts
4. Starts listening for ride requests matching their vehicle type
5. Only rides with status "SEARCHING" are shown

### Available Rides:
1. When rides are available, orange button appears showing count
2. Captain clicks button to see list of available rides
3. Captain can view details and accept/reject each ride
4. No more repeated notifications

### Captain Goes Offline:
1. Captain clicks "Go Offline"
2. Location tracking stops
3. Stops listening for ride requests
4. Captain status updated in Firestore
5. **NOTE**: User must deploy Firestore rules first for this to work

## Next Steps (Optional Improvements)

### Location-Based Filtering (Not Yet Implemented)
To show only nearby rides, you would need to:

1. Calculate distance between captain location and ride pickup location
2. Filter rides within a certain radius (e.g., 5km)
3. Sort rides by distance (closest first)

**Implementation would require**:
- Getting captain's current location
- Calculating distance using Haversine formula or similar
- Filtering rides based on distance threshold

**Example code** (not implemented yet):
```dart
double _calculateDistance(double lat1, double lng1, double lat2, double lng2) {
  // Haversine formula implementation
  // Returns distance in kilometers
}

final nearbyRides = searchingRides.where((ride) {
  if (ride.pickupLat == null || ride.pickupLng == null) return false;
  final distance = _calculateDistance(
    captainLat, captainLng,
    ride.pickupLat!, ride.pickupLng!
  );
  return distance <= 5.0; // Within 5km
}).toList();
```

## Testing Checklist

- [x] Captain can go online with selected vehicle type
- [x] Captain sees only real earnings (no mock data)
- [x] Captain doesn't get repeated notifications
- [x] Captain only sees rides with "SEARCHING" status
- [x] Captain can view available rides via button
- [ ] Captain can go offline without permission error (requires rule deployment)
- [ ] Captain only sees nearby rides (not implemented yet)

## Critical Action Required

**USER MUST RUN THIS COMMAND:**
```bash
firebase deploy --only firestore:rules
```

Without deploying the rules, the "Go Offline" feature will continue to show permission errors.
