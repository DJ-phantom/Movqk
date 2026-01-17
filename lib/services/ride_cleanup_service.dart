import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';

class RideCleanupService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Singleton pattern
  static final RideCleanupService _instance = RideCleanupService._internal();
  factory RideCleanupService() => _instance;
  RideCleanupService._internal();
  
  /// Clean up old ride requests that are still in SEARCHING status
  /// This prevents old rides from appearing to captains
  Future<void> cleanupOldSearchingRides({int maxAgeMinutes = 30}) async {
    try {
      final cutoffTime = DateTime.now().subtract(Duration(minutes: maxAgeMinutes));
      
      // Query for old SEARCHING rides
      final querySnapshot = await _firestore
          .collection('rides')
          .where('status', isEqualTo: AppConstants.rideStatusSearching)
          .where('createdAt', isLessThan: Timestamp.fromDate(cutoffTime))
          .get();
      
      // Update each old ride to CANCELLED status
      final batch = _firestore.batch();
      for (var doc in querySnapshot.docs) {
        batch.update(doc.reference, {
          'status': 'CANCELLED',
          'cancelledAt': FieldValue.serverTimestamp(),
          'cancelReason': 'No captain found (auto-cancelled)',
        });
      }
      
      if (querySnapshot.docs.isNotEmpty) {
        await batch.commit();
        print('Cleaned up ${querySnapshot.docs.length} old ride requests');
      }
    } catch (e) {
      print('Error cleaning up old rides: $e');
    }
  }
  
  /// Cancel a specific ride request
  Future<void> cancelRideRequest(String rideId, String reason) async {
    try {
      await _firestore.collection('rides').doc(rideId).update({
        'status': 'CANCELLED',
        'cancelledAt': FieldValue.serverTimestamp(),
        'cancelReason': reason,
      });
    } catch (e) {
      print('Error cancelling ride: $e');
      rethrow;
    }
  }
  
  /// Check if a ride is still valid (not too old)
  bool isRideValid(DateTime createdAt, {int maxAgeMinutes = 30}) {
    final age = DateTime.now().difference(createdAt);
    return age.inMinutes <= maxAgeMinutes;
  }
}
