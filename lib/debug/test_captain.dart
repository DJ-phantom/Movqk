import 'package:flutter/material.dart';
import '../services/captain_service.dart';
import '../services/auth_service.dart';
import '../models/captain_model.dart';

class TestCaptainScreen extends StatefulWidget {
  const TestCaptainScreen({super.key});

  @override
  State<TestCaptainScreen> createState() => _TestCaptainScreenState();
}

class _TestCaptainScreenState extends State<TestCaptainScreen> {
  final CaptainService _captainService = CaptainService();
  final AuthService _authService = AuthService();
  String _status = 'Ready to test captain functionality';
  CaptainModel? _captainData;

  Future<void> _testCreateCaptain() async {
    setState(() {
      _status = 'Creating captain document...';
    });

    try {
      final userId = _authService.currentUser?.uid;
      if (userId == null) {
        setState(() {
          _status = 'ERROR: No user logged in';
        });
        return;
      }

      await _captainService.createOrUpdateCaptain(
        userId: userId,
        isOnline: false,
        lat: 28.6139,
        lng: 77.2090,
      );

      setState(() {
        _status = 'SUCCESS: Captain document created';
      });
      _testReadCaptain();
    } catch (e) {
      setState(() {
        _status = 'ERROR: ${e.toString()}';
      });
    }
  }

  Future<void> _testReadCaptain() async {
    setState(() {
      _status = 'Reading captain data...';
    });

    try {
      final userId = _authService.currentUser?.uid;
      if (userId == null) {
        setState(() {
          _status = 'ERROR: No user logged in';
        });
        return;
      }

      CaptainModel? captain = await _captainService.getCaptainByUserId(userId);
      setState(() {
        _captainData = captain;
        if (captain != null) {
          _status = 'SUCCESS: Captain data loaded\n'
              'User ID: ${captain.userId}\n'
              'Online: ${captain.isOnline}\n'
              'Location: ${captain.lat}, ${captain.lng}\n'
              'Updated: ${captain.updatedAt}';
        } else {
          _status = 'No captain data found';
        }
      });
    } catch (e) {
      setState(() {
        _status = 'ERROR: ${e.toString()}';
      });
    }
  }

  Future<void> _testGoOnline() async {
    setState(() {
      _status = 'Setting captain online...';
    });

    try {
      final userId = _authService.currentUser?.uid;
      if (userId == null) {
        setState(() {
          _status = 'ERROR: No user logged in';
        });
        return;
      }

      await _captainService.createOrUpdateCaptain(
        userId: userId,
        isOnline: true,
        lat: 28.6139,
        lng: 77.2090,
      );

      setState(() {
        _status = 'SUCCESS: Captain is now online';
      });
      _testReadCaptain();
    } catch (e) {
      setState(() {
        _status = 'ERROR: ${e.toString()}';
      });
    }
  }

  Future<void> _testGoOffline() async {
    setState(() {
      _status = 'Setting captain offline...';
    });

    try {
      final userId = _authService.currentUser?.uid;
      if (userId == null) {
        setState(() {
          _status = 'ERROR: No user logged in';
        });
        return;
      }

      await _captainService.setCaptainOffline(userId);

      setState(() {
        _status = 'SUCCESS: Captain is now offline';
      });
      _testReadCaptain();
    } catch (e) {
      setState(() {
        _status = 'ERROR: ${e.toString()}';
      });
    }
  }

  Future<void> _testLocationTracking() async {
    setState(() {
      _status = 'Testing location tracking...';
    });

    try {
      final userId = _authService.currentUser?.uid;
      if (userId == null) {
        setState(() {
          _status = 'ERROR: No user logged in';
        });
        return;
      }

      // Start location tracking
      await _captainService.startLocationTracking(userId);

      setState(() {
        _status = 'SUCCESS: Location tracking started\n'
            'Check Firestore for location updates every few seconds\n'
            'Tracking status: ${_captainService.isTrackingLocation}';
      });
    } catch (e) {
      setState(() {
        _status = 'ERROR: ${e.toString()}';
      });
    }
  }

  Future<void> _testStopTracking() async {
    setState(() {
      _status = 'Stopping location tracking...';
    });

    try {
      await _captainService.stopLocationTracking();

      setState(() {
        _status = 'SUCCESS: Location tracking stopped\n'
            'Tracking status: ${_captainService.isTrackingLocation}';
      });
    } catch (e) {
      setState(() {
        _status = 'ERROR: ${e.toString()}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Test Captain Functionality'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _status,
                style: const TextStyle(fontFamily: 'monospace'),
              ),
            ),
            const SizedBox(height: 20),

            // Test Buttons
            ElevatedButton(
              onPressed: _testCreateCaptain,
              child: const Text('Create Captain Document'),
            ),
            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: _testReadCaptain,
              child: const Text('Read Captain Data'),
            ),
            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: _testGoOnline,
              child: const Text('Go Online'),
            ),
            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: _testGoOffline,
              child: const Text('Go Offline'),
            ),
            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: _testLocationTracking,
              child: const Text('Start Location Tracking'),
            ),
            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: _testStopTracking,
              child: const Text('Stop Location Tracking'),
            ),
            const SizedBox(height: 20),

            // Current User Info
            if (_authService.currentUser != null) ...[
              const Text(
                'Current User:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('UID: ${_authService.currentUser!.uid}'),
              Text('Email: ${_authService.currentUser!.email}'),
            ] else ...[
              const Text(
                'No user logged in',
                style: TextStyle(color: Colors.red),
              ),
            ],
          ],
        ),
      ),
    );
  }
}