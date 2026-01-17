import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';
import '../models/ride_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Create a new ride
  Future<String> createRide(RideModel ride) async {
    try {
      DocumentReference docRef = await _firestore.collection('rides').add(ride.toMap());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create ride: ${e.toString()}');
    }
  }

  // Create a new ride from map data
  Future<String> createRideFromMap(Map<String, dynamic> rideData) async {
    try {
      DocumentReference docRef = await _firestore.collection('rides').add(rideData);
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create ride: ${e.toString()}');
    }
  }

  // Get rides for a user - simplified without orderBy to avoid index requirement
  Stream<List<RideModel>> getUserRides(String userId, String userRole) {
    Query query;
    
    if (userRole == 'rider') {
      query = _firestore
          .collection('rides')
          .where('riderId', isEqualTo: userId);
    } else {
      query = _firestore
          .collection('rides')
          .where('captainId', isEqualTo: userId);
    }

    return query.snapshots().map((snapshot) {
      final rides = snapshot.docs.map((doc) {
        return RideModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
      
      // Sort in memory instead of Firestore
      rides.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      return rides;
    });
  }

  // Get available rides for captains based on their vehicle type
  Stream<List<RideModel>> getAvailableRidesForVehicle(String vehicleType) {
    return _firestore
        .collection('rides')
        .where('status', isEqualTo: AppConstants.rideStatusSearching)
        .where('vehicleType', isEqualTo: vehicleType)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return RideModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  // Get available rides for captains (all vehicle types - kept for backward compatibility)
  Stream<List<RideModel>> getAvailableRides() {
    return _firestore
        .collection('rides')
        .where('status', isEqualTo: 'SEARCHING')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return RideModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  // Update ride status
  Future<void> updateRideStatus(String rideId, String status, {String? captainId}) async {
    try {
      Map<String, dynamic> updateData = {'status': status};
      if (captainId != null) {
        updateData['captainId'] = captainId;
      }
      
      await _firestore.collection('rides').doc(rideId).update(updateData);
    } catch (e) {
      throw Exception('Failed to update ride: ${e.toString()}');
    }
  }

  // Get ride by ID
  Stream<RideModel?> getRideById(String rideId) {
    return _firestore
        .collection('rides')
        .doc(rideId)
        .snapshots()
        .map((snapshot) {
      if (snapshot.exists) {
        return RideModel.fromMap(snapshot.data() as Map<String, dynamic>, snapshot.id);
      }
      return null;
    });
  }

  // Update user online status
  Future<void> updateUserOnlineStatus(String userId, bool isOnline) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'isOnline': isOnline,
      });
    } catch (e) {
      throw Exception('Failed to update online status: ${e.toString()}');
    }
  }

  // Accept ride with atomic transaction to prevent race condition
  Future<void> acceptRide(String rideId, String captainId) async {
    try {
      await _firestore.runTransaction((transaction) async {
        // Get the ride document
        DocumentReference rideRef = _firestore.collection('rides').doc(rideId);
        DocumentSnapshot rideSnapshot = await transaction.get(rideRef);

        if (!rideSnapshot.exists) {
          throw Exception('Ride not found');
        }

        Map<String, dynamic> rideData = rideSnapshot.data() as Map<String, dynamic>;
        
        // Check if ride is still available (status = SEARCHING)
        if (rideData['status'] != AppConstants.rideStatusSearching) {
          throw Exception('Ride is no longer available');
        }

        // Update ride with captain and accepted status
        transaction.update(rideRef, {
          'captainId': captainId,
          'status': AppConstants.rideStatusAccepted,
        });
      });
    } catch (e) {
      throw Exception('Failed to accept ride: ${e.toString()}');
    }
  }

  // Get online captains
  Stream<List<UserModel>> getOnlineCaptains() {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'captain')
        .where('isOnline', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  // Update captain's location during active ride
  Future<void> updateCaptainLocation(String rideId, double latitude, double longitude) async {
    try {
      await _firestore.collection('rides').doc(rideId).update({
        'captainLat': latitude,
        'captainLng': longitude,
      });
    } catch (e) {
      throw Exception('Failed to update captain location: ${e.toString()}');
    }
  }
}