import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class RejectedRidesService {
  static const String _rejectedRidesKey = 'rejected_rides';
  
  // Singleton pattern
  static final RejectedRidesService _instance = RejectedRidesService._internal();
  factory RejectedRidesService() => _instance;
  RejectedRidesService._internal();
  
  // In-memory cache
  Set<String> _rejectedRideIds = {};
  bool _isInitialized = false;
  
  // Initialize and load rejected rides from storage
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final rejectedRidesJson = prefs.getString(_rejectedRidesKey);
      
      if (rejectedRidesJson != null) {
        final List<dynamic> rejectedList = json.decode(rejectedRidesJson);
        _rejectedRideIds = rejectedList.map((id) => id.toString()).toSet();
      }
      
      _isInitialized = true;
    } catch (e) {
      print('Error loading rejected rides: $e');
      _rejectedRideIds = {};
      _isInitialized = true;
    }
  }
  
  // Add a ride to rejected list
  Future<void> rejectRide(String rideId) async {
    await initialize();
    
    _rejectedRideIds.add(rideId);
    await _saveToStorage();
  }
  
  // Check if a ride is rejected
  Future<bool> isRideRejected(String rideId) async {
    await initialize();
    return _rejectedRideIds.contains(rideId);
  }
  
  // Remove a ride from rejected list (if needed)
  Future<void> unrejectRide(String rideId) async {
    await initialize();
    
    _rejectedRideIds.remove(rideId);
    await _saveToStorage();
  }
  
  // Clear all rejected rides (useful for cleanup)
  Future<void> clearRejectedRides() async {
    await initialize();
    
    _rejectedRideIds.clear();
    await _saveToStorage();
  }
  
  // Get all rejected ride IDs
  Future<Set<String>> getRejectedRideIds() async {
    await initialize();
    return Set.from(_rejectedRideIds);
  }
  
  // Save to persistent storage
  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rejectedList = _rejectedRideIds.toList();
      await prefs.setString(_rejectedRidesKey, json.encode(rejectedList));
    } catch (e) {
      print('Error saving rejected rides: $e');
    }
  }
  
  // Clean up old rejected rides (optional - call periodically)
  // This prevents the list from growing indefinitely
  Future<void> cleanupOldRejections({int maxCount = 100}) async {
    await initialize();
    
    if (_rejectedRideIds.length > maxCount) {
      // Keep only the most recent rejections
      final recentRejections = _rejectedRideIds.toList().sublist(
        _rejectedRideIds.length - maxCount
      );
      _rejectedRideIds = recentRejections.toSet();
      await _saveToStorage();
    }
  }
}
