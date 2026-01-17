import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../models/ride_model.dart';
import '../../services/firestore_service.dart';
import '../../services/location_service.dart';
import '../home/captain_home_screen.dart';

class CaptainRideProgressScreen extends StatefulWidget {
  final RideModel ride;

  const CaptainRideProgressScreen({
    super.key,
    required this.ride,
  });

  @override
  State<CaptainRideProgressScreen> createState() => _CaptainRideProgressScreenState();
}

class _CaptainRideProgressScreenState extends State<CaptainRideProgressScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final LocationService _locationService = LocationService.instance;
  final MapController _mapController = MapController();
  
  bool _isStartingRide = false;
  bool _isCompletingRide = false;
  String _currentStatus = '';
  
  List<LatLng> _routePoints = [];
  bool _isLoadingRoute = false;
  double? _distance;
  int? _estimatedTime;
  Timer? _locationUpdateTimer;

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.ride.status;
    _loadRoute();
    _startLocationUpdates();
  }

  @override
  void dispose() {
    _locationUpdateTimer?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  void _startLocationUpdates() {
    // Update captain's location every 5 seconds
    _locationUpdateTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      try {
        final position = await _locationService.getCurrentPosition();
        if (position != null && mounted) {
          // Update captain location in Firestore
          await _firestoreService.updateCaptainLocation(
            widget.ride.id,
            position.latitude,
            position.longitude,
          );
        }
      } catch (e) {
        print('Error updating location: $e');
      }
    });
  }

  Future<void> _loadRoute() async {
    if (widget.ride.pickupLat == null || widget.ride.dropLat == null) {
      return;
    }

    setState(() {
      _isLoadingRoute = true;
    });

    try {
      // Determine which route to show based on status
      double startLat, startLng, endLat, endLng;
      
      if (_currentStatus == AppConstants.rideStatusAccepted) {
        // Show route to pickup location
        final currentPos = await _locationService.getCurrentPosition();
        if (currentPos != null) {
          startLat = currentPos.latitude;
          startLng = currentPos.longitude;
        } else {
          startLat = widget.ride.pickupLat!;
          startLng = widget.ride.pickupLng!;
        }
        endLat = widget.ride.pickupLat!;
        endLng = widget.ride.pickupLng!;
      } else {
        // Show route from pickup to drop
        startLat = widget.ride.pickupLat!;
        startLng = widget.ride.pickupLng!;
        endLat = widget.ride.dropLat!;
        endLng = widget.ride.dropLng!;
      }

      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '$startLng,$startLat;$endLng,$endLat'
        '?overview=full&geometries=geojson'
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          final geometry = route['geometry'];
          
          if (geometry != null && geometry['coordinates'] != null) {
            final coordinates = geometry['coordinates'] as List;
            
            setState(() {
              _routePoints = coordinates.map<LatLng>((coord) {
                return LatLng(coord[1].toDouble(), coord[0].toDouble());
              }).toList();
              
              _distance = (route['distance'] / 1000).toDouble();
              _estimatedTime = (route['duration'] / 60).round();
            });
            
            if (_routePoints.isNotEmpty) {
              _fitMapToRoute();
            }
          }
        }
      }
    } catch (e) {
      print('Error loading route: $e');
    } finally {
      setState(() {
        _isLoadingRoute = false;
      });
    }
  }

  void _fitMapToRoute() {
    if (_routePoints.isEmpty) return;
    
    double minLat = _routePoints[0].latitude;
    double maxLat = _routePoints[0].latitude;
    double minLng = _routePoints[0].longitude;
    double maxLng = _routePoints[0].longitude;
    
    for (var point in _routePoints) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }
    
    final center = LatLng((minLat + maxLat) / 2, (minLng + maxLng) / 2);
    _mapController.move(center, 13.0);
  }

  Future<void> _startRide() async {
    setState(() {
      _isStartingRide = true;
    });

    try {
      await _firestoreService.updateRideStatus(
        widget.ride.id,
        AppConstants.rideStatusOngoing,
      );

      setState(() {
        _currentStatus = AppConstants.rideStatusOngoing;
      });

      // Reload route for the new destination
      _loadRoute();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ride started!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to start ride: ${e.toString()}'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    } finally {
      setState(() {
        _isStartingRide = false;
      });
    }
  }

  Future<void> _completeRide() async {
    setState(() {
      _isCompletingRide = true;
    });

    try {
      await _firestoreService.updateRideStatus(
        widget.ride.id,
        AppConstants.rideStatusCompleted,
      );

      if (!mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('Ride Completed'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 60,
              ),
              const SizedBox(height: 16),
              Text(
                'You earned ₹${widget.ride.price.toInt()}!',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const CaptainHomeScreen()),
                  (route) => false,
                );
              },
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to complete ride: ${e.toString()}'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    } finally {
      setState(() {
        _isCompletingRide = false;
      });
    }
  }

  String _getStatusText() {
    switch (_currentStatus) {
      case AppConstants.rideStatusAccepted:
        return 'Going to pickup';
      case AppConstants.rideStatusOngoing:
        return 'Ride in progress';
      default:
        return 'Ride accepted';
    }
  }

  Color _getStatusColor() {
    switch (_currentStatus) {
      case AppConstants.rideStatusAccepted:
        return Colors.orange;
      case AppConstants.rideStatusOngoing:
        return Colors.green;
      default:
        return AppTheme.primaryColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Current Ride'),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          // Map view
          Expanded(
            flex: 2,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: widget.ride.pickupLat != null
                        ? LatLng(widget.ride.pickupLat!, widget.ride.pickupLng!)
                        : const LatLng(28.6139, 77.2090),
                    initialZoom: 13.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.movqk',
                    ),
                    // Route polyline
                    if (_routePoints.isNotEmpty)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: _routePoints,
                            strokeWidth: 4.0,
                            color: AppTheme.primaryColor,
                            borderStrokeWidth: 2.0,
                            borderColor: Colors.white,
                          ),
                        ],
                      ),
                    // Markers
                    MarkerLayer(
                      markers: [
                        // Pickup marker
                        if (widget.ride.pickupLat != null)
                          Marker(
                            point: LatLng(widget.ride.pickupLat!, widget.ride.pickupLng!),
                            width: 40,
                            height: 40,
                            child: const Icon(
                              Icons.radio_button_checked,
                              color: Colors.green,
                              size: 40,
                            ),
                          ),
                        // Drop marker
                        if (widget.ride.dropLat != null)
                          Marker(
                            point: LatLng(widget.ride.dropLat!, widget.ride.dropLng!),
                            width: 40,
                            height: 40,
                            child: const Icon(
                              Icons.location_on,
                              color: Colors.red,
                              size: 40,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                
                // Loading indicator
                if (_isLoadingRoute)
                  Positioned(
                    top: 16,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Loading route...',
                              style: TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                
                // Distance and ETA overlay
                if (_distance != null && _estimatedTime != null)
                  Positioned(
                    top: 16,
                    left: 16,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.straighten, size: 16, color: AppTheme.primaryColor),
                              const SizedBox(width: 4),
                              Text(
                                '${_distance!.toStringAsFixed(1)} km',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.access_time, size: 16, color: AppTheme.primaryColor),
                              const SizedBox(width: 4),
                              Text(
                                '$_estimatedTime min',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Ride details
          Expanded(
            flex: 1,
            child: Container(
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status
                  Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: _getStatusColor(),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _getStatusText(),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: _getStatusColor(),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '₹${widget.ride.price.toInt()}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Trip details
                  Row(
                    children: [
                      const Icon(Icons.radio_button_checked, color: Colors.green, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.ride.pickup,
                          style: const TextStyle(fontSize: 14),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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
                          widget.ride.drop,
                          style: const TextStyle(fontSize: 14),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Vehicle type
                  Text(
                    'Vehicle: ${widget.ride.vehicleType.toUpperCase()}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  const Spacer(),

                  // Action button
                  SizedBox(
                    width: double.infinity,
                    child: _currentStatus == AppConstants.rideStatusAccepted
                        ? ElevatedButton(
                            onPressed: _isStartingRide ? null : _startRide,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              backgroundColor: Colors.green,
                            ),
                            child: _isStartingRide
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : const Text(
                                    'Start Ride',
                                    style: TextStyle(fontSize: 18),
                                  ),
                          )
                        : ElevatedButton(
                            onPressed: _isCompletingRide ? null : _completeRide,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            child: _isCompletingRide
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : const Text(
                                    'Complete Ride',
                                    style: TextStyle(fontSize: 18),
                                  ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}