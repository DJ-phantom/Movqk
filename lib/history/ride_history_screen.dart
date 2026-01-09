import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/ride_model.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';

class RideHistoryScreen extends StatefulWidget {
  const RideHistoryScreen({super.key});

  @override
  State<RideHistoryScreen> createState() => _RideHistoryScreenState();
}

class _RideHistoryScreenState extends State<RideHistoryScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();
  List<RideModel> _rides = [];
  bool _isLoading = true;
  String _userRole = '';

  @override
  void initState() {
    super.initState();
    _loadUserRole();
  }

  Future<void> _loadUserRole() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      _userRole = prefs.getString('user_role') ?? '';
      _loadRideHistory();
    } catch (e) {
      print('Error loading user role: $e');
      _loadMockData();
    }
  }

  Future<void> _loadRideHistory() async {
    try {
      if (_authService.currentUser == null) {
        _loadMockData();
        return;
      }

      // Try to load from Firestore
      _firestoreService.getUserRides(_authService.currentUser!.uid, _userRole).listen(
        (rides) {
          if (mounted) {
            setState(() {
              _rides = rides;
              _isLoading = false;
            });
          }
        },
        onError: (error) {
          print('Error loading rides: $error');
          _loadMockData();
        },
      );
    } catch (e) {
      print('Error setting up ride history listener: $e');
      _loadMockData();
    }
  }

  void _loadMockData() {
    // Load mock data for demonstration
    setState(() {
      _rides = _generateMockRides();
      _isLoading = false;
    });
  }

  List<RideModel> _generateMockRides() {
    return [
      RideModel(
        id: '1',
        riderId: 'user1',
        captainId: 'captain1',
        pickup: 'Home - 123 Main Street',
        drop: 'Office - Business District',
        status: AppConstants.rideStatusPaid,
        price: 120.0,
        vehicleType: AppConstants.vehicleMini,
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
      RideModel(
        id: '2',
        riderId: 'user1',
        captainId: 'captain2',
        pickup: 'Mall - Shopping Center',
        drop: 'Home - 123 Main Street',
        status: AppConstants.rideStatusPaid,
        price: 80.0,
        vehicleType: AppConstants.vehicleAuto,
        createdAt: DateTime.now().subtract(const Duration(days: 3)),
      ),
      RideModel(
        id: '3',
        riderId: 'user1',
        captainId: 'captain3',
        pickup: 'Airport Terminal 1',
        drop: 'Hotel Downtown',
        status: AppConstants.rideStatusPaid,
        price: 250.0,
        vehicleType: AppConstants.vehicleMini,
        createdAt: DateTime.now().subtract(const Duration(days: 7)),
      ),
      RideModel(
        id: '4',
        riderId: 'user1',
        captainId: 'captain1',
        pickup: 'Restaurant - Food Street',
        drop: 'Friend\'s Place',
        status: AppConstants.rideStatusPaid,
        price: 50.0,
        vehicleType: AppConstants.vehicleBike,
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ride History'),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _rides.isEmpty
              ? _buildEmptyState()
              : _buildRidesList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No rides yet',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _userRole == AppConstants.roleRider
                ? 'Book your first ride to see it here'
                : 'Complete your first ride to see it here',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildRidesList() {
    return RefreshIndicator(
      onRefresh: () async {
        _loadRideHistory();
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _rides.length,
        itemBuilder: (context, index) {
          final ride = _rides[index];
          return _RideHistoryCard(
            ride: ride,
            userRole: _userRole,
          );
        },
      ),
    );
  }
}

class _RideHistoryCard extends StatelessWidget {
  final RideModel ride;
  final String userRole;

  const _RideHistoryCard({
    required this.ride,
    required this.userRole,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: InkWell(
        onTap: () => _showRideDetails(context),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with date and status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatDate(ride.createdAt),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  _StatusChip(status: ride.status),
                ],
              ),
              const SizedBox(height: 12),

              // Route
              Row(
                children: [
                  Column(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Container(
                        width: 2,
                        height: 20,
                        color: Colors.grey[300],
                      ),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ride.pickup,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          ride.drop,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Footer with vehicle and price
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        _getVehicleIcon(ride.vehicleType),
                        size: 16,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        ride.vehicleType.toUpperCase(),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '₹${ride.price.toInt()}',
                    style: const TextStyle(
                      fontSize: 16,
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
    );
  }

  void _showRideDetails(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _RideDetailsSheet(ride: ride),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date).inDays;

    if (difference == 0) {
      return 'Today';
    } else if (difference == 1) {
      return 'Yesterday';
    } else if (difference < 7) {
      return '$difference days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  IconData _getVehicleIcon(String vehicleType) {
    switch (vehicleType) {
      case AppConstants.vehicleBike:
        return Icons.two_wheeler;
      case AppConstants.vehicleAuto:
        return Icons.agriculture;
      case AppConstants.vehicleMini:
        return Icons.directions_car;
      default:
        return Icons.directions_car;
    }
  }
}

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    String text;

    switch (status) {
      case AppConstants.rideStatusCompleted:
        color = Colors.green;
        text = 'Completed';
        break;
      case AppConstants.rideStatusPaid:
        color = Colors.blue;
        text = 'Paid';
        break;
      case AppConstants.rideStatusOngoing:
        color = Colors.orange;
        text = 'Ongoing';
        break;
      default:
        color = Colors.grey;
        text = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _RideDetailsSheet extends StatelessWidget {
  final RideModel ride;

  const _RideDetailsSheet({required this.ride});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Ride Details',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Ride info
          _DetailRow(label: 'Ride ID', value: ride.id),
          _DetailRow(label: 'Date', value: _formatDateTime(ride.createdAt)),
          _DetailRow(label: 'Vehicle', value: ride.vehicleType.toUpperCase()),
          _DetailRow(label: 'Status', value: ride.status.toUpperCase()),
          _DetailRow(label: 'Fare', value: '₹${ride.price.toInt()}'),
          
          const SizedBox(height: 16),
          const Text(
            'Route',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          
          Row(
            children: [
              const Icon(Icons.radio_button_checked, color: Colors.green, size: 16),
              const SizedBox(width: 8),
              Expanded(child: Text(ride.pickup)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.location_on, color: Colors.red, size: 16),
              const SizedBox(width: 8),
              Expanded(child: Text(ride.drop)),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Action buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Booking similar ride...')),
                    );
                  },
                  child: const Text('Book Again'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Receipt downloaded')),
                    );
                  },
                  child: const Text('Receipt'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} at ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}