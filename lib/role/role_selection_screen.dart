import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../services/auth_service.dart';
import '../rider/home/rider_home_screen.dart';
import '../captain/home/captain_home_screen.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  final AuthService _authService = AuthService();
  bool _isLoading = false;
  String? _selectedRole;

  @override
  void initState() {
    super.initState();
    // Removed Firestore connection test for now
  }

  Future<void> _selectRole(String role) async {
    setState(() {
      _isLoading = true;
      _selectedRole = role;
    });

    try {
      print('Selecting role: $role');
      
      // Save role locally (this is the primary storage for now)
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_role', role);
      print('Role saved locally: $role');

      // Small delay to show loading state
      await Future.delayed(const Duration(milliseconds: 500));

      if (!mounted) return;

      // Navigate to home screen
      if (role == AppConstants.roleRider) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const RiderHomeScreen()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const CaptainHomeScreen()),
        );
      }
      
    } catch (e) {
      print('Error selecting role: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save role: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _selectedRole = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Title
              const Text(
                'Choose Your Role',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              
              const Text(
                'How would you like to use Movqk?',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),

              // Rider Card
              _RoleCard(
                icon: Icons.person,
                title: 'Book a Ride',
                subtitle: 'Find rides quickly and safely',
                role: AppConstants.roleRider,
                isLoading: _isLoading && _selectedRole == AppConstants.roleRider,
                onTap: () => _selectRole(AppConstants.roleRider),
              ),
              const SizedBox(height: 24),

              // Captain Card
              _RoleCard(
                icon: Icons.drive_eta,
                title: 'Drive & Earn',
                subtitle: 'Start earning by giving rides',
                role: AppConstants.roleCaptain,
                isLoading: _isLoading && _selectedRole == AppConstants.roleCaptain,
                onTap: () => _selectRole(AppConstants.roleCaptain),
              ),
              const SizedBox(height: 48),

              // Note
              const Text(
                'You can change your role later in settings',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String role;
  final bool isLoading;
  final VoidCallback onTap;

  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.role,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: InkWell(
        onTap: isLoading ? null : onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              // Icon
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(40),
                ),
                child: Icon(
                  icon,
                  size: 40,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(height: 16),

              // Title
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),

              // Subtitle
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              // Loading or Arrow
              if (isLoading)
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                const Icon(
                  Icons.arrow_forward,
                  color: AppTheme.primaryColor,
                ),
            ],
          ),
        ),
      ),
    );
  }
}