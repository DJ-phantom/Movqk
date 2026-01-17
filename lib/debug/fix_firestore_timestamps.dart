import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';

class FixFirestoreTimestampsScreen extends StatefulWidget {
  const FixFirestoreTimestampsScreen({super.key});

  @override
  State<FixFirestoreTimestampsScreen> createState() => _FixFirestoreTimestampsScreenState();
}

class _FixFirestoreTimestampsScreenState extends State<FixFirestoreTimestampsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();
  
  String _output = 'Firestore Timestamp Fix Tool\n\n';
  bool _isLoading = false;

  void _addToOutput(String message) {
    setState(() {
      _output += '$message\n';
    });
  }

  Future<void> _fixCurrentUserTimestamp() async {
    setState(() {
      _isLoading = true;
      _output = 'Fixing current user timestamp...\n\n';
    });

    try {
      final userId = _authService.currentUser?.uid;
      if (userId == null) {
        _addToOutput('❌ Error: User not authenticated');
        return;
      }

      _addToOutput('✅ User authenticated: ${userId.substring(0, 8)}...');

      // Get current user document
      _addToOutput('\n📝 Step 1: Reading current user document');
      DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(userId)
          .get();

      if (!userDoc.exists) {
        _addToOutput('❌ User document does not exist');
        return;
      }

      Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
      _addToOutput('✅ User document found');

      // Check if createdAt is a String
      var createdAtValue = userData['createdAt'];
      _addToOutput('\n📝 Step 2: Checking createdAt field type');
      _addToOutput('Current createdAt type: ${createdAtValue.runtimeType}');
      _addToOutput('Current createdAt value: $createdAtValue');

      if (createdAtValue is String) {
        _addToOutput('\n🔧 Step 3: Converting String timestamp to Firestore Timestamp');
        
        // Parse the string date and convert to Firestore timestamp
        DateTime parsedDate;
        try {
          parsedDate = DateTime.parse(createdAtValue);
        } catch (e) {
          _addToOutput('❌ Failed to parse date string: $e');
          return;
        }

        // Update with proper timestamp
        await _firestore.collection('users').doc(userId).update({
          'createdAt': Timestamp.fromDate(parsedDate),
        });

        _addToOutput('✅ Successfully converted String to Timestamp');
        _addToOutput('New timestamp: ${Timestamp.fromDate(parsedDate)}');
      } else if (createdAtValue is Timestamp) {
        _addToOutput('✅ createdAt is already a proper Timestamp - no fix needed');
      } else {
        _addToOutput('⚠️ createdAt is neither String nor Timestamp, setting to current time');
        await _firestore.collection('users').doc(userId).update({
          'createdAt': FieldValue.serverTimestamp(),
        });
        _addToOutput('✅ Set createdAt to server timestamp');
      }

      // Verify the fix
      _addToOutput('\n📝 Step 4: Verifying the fix');
      DocumentSnapshot updatedDoc = await _firestore
          .collection('users')
          .doc(userId)
          .get();
      
      if (updatedDoc.exists) {
        Map<String, dynamic> updatedData = updatedDoc.data() as Map<String, dynamic>;
        var newCreatedAt = updatedData['createdAt'];
        _addToOutput('✅ Verification complete');
        _addToOutput('New createdAt type: ${newCreatedAt.runtimeType}');
        _addToOutput('New createdAt value: $newCreatedAt');
        
        if (newCreatedAt is Timestamp) {
          DateTime dateTime = newCreatedAt.toDate();
          _addToOutput('Converted to DateTime: $dateTime');
        }
      }

      _addToOutput('\n🎉 Timestamp fix completed successfully!');
      _addToOutput('\nYou can now try logging in again.');

    } catch (e) {
      _addToOutput('\n❌ Error during fix: ${e.toString()}');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _testUserModelParsing() async {
    setState(() {
      _isLoading = true;
      _output = 'Testing UserModel parsing...\n\n';
    });

    try {
      final userId = _authService.currentUser?.uid;
      if (userId == null) {
        _addToOutput('❌ Error: User not authenticated');
        return;
      }

      _addToOutput('✅ User authenticated: ${userId.substring(0, 8)}...');

      // Try to get user data using the service
      _addToOutput('\n📝 Testing AuthService.getUserData()');
      try {
        final userData = await _authService.getUserData();
        if (userData != null) {
          _addToOutput('✅ UserModel parsed successfully!');
          _addToOutput('User ID: ${userData.id}');
          _addToOutput('Name: ${userData.name}');
          _addToOutput('Email: ${userData.email}');
          _addToOutput('Role: ${userData.role}');
          _addToOutput('Created At: ${userData.createdAt}');
          _addToOutput('Is Online: ${userData.isOnline}');
        } else {
          _addToOutput('❌ getUserData returned null');
        }
      } catch (e) {
        _addToOutput('❌ Error parsing UserModel: ${e.toString()}');
        _addToOutput('This indicates the timestamp fix is still needed');
      }

    } catch (e) {
      _addToOutput('\n❌ Error during test: ${e.toString()}');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fix Firestore Timestamps'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'This tool fixes timestamp conversion errors in Firestore.',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 16),
            
            ElevatedButton(
              onPressed: _isLoading ? null : _fixCurrentUserTimestamp,
              child: const Text('Fix Current User Timestamp'),
            ),
            const SizedBox(height: 8),
            
            ElevatedButton(
              onPressed: _isLoading ? null : _testUserModelParsing,
              child: const Text('Test UserModel Parsing'),
            ),
            const SizedBox(height: 16),
            
            if (_isLoading)
              const LinearProgressIndicator(),
            const SizedBox(height: 16),
            
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    _output,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}