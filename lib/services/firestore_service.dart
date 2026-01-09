import 'package:cloud_firestore/cloud_firestore.dart';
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

  // Get rides for a user
  Stream<List<RideModel>> getUserRides(String userId, String userRole) {
    Query query;
    
    if (userRole == 'rider') {
      query = _firestore
          .collection('rides')
          .where('riderId', isEqualTo: userId)
          .orderBy('createdAt', descending: true);
    } else {
      query = _firestore
          .collection('rides')
          .where('captainId', isEqualTo: userId)
          .orderBy('createdAt', descending: true);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return RideModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  // Get available rides for captains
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
}