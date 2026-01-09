import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../auth/login/login_screen.dart';
import '../auth/verification/email_verification_screen.dart';
import '../role/role_selection_screen.dart';
import '../rider/home/rider_home_screen.dart';
import '../captain/home/captain_home_screen.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // Wait for splash duration
    await Future.delayed(AppConstants.splashDuration);

    if (!mounted) return;

    try {
      // Check authentication status
      User? currentUser = _authService.currentUser;

      if (currentUser == null) {
        // Not logged in - go to login
        _navigateToLogin();
        return;
      }

      // User is logged in - check email verification
      await _authService.reloadUser();
      
      if (!_authService.isEmailVerified) {
        // Email not verified - go to verification screen
        _navigateToEmailVerification();
        return;
      }

      // Email verified - check if role is selected
      try {
        UserModel? userData = await _authService.getUserData().timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            throw Exception('Timeout loading user data');
          },
        );
        
        if (userData == null || userData.role.isEmpty) {
          // Role not selected - go to role selection
          _navigateToRoleSelection();
        } else {
          // All good - go to home based on role
          _navigateToHome(userData.role);
        }
      } catch (e) {
        // If can't get user data, go to role selection
        print('Error getting user data: $e');
        _navigateToRoleSelection();
      }
    } catch (e) {
      print('Error during app initialization: $e');
      // On any error, go to login screen
      _navigateToLogin();
    }
  }

  void _navigateToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  void _navigateToEmailVerification() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const EmailVerificationScreen()),
    );
  }

  void _navigateToRoleSelection() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const RoleSelectionScreen()),
    );
  }

  void _navigateToHome(String role) {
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryColor,
      body: Stack(
        children: [
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // App Logo (placeholder)
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(60),
                  ),
                  child: const Icon(
                    Icons.local_taxi,
                    size: 60,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(height: 32),
                
                // App Name
                const Text(
                  AppConstants.appName,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                
                const Text(
                  'Your Ride, Your Way',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 48),
                
                // Loading Indicator
                const SpinKitFadingCircle(
                  color: Colors.white,
                  size: 50.0,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}