import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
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
      
      print('User role loaded: $_userRole');
      
      if (_userRole.isEmpty) {
        print('WARNING: User role is empty! Checking both rider and captain rides.');
      }
      
      _loadRideHistory();
    } catch (e) {
      print('Error loading user role: $e');
      if (mounted) {
        setState(() {
          _rides = [];
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadRideHistory() async {
    try {
      if (_authService.currentUser == null) {
        print('ERROR: No authenticated user found!');
        setState(() {
          _rides = [];
          _isLoading = false;
        });
        return;
      }

      final userId = _authService.currentUser!.uid;
      print('Loading ride history for user: $userId, role: $_userRole');

      // If role is empty, try to load rides as both rider and captain
      if (_userRole.isEmpty) {
        print('Role is empty, loading all rides for this user...');
        
        // Load rides where user is either rider or captain
        _firestore.collection('rides')
            .where('riderId', isEqualTo: userId)
            .snapshots()
            .listen((riderSnapshot) {
          _firestore.collection('rides')
              .where('captainId', isEqualTo: userId)
              .snapshots()
              .listen((captainSnapshot) {
            final allRides = <RideModel>[];
            
            // Add rider rides
            for (var doc in riderSnapshot.docs) {
              allRides.add(RideModel.fromMap(doc.data(), doc.id));
            }
            
            // Add captain rides
            for (var doc in captainSnapshot.docs) {
              allRides.add(RideModel.fromMap(doc.data(), doc.id));
            }
            
            // Remove duplicates and sort
            final uniqueRides = <String, RideModel>{};
            for (var ride in allRides) {
              uniqueRides[ride.id] = ride;
            }
            
            final rides = uniqueRides.values.toList();
            rides.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            
            print('Received ${rides.length} total rides from Firestore');
            for (var ride in rides) {
              print('Ride: ${ride.id}, Status: ${ride.status}, Pickup: ${ride.pickup}');
            }
            
            if (mounted) {
              setState(() {
                _rides = rides;
                _isLoading = false;
              });
            }
          });
        });
      } else {
        // Normal flow with role
        _firestoreService.getUserRides(userId, _userRole).listen(
          (rides) {
            print('Received ${rides.length} rides from Firestore');
            for (var ride in rides) {
              print('Ride: ${ride.id}, Status: ${ride.status}, Pickup: ${ride.pickup}');
            }
            
            if (mounted) {
              setState(() {
                _rides = rides;
                _isLoading = false;
              });
            }
          },
          onError: (error) {
            print('Error loading rides: $error');
            if (mounted) {
              setState(() {
                _rides = [];
                _isLoading = false;
              });
            }
          },
        );
      }
    } catch (e) {
      print('Error setting up ride history listener: $e');
      if (mounted) {
        setState(() {
          _rides = [];
          _isLoading = false;
        });
      }
    }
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
      case AppConstants.rideStatusSearching:
        color = Colors.blue;
        text = 'Searching';
        break;
      case AppConstants.rideStatusAccepted:
        color = Colors.purple;
        text = 'Accepted';
        break;
      case AppConstants.rideStatusOngoing:
        color = Colors.orange;
        text = 'Ongoing';
        break;
      case AppConstants.rideStatusCompleted:
        color = Colors.green;
        text = 'Completed';
        break;
      case AppConstants.rideStatusPaid:
        color = Colors.teal;
        text = 'Paid';
        break;
      case 'CANCELLED':
        color = Colors.red;
        text = 'Cancelled';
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