import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../services/auth_service.dart';
import '../../services/captain_service.dart';
import '../../services/firestore_service.dart';
import '../../services/location_service.dart';
import '../../services/rejected_rides_service.dart';
import '../../services/ride_cleanup_service.dart';
import '../../models/ride_model.dart';
import '../../history/ride_history_screen.dart';
import '../../profile/profile_screen.dart';
import '../ride_request/ride_request_screen.dart';

class CaptainHomeScreen extends StatefulWidget {
  const CaptainHomeScreen({super.key});

  @override
  State<CaptainHomeScreen> createState() => _CaptainHomeScreenState();
}

class _CaptainHomeScreenState extends State<CaptainHomeScreen> with WidgetsBindingObserver {
  final AuthService _authService = AuthService();
  final CaptainService _captainService = CaptainService();
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const _HomeTab(),
    const RideHistoryScreen(),
    const _EarningsTab(),
    const ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _captainService.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    _captainService.handleAppLifecycleChange(state);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        selectedItemColor: AppTheme.primaryColor,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'Rides',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.monetization_on),
            label: 'Earnings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _HomeTab extends StatefulWidget {
  const _HomeTab();

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  final CaptainService _captainService = CaptainService();
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();
  final LocationService _locationService = LocationService.instance;
  final RejectedRidesService _rejectedRidesService = RejectedRidesService();
  final RideCleanupService _rideCleanupService = RideCleanupService();
  final MapController _mapController = MapController();
  
  StreamSubscription? _rideRequestSubscription;
  StreamSubscription? _captainStatusSubscription;
  StreamSubscription? _earningsSubscription;
  StreamSubscription<Position>? _locationSubscription;
  
  bool _isOnline = false;
  bool _isLoading = false;
  String _statusText = 'You are Offline';
  String _selectedVehicleType = AppConstants.vehicleBike; // Default vehicle type
  List<RideModel> _availableRides = [];
  double _todayEarnings = 0.0;
  int _todayRides = 0;
  
  // Map variables
  LatLng? _currentLocation;
  bool _isLoadingLocation = false;
  
  // Track shown rides to prevent duplicate popups
  Set<String> _shownRideIds = {};
  
  // Track if a popup is currently showing
  bool _isPopupShowing = false;

  @override
  void initState() {
    super.initState();
    _initializeCaptainStatus();
    _loadTodayEarnings();
    _rejectedRidesService.initialize();
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _rideRequestSubscription?.cancel();
    _captainStatusSubscription?.cancel();
    _earningsSubscription?.cancel();
    _locationSubscription?.cancel();
    _captainService.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _loadTodayEarnings() {
    final userId = _authService.currentUser?.uid;
    if (userId == null) return;

    _earningsSubscription = _firestoreService.getUserRides(userId, 'captain').listen((rides) {
      if (!mounted) return;

      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);

      final todayRides = rides.where((ride) => 
        (ride.status == AppConstants.rideStatusPaid || 
         ride.status == AppConstants.rideStatusCompleted) &&
        ride.createdAt.isAfter(todayStart)
      ).toList();

      double total = 0;
      for (var ride in todayRides) {
        total += ride.price;
      }

      setState(() {
        _todayEarnings = total;
        _todayRides = todayRides.length;
      });
    });
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoadingLocation = true;
    });

    try {
      Position? position = await _locationService.getCurrentPosition();
      if (position != null && mounted) {
        setState(() {
          _currentLocation = LatLng(position.latitude, position.longitude);
          _isLoadingLocation = false;
        });
        
        // Center map on current location
        _mapController.move(_currentLocation!, 15.0);
        
        // Start listening to location updates
        _startLocationUpdates();
      }
    } catch (e) {
      print('Error getting location: $e');
      if (mounted) {
        setState(() {
          _isLoadingLocation = false;
          // Default to Delhi if location fails
          _currentLocation = const LatLng(28.6139, 77.2090);
        });
      }
    }
  }

  void _startLocationUpdates() {
    _locationSubscription?.cancel();
    _locationSubscription = _locationService.getPositionStream().listen((position) {
      if (mounted) {
        setState(() {
          _currentLocation = LatLng(position.latitude, position.longitude);
        });
      }
    });
  }

  void _initializeCaptainStatus() {
    final userId = _authService.currentUser?.uid;
    if (userId == null) return;

    // Listen to captain status changes
    _captainStatusSubscription = _captainService.streamCaptainByUserId(userId).listen((captain) {
      if (captain != null && mounted) {
        setState(() {
          _isOnline = captain.isOnline;
          _statusText = captain.isOnline 
              ? 'You are Online – Looking for rides'
              : 'You are Offline';
        });

        // Start/stop listening for ride requests based on online status
        if (captain.isOnline) {
          _startListeningForRideRequests();
        } else {
          _stopListeningForRideRequests();
        }
      }
    });
  }

  void _startListeningForRideRequests() async {
    // Clear shown rides when starting fresh
    _shownRideIds.clear();
    _isPopupShowing = false;
    
    // Clean up old ride requests first
    await _rideCleanupService.cleanupOldSearchingRides(maxAgeMinutes: 15);
    
    // Listen for available ride requests based on selected vehicle type
    _rideRequestSubscription = _firestoreService.getAvailableRidesForVehicle(_selectedVehicleType).listen((rides) async {
      if (mounted) {
        // Filter out rides that are no longer in SEARCHING status
        final searchingRides = rides.where((ride) => 
          ride.status == AppConstants.rideStatusSearching
        ).toList();

        // Filter out old rides (older than 15 minutes)
        final validRides = searchingRides.where((ride) =>
          _rideCleanupService.isRideValid(ride.createdAt, maxAgeMinutes: 15)
        ).toList();

        // Filter out rejected rides
        final rejectedIds = await _rejectedRidesService.getRejectedRideIds();
        final availableRides = validRides.where((ride) => 
          !rejectedIds.contains(ride.id)
        ).toList();

        setState(() {
          _availableRides = availableRides;
        });

        // Check for new rides that haven't been shown yet
        // Only show popup if no popup is currently showing
        if (!_isPopupShowing) {
          for (var ride in availableRides) {
            if (!_shownRideIds.contains(ride.id)) {
              _shownRideIds.add(ride.id);
              // Show popup for this new ride
              _showNewRidePopup(ride);
              break; // Only show one popup at a time
            }
          }
        }
      }
    });
  }

  void _showNewRidePopup(RideModel ride) {
    if (!mounted || _isPopupShowing) return;
    
    _isPopupShowing = true; // Mark popup as showing
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => WillPopScope(
        onWillPop: () async => false, // Prevent back button dismiss
        child: AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.notifications_active, color: Colors.orange),
              const SizedBox(width: 8),
              const Text('New Ride Request!'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.radio_button_checked, color: Colors.green, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      ride.pickup,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_on, color: Colors.red, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      ride.drop,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    ride.vehicleType.toUpperCase(),
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    '₹${ride.price.toInt()}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                _isPopupShowing = false; // Reset flag
                Navigator.pop(context); // Close popup
                // Mark as rejected
                await _rejectedRidesService.rejectRide(ride.id);
                if (mounted) {
                  setState(() {
                    _availableRides.removeWhere((r) => r.id == ride.id);
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Ride rejected'),
                      backgroundColor: Colors.orange,
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              },
              child: const Text('Reject', style: TextStyle(color: Colors.red)),
            ),
            ElevatedButton(
              onPressed: () {
                _isPopupShowing = false; // Reset flag
                Navigator.pop(context); // Close popup
                // Navigate to ride request screen
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => RideRequestScreen(ride: ride),
                  ),
                ).then((_) {
                  // After returning from ride request screen
                  // The ride will either be accepted (navigated to progress) or still available
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
              ),
              child: const Text('View Details'),
            ),
          ],
        ),
      ),
    ).then((_) {
      // Ensure flag is reset when dialog is dismissed
      _isPopupShowing = false;
    });
  }

  void _stopListeningForRideRequests() {
    _rideRequestSubscription?.cancel();
    _rideRequestSubscription = null;
    _shownRideIds.clear(); // Clear shown rides when going offline
    _isPopupShowing = false; // Reset popup flag
    setState(() {
      _availableRides = [];
    });
  }

  void _showAvailableRidesDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Available Ride Requests'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _availableRides.length,
            itemBuilder: (context, index) {
              final ride = _availableRides[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.primaryColor,
                    child: Text(
                      '₹${ride.price.toInt()}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    ride.pickup,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    'To: ${ride.drop}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        onPressed: () async {
                          // Reject this ride
                          await _rejectedRidesService.rejectRide(ride.id);
                          
                          // Remove from available rides list
                          setState(() {
                            _availableRides.removeWhere((r) => r.id == ride.id);
                          });
                          
                          // Close dialog if no more rides
                          if (_availableRides.isEmpty) {
                            Navigator.pop(context);
                          }
                          
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Ride rejected. It won\'t appear again.'),
                              backgroundColor: Colors.orange,
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                        tooltip: 'Reject',
                      ),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context); // Close dialog
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => RideRequestScreen(ride: ride),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        ),
                        child: const Text('View'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleOnlineStatus() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final userId = _authService.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      if (!_isOnline) {
        // Going online - start location tracking
        await _captainService.createOrUpdateCaptain(
          userId: userId,
          isOnline: true,
          lat: 0.0, // Will be updated by location tracking
          lng: 0.0,
          vehicleType: _selectedVehicleType, // Include selected vehicle type
        );

        // Start location tracking
        await _captainService.startLocationTracking(userId);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('You are now online with ${_selectedVehicleType.toUpperCase()}'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        // Going offline
        await _captainService.setCaptainOffline(userId);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You are now offline'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update status: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Captain Dashboard'),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          // OpenStreetMap view
          Expanded(
            flex: 2,
            child: SizedBox(
              width: double.infinity,
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _currentLocation ?? const LatLng(28.6139, 77.2090),
                      initialZoom: 15.0,
                      minZoom: 5.0,
                      maxZoom: 18.0,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.movqk',
                        maxZoom: 18,
                      ),
                      MarkerLayer(
                        markers: [
                          // Current location marker (captain's location)
                          if (_currentLocation != null)
                            Marker(
                              point: _currentLocation!,
                              width: 40,
                              height: 40,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: _isOnline ? Colors.green : Colors.grey,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 3,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.3),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  _selectedVehicleType == AppConstants.vehicleBike
                                      ? Icons.two_wheeler
                                      : _selectedVehicleType == AppConstants.vehicleAuto
                                          ? Icons.agriculture
                                          : Icons.directions_car,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          // Markers for available ride pickup locations
                          ..._availableRides.where((ride) => 
                            ride.pickupLat != null && ride.pickupLng != null
                          ).map((ride) => Marker(
                            point: LatLng(ride.pickupLat!, ride.pickupLng!),
                            width: 40,
                            height: 40,
                            child: GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => RideRequestScreen(ride: ride),
                                  ),
                                );
                              },
                              child: Stack(
                                children: [
                                  const Icon(
                                    Icons.location_on,
                                    color: Colors.orange,
                                    size: 40,
                                  ),
                                  Positioned(
                                    bottom: 8,
                                    left: 0,
                                    right: 0,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '₹${ride.price.toInt()}',
                                        style: const TextStyle(
                                          fontSize: 8,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )).toList(),
                        ],
                      ),
                    ],
                  ),
                  
                  // Status overlay
                  Positioned(
                    top: 20,
                    left: 20,
                    right: 20,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _isOnline 
                            ? Colors.green.withOpacity(0.9)
                            : Colors.grey.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _isOnline ? Icons.check_circle : Icons.offline_bolt,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _statusText,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  // Current location button
                  Positioned(
                    bottom: 20,
                    right: 20,
                    child: FloatingActionButton(
                      mini: true,
                      onPressed: _isLoadingLocation ? null : () {
                        if (_currentLocation != null) {
                          _mapController.move(_currentLocation!, 15.0);
                        } else {
                          _getCurrentLocation();
                        }
                      },
                      child: _isLoadingLocation
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom section with toggle and stats
          Container(
            padding: const EdgeInsets.all(20.0),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 10,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: Column(
              children: [
                // Status text
                Text(
                  _statusText,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: _isOnline ? Colors.green : Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 20),

                // Vehicle Type Selection (only when offline)
                if (!_isOnline) ...[
                  const Text(
                    'Select Your Vehicle Type',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _VehicleTypeCard(
                          vehicleType: AppConstants.vehicleBike,
                          title: 'Bike',
                          icon: Icons.two_wheeler,
                          isSelected: _selectedVehicleType == AppConstants.vehicleBike,
                          onTap: () {
                            setState(() {
                              _selectedVehicleType = AppConstants.vehicleBike;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _VehicleTypeCard(
                          vehicleType: AppConstants.vehicleAuto,
                          title: 'Auto',
                          icon: Icons.agriculture,
                          isSelected: _selectedVehicleType == AppConstants.vehicleAuto,
                          onTap: () {
                            setState(() {
                              _selectedVehicleType = AppConstants.vehicleAuto;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _VehicleTypeCard(
                          vehicleType: AppConstants.vehicleMini,
                          title: 'Mini',
                          icon: Icons.directions_car,
                          isSelected: _selectedVehicleType == AppConstants.vehicleMini,
                          onTap: () {
                            setState(() {
                              _selectedVehicleType = AppConstants.vehicleMini;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],

                // Online/Offline Toggle Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _toggleOnlineStatus,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isOnline ? Colors.red : Colors.green,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _isOnline ? Icons.stop : Icons.play_arrow,
                                size: 24,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _isOnline ? 'Go Offline' : 'Go Online',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 20),

                // Today's Earnings Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Text(
                          'Today\'s Earnings',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '₹${_todayEarnings.toStringAsFixed(0)}',
                          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$_todayRides rides completed',
                          style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                ),

                // Available Rides Button (only when online)
                if (_isOnline && _availableRides.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () {
                        _showAvailableRidesDialog();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.notifications_active, size: 24),
                          const SizedBox(width: 8),
                          Text(
                            '${_availableRides.length} Ride Request${_availableRides.length > 1 ? 's' : ''} Available',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VehicleTypeCard extends StatelessWidget {
  final String vehicleType;
  final String title;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _VehicleTypeCard({
    required this.vehicleType,
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor.withOpacity(0.1) : Colors.grey[100],
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : Colors.grey[300]!,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 24,
              color: isSelected ? AppTheme.primaryColor : Colors.grey[600],
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? AppTheme.primaryColor : Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EarningsTab extends StatefulWidget {
  const _EarningsTab();

  @override
  State<_EarningsTab> createState() => _EarningsTabState();
}

class _EarningsTabState extends State<_EarningsTab> {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();
  
  List<RideModel> _completedRides = [];
  bool _isLoading = true;
  double _todayEarnings = 0.0;
  int _todayRides = 0;
  double _weekEarnings = 0.0;
  int _weekRides = 0;
  double _monthEarnings = 0.0;
  int _monthRides = 0;

  @override
  void initState() {
    super.initState();
    _loadEarnings();
  }

  Future<void> _loadEarnings() async {
    final userId = _authService.currentUser?.uid;
    if (userId == null) return;

    try {
      // Get all completed rides for this captain
      _firestoreService.getUserRides(userId, 'captain').listen((rides) {
        if (!mounted) return;

        // Filter only paid rides
        final paidRides = rides.where((ride) => 
          ride.status == AppConstants.rideStatusPaid ||
          ride.status == AppConstants.rideStatusCompleted
        ).toList();

        // Calculate earnings
        final now = DateTime.now();
        final todayStart = DateTime(now.year, now.month, now.day);
        final weekStart = now.subtract(Duration(days: now.weekday - 1));
        final monthStart = DateTime(now.year, now.month, 1);

        double todayTotal = 0;
        int todayCount = 0;
        double weekTotal = 0;
        int weekCount = 0;
        double monthTotal = 0;
        int monthCount = 0;

        for (var ride in paidRides) {
          if (ride.createdAt.isAfter(todayStart)) {
            todayTotal += ride.price;
            todayCount++;
          }
          if (ride.createdAt.isAfter(weekStart)) {
            weekTotal += ride.price;
            weekCount++;
          }
          if (ride.createdAt.isAfter(monthStart)) {
            monthTotal += ride.price;
            monthCount++;
          }
        }

        setState(() {
          _completedRides = paidRides;
          _todayEarnings = todayTotal;
          _todayRides = todayCount;
          _weekEarnings = weekTotal;
          _weekRides = weekCount;
          _monthEarnings = monthTotal;
          _monthRides = monthCount;
          _isLoading = false;
        });
      });
    } catch (e) {
      print('Error loading earnings: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        appBar: null,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Earnings'),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Today's Earnings Card
            Card(
              elevation: 4,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.green, Colors.green.withOpacity(0.7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Today\'s Earnings',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '₹${_todayEarnings.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$_todayRides rides completed',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            
            // Stats Row
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    title: 'This Week',
                    value: '₹${_weekEarnings.toStringAsFixed(0)}',
                    subtitle: '$_weekRides rides',
                    icon: Icons.calendar_view_week,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    title: 'This Month',
                    value: '₹${_monthEarnings.toStringAsFixed(0)}',
                    subtitle: '$_monthRides rides',
                    icon: Icons.calendar_month,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Recent Earnings
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent Earnings',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${_completedRides.length} total',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            Expanded(
              child: _completedRides.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.monetization_on,
                            size: 64,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'No earnings yet',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Complete rides to start earning',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _completedRides.length,
                      itemBuilder: (context, index) {
                        final ride = _completedRides[index];
                        return _EarningTile(
                          time: _formatTime(ride.createdAt),
                          route: '${ride.pickup} → ${ride.drop}',
                          amount: '₹${ride.price.toInt()}',
                          vehicleType: ride.vehicleType.toUpperCase(),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays == 0) {
      return '${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else {
      return '${dateTime.day}/${dateTime.month}';
    }
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EarningTile extends StatelessWidget {
  final String time;
  final String route;
  final String amount;
  final String vehicleType;

  const _EarningTile({
    required this.time,
    required this.route,
    required this.amount,
    required this.vehicleType,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const CircleAvatar(
        backgroundColor: Colors.green,
        child: Icon(Icons.monetization_on, color: Colors.white),
      ),
      title: Text(route),
      subtitle: Text('$time • $vehicleType'),
      trailing: Text(
        amount,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: Colors.green,
          fontSize: 16,
        ),
      ),
    );
  }
}