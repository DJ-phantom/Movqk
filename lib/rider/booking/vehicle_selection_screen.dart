import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../services/firestore_service.dart';
import '../../services/auth_service.dart';
import '../../services/fare_calculation_service.dart';
import '../../services/location_service.dart';
import '../../models/ride_model.dart';
import 'ride_searching_screen.dart';

class VehicleSelectionScreen extends StatefulWidget {
  final String pickup;
  final String drop;
  final double? pickupLat;
  final double? pickupLng;
  final double? dropLat;
  final double? dropLng;

  const VehicleSelectionScreen({
    super.key,
    required this.pickup,
    required this.drop,
    this.pickupLat,
    this.pickupLng,
    this.dropLat,
    this.dropLng,
  });

  @override
  State<VehicleSelectionScreen> createState() => _VehicleSelectionScreenState();
}

class _VehicleSelectionScreenState extends State<VehicleSelectionScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();
  final FareCalculationService _fareService = FareCalculationService();
  final LocationService _locationService = LocationService.instance;
  
  String? _selectedVehicle;
  bool _isBookingRide = false;
  double? _distanceInKm; // Distance calculated from route
  bool _isCalculatingDistance = true;

  @override
  void initState() {
    super.initState();
    _calculateDistance();
  }

  /// Calculate distance between pickup and drop locations
  Future<void> _calculateDistance() async {
    if (widget.pickupLat == null || widget.pickupLng == null ||
        widget.dropLat == null || widget.dropLng == null) {
      // If coordinates not available, use default distance or skip calculation
      setState(() {
        _distanceInKm = null;
        _isCalculatingDistance = false;
      });
      return;
    }

    try {
      // Try to get distance from OSRM routing API
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${widget.pickupLng},${widget.pickupLat};'
        '${widget.dropLng},${widget.dropLat}'
        '?overview=false'
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          // Distance is in meters, convert to kilometers
          final distanceInMeters = route['distance'];
          setState(() {
            _distanceInKm = (distanceInMeters / 1000).toDouble();
            _isCalculatingDistance = false;
          });
          return;
        }
      }

      // Fallback: Calculate straight-line distance
      final distance = _locationService.calculateDistance(
        widget.pickupLat!,
        widget.pickupLng!,
        widget.dropLat!,
        widget.dropLng!,
      );

      setState(() {
        _distanceInKm = distance;
        _isCalculatingDistance = false;
      });
    } catch (e) {
      print('Error calculating distance: $e');
      // Fallback: Calculate straight-line distance
      try {
        final distance = _locationService.calculateDistance(
          widget.pickupLat!,
          widget.pickupLng!,
          widget.dropLat!,
          widget.dropLng!,
        );
        setState(() {
          _distanceInKm = distance;
          _isCalculatingDistance = false;
        });
      } catch (e2) {
        print('Error with fallback distance: $e2');
        setState(() {
          _distanceInKm = null;
          _isCalculatingDistance = false;
        });
      }
    }
  }

  void _selectVehicle(String vehicleType) {
    setState(() {
      _selectedVehicle = vehicleType;
    });
  }

  Future<void> _bookRide() async {
    if (_selectedVehicle == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a vehicle type'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final userId = _authService.currentUser?.uid;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login to book a ride'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isBookingRide = true;
    });

    try {
      // Create ride request in Firestore
      final rideData = RideModel(
        id: '', // Will be set by Firestore
        riderId: userId,
        captainId: null, // No captain assigned yet
        pickup: widget.pickup,
        drop: widget.drop,
        status: AppConstants.rideStatusSearching,
        price: _getFare(_selectedVehicle!).toDouble(), // Convert int to double for model
        vehicleType: _selectedVehicle!,
        createdAt: DateTime.now(),
        pickupLat: widget.pickupLat,
        pickupLng: widget.pickupLng,
        dropLat: widget.dropLat,
        dropLng: widget.dropLng,
        distance: _distanceInKm, // Store calculated distance
      );

      String rideId = await _firestoreService.createRide(rideData);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ride request created! Searching for captains...'),
            backgroundColor: Colors.green,
          ),
        );

        // Navigate to ride searching screen
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => RideSearchingScreen(
              rideId: rideId,
              pickup: widget.pickup,
              drop: widget.drop,
              vehicleType: _selectedVehicle!,
              fare: _getFare(_selectedVehicle!).toDouble(),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create ride request: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isBookingRide = false;
        });
      }
    }
  }

  /// Get fare for selected vehicle type using distance-based calculation
  /// If distance is not available, falls back to base fare
  int _getFare(String vehicleType) {
    if (_distanceInKm != null && _distanceInKm! > 0) {
      // Use distance-based fare calculation
      return _fareService.calculateFare(_distanceInKm!, vehicleType);
    } else {
      // Fallback to base fare if distance not available
      return _fareService.getBaseFare(vehicleType);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Vehicle'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Trip details
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Trip Details',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.radio_button_checked, color: Colors.green, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'From: ${widget.pickup}',
                            style: const TextStyle(fontSize: 14),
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
                            'To: ${widget.drop}',
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Vehicle options
            const Text(
              'Choose your ride',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            Expanded(
              child: ListView(
                children: [
                  _VehicleCard(
                    vehicleType: AppConstants.vehicleBike,
                    title: 'Bike',
                    subtitle: _isCalculatingDistance 
                        ? 'Calculating fare...'
                        : _distanceInKm != null 
                            ? '${_distanceInKm!.toStringAsFixed(1)} km • Quick and affordable'
                            : 'Quick and affordable',
                    fare: _getFare(AppConstants.vehicleBike).toDouble(),
                    icon: Icons.two_wheeler,
                    isSelected: _selectedVehicle == AppConstants.vehicleBike,
                    onTap: () => _selectVehicle(AppConstants.vehicleBike),
                  ),
                  const SizedBox(height: 12),
                  _VehicleCard(
                    vehicleType: AppConstants.vehicleAuto,
                    title: 'Auto',
                    subtitle: _isCalculatingDistance 
                        ? 'Calculating fare...'
                        : _distanceInKm != null 
                            ? '${_distanceInKm!.toStringAsFixed(1)} km • Comfortable 3-wheeler'
                            : 'Comfortable 3-wheeler',
                    fare: _getFare(AppConstants.vehicleAuto).toDouble(),
                    icon: Icons.agriculture,
                    isSelected: _selectedVehicle == AppConstants.vehicleAuto,
                    onTap: () => _selectVehicle(AppConstants.vehicleAuto),
                  ),
                  const SizedBox(height: 12),
                  _VehicleCard(
                    vehicleType: AppConstants.vehicleMini,
                    title: 'Mini',
                    subtitle: _isCalculatingDistance 
                        ? 'Calculating fare...'
                        : _distanceInKm != null 
                            ? '${_distanceInKm!.toStringAsFixed(1)} km • AC car for comfort'
                            : 'AC car for comfort',
                    fare: _getFare(AppConstants.vehicleMini).toDouble(),
                    icon: Icons.directions_car,
                    isSelected: _selectedVehicle == AppConstants.vehicleMini,
                    onTap: () => _selectVehicle(AppConstants.vehicleMini),
                  ),
                ],
              ),
            ),

            // Book ride button
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16.0),
              child: ElevatedButton(
                onPressed: _isBookingRide ? null : _bookRide,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isBookingRide
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Creating Ride Request...',
                            style: TextStyle(fontSize: 16),
                          ),
                        ],
                      )
                    : Text(
                        _selectedVehicle != null 
                          ? 'Book ${_selectedVehicle!.toUpperCase()} - ₹${_getFare(_selectedVehicle!)}'
                          : 'Select a vehicle',
                        style: const TextStyle(fontSize: 16),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  final String vehicleType;
  final String title;
  final String subtitle;
  final double fare; // Keep as double for compatibility
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _VehicleCard({
    required this.vehicleType,
    required this.title,
    required this.subtitle,
    required this.fare,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: isSelected ? 4 : 1,
      color: isSelected ? AppTheme.primaryColor.withOpacity(0.1) : null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              // Vehicle icon
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: isSelected 
                    ? AppTheme.primaryColor 
                    : Colors.grey.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Icon(
                  icon,
                  color: isSelected ? Colors.white : Colors.grey[600],
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),

              // Vehicle details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? AppTheme.primaryColor : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),

              // Fare and selection indicator
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '₹${fare.toInt()}', // Convert to int for display
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? AppTheme.primaryColor : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (isSelected)
                    const Icon(
                      Icons.check_circle,
                      color: AppTheme.primaryColor,
                      size: 20,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}