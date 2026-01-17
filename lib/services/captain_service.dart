import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'dart:async';
import '../models/captain_model.dart';
import '../services/location_service.dart';

class CaptainService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final LocationService _locationService = LocationService.instance;
  Timer? _locationTimer;
  StreamSubscription<Position>? _positionStreamSubscription;
  bool _isTrackingLocation = false;
  String? _currentUserId;

  // Create or update captain document
  Future<void> createOrUpdateCaptain({
    required String userId,
    required bool isOnline,
    double lat = 0.0,
    double lng = 0.0,
    String vehicleType = 'bike',
  }) async {
    try {
      // Check if captain document already exists
      QuerySnapshot existingCaptain = await _firestore
          .collection('captains')
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();

      if (existingCaptain.docs.isNotEmpty) {
        // Update existing document
        await existingCaptain.docs.first.reference.update({
          'isOnline': isOnline,
          'lat': lat,
          'lng': lng,
          'vehicleType': vehicleType,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        // Create new document
        await _firestore.collection('captains').add({
          'userId': userId,
          'isOnline': isOnline,
          'lat': lat,
          'lng': lng,
          'vehicleType': vehicleType,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      throw Exception('Failed to update captain status: ${e.toString()}');
    }
  }

  // Get captain by userId
  Future<CaptainModel?> getCaptainByUserId(String userId) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('captains')
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return CaptainModel.fromMap(
          snapshot.docs.first.data() as Map<String, dynamic>,
          snapshot.docs.first.id,
        );
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get captain data: ${e.toString()}');
    }
  }

  // Stream captain data by userId
  Stream<CaptainModel?> streamCaptainByUserId(String userId) {
    return _firestore
        .collection('captains')
        .where('userId', isEqualTo: userId)
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        return CaptainModel.fromMap(
          snapshot.docs.first.data() as Map<String, dynamic>,
          snapshot.docs.first.id,
        );
      }
      return null;
    });
  }

  // Get all online captains
  Stream<List<CaptainModel>> getOnlineCaptains() {
    return _firestore
        .collection('captains')
        .where('isOnline', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return CaptainModel.fromMap(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
      }).toList();
    });
  }

  // Update captain location
  Future<void> updateCaptainLocation({
    required String userId,
    required double lat,
    required double lng,
  }) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('captains')
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        await snapshot.docs.first.reference.update({
          'lat': lat,
          'lng': lng,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      throw Exception('Failed to update location: ${e.toString()}');
    }
  }

  // Start location updates with proper permission handling
  Future<void> startLocationTracking(String userId) async {
    if (_isTrackingLocation && _currentUserId == userId) {
      print('Location tracking already active for user: $userId');
      return;
    }

    try {
      // Stop any existing tracking
      await stopLocationTracking();

      print('Starting location tracking for user: $userId');
      _currentUserId = userId;

      // Check and request permissions
      bool hasPermission = await _requestLocationPermissions();
      if (!hasPermission) {
        throw Exception('Location permission denied');
      }

      // Get initial position
      Position? initialPosition = await _locationService.getCurrentPosition();
      if (initialPosition != null) {
        await updateCaptainLocation(
          userId: userId,
          lat: initialPosition.latitude,
          lng: initialPosition.longitude,
        );
      }

      // Start continuous location tracking using stream
      _positionStreamSubscription = _locationService.getPositionStream().listen(
        (Position position) async {
          try {
            await updateCaptainLocation(
              userId: userId,
              lat: position.latitude,
              lng: position.longitude,
            );
            print('Location updated: ${position.latitude}, ${position.longitude}');
          } catch (e) {
            print('Error updating location in stream: $e');
          }
        },
        onError: (error) {
          print('Location stream error: $error');
          // Try to restart tracking after error
          _restartLocationTracking();
        },
      );

      // Backup timer-based updates (every 30 seconds)
      _startBackupLocationTimer(userId);

      _isTrackingLocation = true;
      print('Location tracking started successfully');

    } catch (e) {
      print('Error starting location tracking: $e');
      throw Exception('Failed to start location tracking: ${e.toString()}');
    }
  }

  // Request location permissions with proper handling
  Future<bool> _requestLocationPermissions() async {
    try {
      // Check if location services are enabled
      bool serviceEnabled = await _locationService.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled');
      }

      // Check current permission status
      LocationPermission permission = await _locationService.checkPermission();
      
      if (permission == LocationPermission.denied) {
        // Request permission
        permission = await _locationService.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        throw Exception('Location permission denied');
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permission permanently denied');
      }

      return permission == LocationPermission.whileInUse || 
             permission == LocationPermission.always;

    } catch (e) {
      print('Permission request error: $e');
      return false;
    }
  }

  // Backup timer for location updates (in case stream fails)
  void _startBackupLocationTimer(String userId) {
    _locationTimer?.cancel();
    _locationTimer = Timer.periodic(const Duration(seconds: 30), (timer) async {
      if (!_isTrackingLocation) {
        timer.cancel();
        return;
      }

      try {
        Position? position = await _locationService.getCurrentPosition();
        if (position != null) {
          await updateCaptainLocation(
            userId: userId,
            lat: position.latitude,
            lng: position.longitude,
          );
          print('Backup location update: ${position.latitude}, ${position.longitude}');
        }
      } catch (e) {
        print('Backup location update error: $e');
      }
    });
  }

  // Restart location tracking after error
  void _restartLocationTracking() async {
    if (_currentUserId != null && _isTrackingLocation) {
      print('Restarting location tracking...');
      await Future.delayed(const Duration(seconds: 5));
      if (_isTrackingLocation && _currentUserId != null) {
        try {
          await startLocationTracking(_currentUserId!);
        } catch (e) {
          print('Error restarting location tracking: $e');
        }
      }
    }
  }

  // Stop location tracking
  Future<void> stopLocationTracking() async {
    print('Stopping location tracking...');
    
    _isTrackingLocation = false;
    _currentUserId = null;

    // Cancel stream subscription
    await _positionStreamSubscription?.cancel();
    _positionStreamSubscription = null;

    // Cancel timer
    _locationTimer?.cancel();
    _locationTimer = null;

    print('Location tracking stopped');
  }

  // Handle app lifecycle changes
  void handleAppLifecycleChange(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        print('App resumed - checking location tracking');
        if (_currentUserId != null && !_isTrackingLocation) {
          startLocationTracking(_currentUserId!);
        }
        break;
      case AppLifecycleState.paused:
        print('App paused - location tracking continues in background');
        break;
      case AppLifecycleState.detached:
        print('App detached - stopping location tracking');
        stopLocationTracking();
        break;
      default:
        break;
    }
  }

  // Set captain offline and stop location tracking
  Future<void> setCaptainOffline(String userId) async {
    try {
      // Stop location tracking first
      await stopLocationTracking();

      // Update Firestore
      QuerySnapshot snapshot = await _firestore
          .collection('captains')
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        await snapshot.docs.first.reference.update({
          'isOnline': false,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      throw Exception('Failed to set captain offline: ${e.toString()}');
    }
  }

  // Check if location tracking is active
  bool get isTrackingLocation => _isTrackingLocation;

  // Get current tracking user ID
  String? get currentTrackingUserId => _currentUserId;

  // Dispose resources
  void dispose() {
    stopLocationTracking();
  }
}