import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'dart:async';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../services/firestore_service.dart';
import '../../services/auth_service.dart';
import '../../models/ride_model.dart';
import 'ride_found_screen.dart';

class RideSearchingScreen extends StatefulWidget {
  final String pickup;
  final String drop;
  final String vehicleType;
  final double fare;

  const RideSearchingScreen({
    super.key,
    required this.pickup,
    required this.drop,
    required this.vehicleType,
    required this.fare,
  });

  @override
  State<RideSearchingScreen> createState() => _RideSearchingScreenState();
}

class _RideSearchingScreenState extends State<RideSearchingScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();
  Timer? _timeoutTimer;
  String? _rideId;
  StreamSubscription? _rideSubscription;

  @override
  void initState() {
    super.initState();
    _createRideRequest();
    _startTimeout();
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    _rideSubscription?.cancel();
    super.dispose();
  }

  Future<void> _createRideRequest() async {
    try {
      // Create ride request
      RideModel ride = RideModel(
        id: '', // Will be set by Firestore
        riderId: _authService.currentUser!.uid,
        pickup: widget.pickup,
        drop: widget.drop,
        status: AppConstants.rideStatusSearching,
        price: widget.fare,
        vehicleType: widget.vehicleType,
        createdAt: DateTime.now(),
      );

      String rideId = await _firestoreService.createRide(ride);
      _rideId = rideId;

      // Listen for ride updates
      _rideSubscription = _firestoreService.getRideById(rideId).listen((rideModel) {
        if (rideModel != null && rideModel.status == AppConstants.rideStatusAccepted) {
          // Ride accepted by captain
          _navigateToRideFound(rideModel);
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create ride request: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  void _startTimeout() {
    _timeoutTimer = Timer(const Duration(seconds: 60), () {
      if (mounted) {
        _showTimeoutDialog();
      }
    });
  }

  void _navigateToRideFound(RideModel ride) {
    _timeoutTimer?.cancel();
    _rideSubscription?.cancel();
    
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => RideFoundScreen(ride: ride),
      ),
    );
  }

  void _showTimeoutDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('No Captains Found'),
        content: const Text('Sorry, no captains are available in your area right now. Please try again later.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Go back to vehicle selection
            },
            child: const Text('Try Again'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.popUntil(context, (route) => route.isFirst); // Go to home
            },
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _cancelSearch() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Ride'),
        content: const Text('Are you sure you want to cancel this ride request?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Go back
            },
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Finding Captain'),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Loading animation
            const SpinKitRipple(
              color: AppTheme.primaryColor,
              size: 120.0,
            ),
            const SizedBox(height: 32),

            // Status text
            const Text(
              'Searching for nearby captains...',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),

            const Text(
              'This may take a few moments',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 48),

            // Trip details card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.radio_button_checked, color: Colors.green, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.pickup,
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.location_on, color: Colors.red, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.drop,
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${widget.vehicleType.toUpperCase()}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '₹${widget.fare.toInt()}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 48),

            // Cancel button
            OutlinedButton(
              onPressed: _cancelSearch,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              ),
              child: const Text('Cancel Search'),
            ),
          ],
        ),
      ),
    );
  }
}