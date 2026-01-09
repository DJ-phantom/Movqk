import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TestSignupScreen extends StatefulWidget {
  const TestSignupScreen({super.key});

  @override
  State<TestSignupScreen> createState() => _TestSignupScreenState();
}

class _TestSignupScreenState extends State<TestSignupScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String _status = 'Ready to test';

  Future<void> _testSignup() async {
    setState(() {
      _isLoading = true;
      _status = 'Starting signup...';
    });

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      setState(() {
        _status = 'Creating Firebase Auth user...';
      });

      // Test Firebase Auth
      UserCredential result = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      setState(() {
        _status = 'Auth user created! UID: ${result.user?.uid}';
      });

      // Test Firestore
      setState(() {
        _status = 'Creating Firestore document...';
      });

      await FirebaseFirestore.instance.collection('users').doc(result.user!.uid).set({
        'name': 'Test User',
        'email': email,
        'role': '',
        'isOnline': false,
        'createdAt': DateTime.now().toIso8601String(),
      });

      setState(() {
        _status = 'Success! User created and document saved.';
      });

      // Send verification email
      await result.user?.sendEmailVerification();

      setState(() {
        _status = 'Complete! Verification email sent.';
      });

    } catch (e) {
      setState(() {
        _status = 'Error: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Test Signup')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            TextField(
              controller: _passwordController,
              decoration: const InputDecoration(labelText: 'Password'),
              obscureText: true,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isLoading ? null : _testSignup,
              child: _isLoading 
                ? const CircularProgressIndicator()
                : const Text('Test Signup'),
            ),
            const SizedBox(height: 20),
            Text(
              'Status: $_status',
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}