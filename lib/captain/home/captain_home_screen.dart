import 'package:flutter/material.dart';
import 'dart:async';
import '../../core/theme/app_theme.dart';
import '../../services/auth_service.dart';
import '../../services/captain_service.dart';
import '../../history/ride_history_screen.dart';
import '../../profile/profile_screen.dart';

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
  StreamSubscription? _rideRequestSubscription;
  StreamSubscription? _captainStatusSubscription;
  bool _isOnline = false;
  bool _isLoading = false;
  String _statusText = 'You are Offline';

  @override
  void initState() {
    super.initState();
    _initializeCaptainStatus();
  }

  @override
  void dispose() {
    _rideRequestSubscription?.cancel();
    _captainStatusSubscription?.cancel();
    _captainService.dispose();
    super.dispose();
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
      }
    });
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
        );

        // Start location tracking
        await _captainService.startLocationTracking(userId);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You are now online and tracking location'),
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
          // Map view (placeholder for now)
          Expanded(
            flex: 2,
            child: Container(
              width: double.infinity,
              color: Colors.grey[200],
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.map,
                      size: 80,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Map view will be integrated here',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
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
                        const Text(
                          '₹0',
                          style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '0 rides completed',
                          style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                        ),
                      ],
                    ),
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

class _EarningsTab extends StatelessWidget {
  const _EarningsTab();

  @override
  Widget build(BuildContext context) {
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
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Today\'s Earnings',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '₹450.00',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '6 rides completed',
                      style: TextStyle(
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
                    value: '₹2,850',
                    subtitle: '28 rides',
                    icon: Icons.calendar_view_week,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    title: 'This Month',
                    value: '₹12,400',
                    subtitle: '124 rides',
                    icon: Icons.calendar_month,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Recent Earnings
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Recent Earnings',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            Expanded(
              child: ListView(
                children: const [
                  _EarningTile(
                    time: '2:30 PM',
                    route: 'Airport → Downtown',
                    amount: '₹250',
                    vehicleType: 'Mini',
                  ),
                  _EarningTile(
                    time: '1:15 PM',
                    route: 'Mall → Residential Area',
                    amount: '₹80',
                    vehicleType: 'Auto',
                  ),
                  _EarningTile(
                    time: '11:45 AM',
                    route: 'Office → Restaurant',
                    amount: '₹120',
                    vehicleType: 'Mini',
                  ),
                  _EarningTile(
                    time: '10:20 AM',
                    route: 'Home → Office',
                    amount: '₹60',
                    vehicleType: 'Bike',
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