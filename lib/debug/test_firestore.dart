import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';

class TestFirestoreScreen extends StatefulWidget {
  const TestFirestoreScreen({super.key});

  @override
  State<TestFirestoreScreen> createState() => _TestFirestoreScreenState();
}

class _TestFirestoreScreenState extends State<TestFirestoreScreen> {
  final AuthService _authService = AuthService();
  String _status = 'Ready to test';
  UserModel? _userData;

  Future<void> _testFirestoreRead() async {
    setState(() {
      _status = 'Reading user data from Firestore...';
    });

    try {
      UserModel? userData = await _authService.getUserData();
      setState(() {
        _userData = userData;
        if (userData != null) {
          _status = 'SUCCESS: User data loaded\n'
              'Name: ${userData.name}\n'
              'Email: ${userData.email}\n'
              'Role: ${userData.role.isEmpty ? "Not set" : userData.role}\n'
              'UID: ${userData.id}';
        } else {
          _status = 'No user data found (user not logged in)';
        }
      });
    } catch (e) {
      setState(() {
        _status = 'ERROR: ${e.toString()}';
      });
    }
  }

  Future<void> _testRoleUpdate(String role) async {
    setState(() {
      _status = 'Updating role to $role...';
    });

    try {
      await _authService.updateUserRole(role);
      setState(() {
        _status = 'SUCCESS: Role updated to $role';
      });
      // Refresh user data
      _testFirestoreRead();
    } catch (e) {
      setState(() {
        _status = 'ERROR updating role: ${e.toString()}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Test Firestore'),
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
              onPressed: _testFirestoreRead,
              child: const Text('Read User Data'),
            ),
            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: () => _testRoleUpdate('rider'),
              child: const Text('Set Role to Rider'),
            ),
            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: () => _testRoleUpdate('captain'),
              child: const Text('Set Role to Captain'),
            ),
            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: () => _testRoleUpdate(''),
              child: const Text('Clear Role'),
            ),
            const SizedBox(height: 20),

            // Current User Info
            if (_authService.currentUser != null) ...[
              const Text(
                'Current Firebase Auth User:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('UID: ${_authService.currentUser!.uid}'),
              Text('Email: ${_authService.currentUser!.email}'),
              Text('Email Verified: ${_authService.currentUser!.emailVerified}'),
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