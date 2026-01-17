import 'package:flutter/material.dart';
import '../services/wallet_service.dart';
import '../services/auth_service.dart';

class TestWalletScreen extends StatefulWidget {
  const TestWalletScreen({super.key});

  @override
  State<TestWalletScreen> createState() => _TestWalletScreenState();
}

class _TestWalletScreenState extends State<TestWalletScreen> {
  final WalletService _walletService = WalletService();
  final AuthService _authService = AuthService();
  
  String _output = 'Wallet Test Results:\n\n';
  bool _isLoading = false;

  void _addToOutput(String message) {
    setState(() {
      _output += '$message\n';
    });
  }

  Future<void> _testWalletSystem() async {
    setState(() {
      _isLoading = true;
      _output = 'Testing Wallet System...\n\n';
    });

    try {
      final userId = _authService.currentUser?.uid;
      if (userId == null) {
        _addToOutput('❌ Error: User not authenticated');
        return;
      }

      _addToOutput('✅ User authenticated: ${userId.substring(0, 8)}...');

      // Test 1: Initialize wallet
      _addToOutput('\n📝 Test 1: Initialize Wallet');
      await _walletService.initializeUserWallet(userId);
      _addToOutput('✅ Wallet initialized');

      // Test 2: Get initial balance
      _addToOutput('\n📝 Test 2: Get Wallet Balance');
      double balance = await _walletService.getUserWalletBalance(userId);
      _addToOutput('✅ Current balance: ₹${balance.toStringAsFixed(0)}');

      // Test 3: Add money to wallet
      _addToOutput('\n📝 Test 3: Add Money (₹100)');
      await _walletService.addMoneyToWallet(
        userId: userId,
        amount: 100.0,
        description: 'Test wallet recharge',
      );
      _addToOutput('✅ Money added successfully');

      // Test 4: Check new balance
      _addToOutput('\n📝 Test 4: Check New Balance');
      balance = await _walletService.getUserWalletBalance(userId);
      _addToOutput('✅ New balance: ₹${balance.toStringAsFixed(0)}');

      // Test 5: Check sufficient balance
      _addToOutput('\n📝 Test 5: Check Sufficient Balance (₹50)');
      bool hasSufficient = await _walletService.hasSufficientBalance(userId, 50.0);
      _addToOutput('✅ Has sufficient balance: $hasSufficient');

      // Test 6: Test ride payment (if sufficient balance)
      if (balance >= 50.0) {
        _addToOutput('\n📝 Test 6: Test Ride Payment (₹50)');
        bool paymentSuccess = await _walletService.deductRidePayment(
          userId: userId,
          rideId: 'test_ride_${DateTime.now().millisecondsSinceEpoch}',
          fare: 50.0,
        );
        _addToOutput('✅ Ride payment success: $paymentSuccess');

        // Check final balance
        balance = await _walletService.getUserWalletBalance(userId);
        _addToOutput('✅ Final balance: ₹${balance.toStringAsFixed(0)}');
      } else {
        _addToOutput('\n⚠️ Test 6: Skipped (insufficient balance)');
      }

      _addToOutput('\n🎉 All wallet tests completed successfully!');

    } catch (e) {
      _addToOutput('\n❌ Error during testing: ${e.toString()}');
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
        title: const Text('Wallet System Test'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton(
              onPressed: _isLoading ? null : _testWalletSystem,
              child: _isLoading 
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 8),
                        Text('Testing...'),
                      ],
                    )
                  : const Text('Run Wallet Tests'),
            ),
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