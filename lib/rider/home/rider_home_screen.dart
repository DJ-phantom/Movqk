import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../core/theme/app_theme.dart';
import '../../services/auth_service.dart';
import '../../services/location_service.dart';
import '../booking/vehicle_selection_screen.dart';
import '../../history/ride_history_screen.dart';
import '../../profile/profile_screen.dart';

class RiderHomeScreen extends StatefulWidget {
  const RiderHomeScreen({super.key});

  @override
  State<RiderHomeScreen> createState() => _RiderHomeScreenState();
}

class _RiderHomeScreenState extends State<RiderHomeScreen> {
  final AuthService _authService = AuthService();
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const _HomeTab(),
    const RideHistoryScreen(),
    const _WalletTab(),
    const ProfileScreen(),
  ];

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
            icon: Icon(Icons.account_balance_wallet),
            label: 'Wallet',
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
  final LocationService _locationService = LocationService.instance;
  final _pickupController = TextEditingController();
  final _dropController = TextEditingController();
  final MapController _mapController = MapController();
  
  bool _isLoadingLocation = false;
  Position? _currentPosition;
  LatLng? _currentLatLng;
  bool _hasLocationPermission = false;
  
  // Map interaction variables
  LatLng? _pickupLocation;
  LatLng? _dropLocation;
  bool _isSelectingPickup = true; // true for pickup, false for drop
  
  // Routing variables
  List<LatLng> _routePoints = [];
  bool _isLoadingRoute = false;

  @override
  void initState() {
    super.initState();
    _requestLocationPermission();
  }

  @override
  void dispose() {
    _pickupController.dispose();
    _dropController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _requestLocationPermission() async {
    final status = await Permission.location.request();
    if (status == PermissionStatus.granted) {
      setState(() {
        _hasLocationPermission = true;
      });
      _getCurrentLocation();
    } else {
      setState(() {
        _hasLocationPermission = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location permission is required to show your current location'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  Future<void> _getRoute() async {
    if (_pickupLocation == null || _dropLocation == null) {
      return;
    }

    setState(() {
      _isLoadingRoute = true;
      _routePoints.clear();
    });

    try {
      // Using OpenRouteService (free OpenStreetMap routing)
      // You can also use OSRM (Open Source Routing Machine) as an alternative
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${_pickupLocation!.longitude},${_pickupLocation!.latitude};'
        '${_dropLocation!.longitude},${_dropLocation!.latitude}'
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
            });
          }
        }
      } else {
        // Fallback: draw a straight line if routing fails
        setState(() {
          _routePoints = [_pickupLocation!, _dropLocation!];
        });
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Routing service unavailable, showing direct line'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      // Fallback: draw a straight line if there's an error
      setState(() {
        _routePoints = [_pickupLocation!, _dropLocation!];
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error getting route: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingRoute = false;
        });
      }
    }
  }

  Future<void> _getCurrentLocation() async {
    if (!_hasLocationPermission) {
      await _requestLocationPermission();
      return;
    }

    setState(() {
      _isLoadingLocation = true;
    });

    try {
      Position? position = await _locationService.getCurrentPosition();
      if (position != null) {
        _currentPosition = position;
        _currentLatLng = LatLng(position.latitude, position.longitude);
        
        // Set current location as pickup if not already set
        if (_pickupLocation == null) {
          _pickupLocation = _currentLatLng;
        }
        
        // Center map on user's location
        _mapController.move(_currentLatLng!, 15.0);
        
        String address = await _locationService.getAddressFromCoordinates(
          position.latitude,
          position.longitude,
        );
        _pickupController.text = address;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to get location: ${e.toString()}'),
            backgroundColor: Colors.orange,
          ),
        );
        _pickupController.text = 'Current Location';
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingLocation = false;
        });
      }
    }
  }

  void _onMapTap(TapPosition tapPosition, LatLng point) async {
    if (_isSelectingPickup) {
      setState(() {
        _pickupLocation = point;
        _isSelectingPickup = false; // Next tap will be for drop location
        _routePoints.clear(); // Clear existing route
      });
      
      // Update pickup address
      try {
        String address = await _locationService.getAddressFromCoordinates(
          point.latitude,
          point.longitude,
        );
        _pickupController.text = address;
      } catch (e) {
        _pickupController.text = 'Selected Location';
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pickup location set. Tap again to set drop location.'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      setState(() {
        _dropLocation = point;
      });
      
      // Update drop address
      try {
        String address = await _locationService.getAddressFromCoordinates(
          point.latitude,
          point.longitude,
        );
        _dropController.text = address;
      } catch (e) {
        _dropController.text = 'Selected Destination';
      }
      
      // Get route between pickup and drop locations
      _getRoute();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Drop location set. Calculating route...'),
          backgroundColor: Colors.blue,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _resetLocations() {
    setState(() {
      _pickupLocation = _currentLatLng;
      _dropLocation = null;
      _isSelectingPickup = true;
      _routePoints.clear(); // Clear the route
    });
    
    if (_currentLatLng != null) {
      _pickupController.text = 'Current Location';
    }
    _dropController.clear();
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Locations reset. Tap on map to set pickup location.'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _bookRide() {
    if (_pickupLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please set pickup location by tapping on the map'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_dropLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please set drop location by tapping on the map'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VehicleSelectionScreen(
          pickup: _pickupController.text,
          drop: _dropController.text,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Book a Ride'),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          // OpenStreetMap
          Expanded(
            flex: 2,
            child: Container(
              width: double.infinity,
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _currentLatLng ?? const LatLng(28.6139, 77.2090), // Default to Delhi
                      initialZoom: 15.0,
                      minZoom: 5.0,
                      maxZoom: 18.0,
                      onTap: _onMapTap,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.movqk',
                        maxZoom: 18,
                      ),
                      // Polyline layer for route
                      if (_routePoints.isNotEmpty)
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: _routePoints,
                              strokeWidth: 4.0,
                              color: Colors.blue,
                              borderStrokeWidth: 2.0,
                              borderColor: Colors.white,
                            ),
                          ],
                        ),
                      MarkerLayer(
                        markers: [
                          // Current location marker (blue dot)
                          if (_currentLatLng != null)
                            Marker(
                              point: _currentLatLng!,
                              width: 20,
                              height: 20,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.blue,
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
                              ),
                            ),
                          // Pickup location marker (green)
                          if (_pickupLocation != null)
                            Marker(
                              point: _pickupLocation!,
                              width: 40,
                              height: 40,
                              child: const Icon(
                                Icons.radio_button_checked,
                                color: Colors.green,
                                size: 40,
                              ),
                            ),
                          // Drop location marker (red)
                          if (_dropLocation != null)
                            Marker(
                              point: _dropLocation!,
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
                  
                  // Map instruction overlay
                  if (_pickupLocation == null || _dropLocation == null || _isLoadingRoute)
                    Positioned(
                      top: 20,
                      left: 20,
                      right: 20,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_isLoadingRoute) ...[
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Calculating route...',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ] else ...[
                              Text(
                                _pickupLocation == null 
                                    ? 'Tap on map to set pickup location'
                                    : 'Tap on map to set drop location',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  
                  // Current location button
                  Positioned(
                    bottom: 80,
                    right: 20,
                    child: FloatingActionButton(
                      mini: true,
                      onPressed: _isLoadingLocation ? null : _getCurrentLocation,
                      child: _isLoadingLocation
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location),
                    ),
                  ),
                  
                  // Reset locations button
                  Positioned(
                    bottom: 20,
                    right: 20,
                    child: FloatingActionButton(
                      mini: true,
                      backgroundColor: Colors.orange,
                      onPressed: _resetLocations,
                      child: const Icon(Icons.refresh),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Booking form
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Pickup location
                TextField(
                  controller: _pickupController,
                  decoration: InputDecoration(
                    labelText: 'Pickup Location',
                    prefixIcon: Icon(
                      Icons.radio_button_checked, 
                      color: _pickupLocation != null ? Colors.green : Colors.grey,
                    ),
                    border: const OutlineInputBorder(),
                    suffixIcon: _pickupLocation != null 
                        ? const Icon(Icons.check_circle, color: Colors.green)
                        : null,
                  ),
                  readOnly: true,
                ),
                const SizedBox(height: 16),

                // Drop location
                TextField(
                  controller: _dropController,
                  decoration: InputDecoration(
                    labelText: 'Drop Location',
                    prefixIcon: Icon(
                      Icons.location_on, 
                      color: _dropLocation != null ? Colors.red : Colors.grey,
                    ),
                    border: const OutlineInputBorder(),
                    suffixIcon: _dropLocation != null 
                        ? const Icon(Icons.check_circle, color: Colors.green)
                        : null,
                  ),
                  readOnly: true,
                ),
                const SizedBox(height: 24),

                // Book ride button
                ElevatedButton(
                  onPressed: _bookRide,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text(
                    'Book Ride',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletTab extends StatelessWidget {
  const _WalletTab();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wallet'),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Balance Card
            Card(
              elevation: 4,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.primaryColor, AppTheme.primaryColor.withOpacity(0.7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Wallet Balance',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '₹250.00',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Add money feature coming soon')),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppTheme.primaryColor,
                            ),
                            child: const Text('Add Money'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Send money feature coming soon')),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.white),
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Send'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            
            // Quick Actions
            Row(
              children: [
                Expanded(
                  child: _QuickActionCard(
                    icon: Icons.credit_card,
                    title: 'Cards',
                    subtitle: '2 cards',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Card management coming soon')),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickActionCard(
                    icon: Icons.history,
                    title: 'Transactions',
                    subtitle: 'View all',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Transaction history coming soon')),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Recent Transactions
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Recent Transactions',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            Expanded(
              child: ListView(
                children: [
                  _TransactionTile(
                    icon: Icons.remove_circle,
                    title: 'Ride Payment',
                    subtitle: 'Today, 2:30 PM',
                    amount: '-₹120',
                    isDebit: true,
                  ),
                  _TransactionTile(
                    icon: Icons.add_circle,
                    title: 'Wallet Top-up',
                    subtitle: 'Yesterday, 5:15 PM',
                    amount: '+₹500',
                    isDebit: false,
                  ),
                  _TransactionTile(
                    icon: Icons.remove_circle,
                    title: 'Ride Payment',
                    subtitle: '2 days ago, 9:45 AM',
                    amount: '-₹80',
                    isDebit: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, size: 32, color: AppTheme.primaryColor),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String amount;
  final bool isDebit;

  const _TransactionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.isDebit,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: isDebit 
            ? Colors.red.withOpacity(0.1) 
            : Colors.green.withOpacity(0.1),
        child: Icon(
          icon,
          color: isDebit ? Colors.red : Colors.green,
        ),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: Text(
        amount,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: isDebit ? Colors.red : Colors.green,
        ),
      ),
    );
  }
}