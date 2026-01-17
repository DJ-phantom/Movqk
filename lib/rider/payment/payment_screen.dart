import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../models/ride_model.dart';
import '../../services/firestore_service.dart';
import '../../services/wallet_service.dart';
import '../../services/auth_service.dart';
import '../../rider/home/rider_home_screen.dart';
import 'ride_completed_screen.dart';

class PaymentScreen extends StatefulWidget {
  final String pickup;
  final String drop;
  final double fare;
  final String vehicleType;
  final String paymentMethod;

  const PaymentScreen({
    super.key,
    required this.pickup,
    required this.drop,
    required this.fare,
    required this.vehicleType,
    required this.paymentMethod,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final WalletService _walletService = WalletService();
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isProcessing = false;

  Future<void> _processPayment() async {
    setState(() {
      _isProcessing = true;
    });

    try {
      final userId = _authService.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Create ride document first
      final rideData = {
        'riderId': userId,
        'pickup': widget.pickup,
        'drop': widget.drop,
        'price': widget.fare,
        'vehicleType': widget.vehicleType,
        'status': 'completed',
        'paymentMethod': widget.paymentMethod,
        'paymentStatus': 'pending',
        'walletDeducted': false,
        'createdAt': FieldValue.serverTimestamp(),
      };

      final rideId = await _firestoreService.createRideFromMap(rideData);

      // Process payment based on method
      if (widget.paymentMethod == 'wallet') {
        // Check sufficient balance first
        final hasSufficientBalance = await _walletService.hasSufficientBalance(
          userId,
          widget.fare,
        );

        if (!hasSufficientBalance) {
          throw Exception('Insufficient wallet balance. Please add money to your wallet.');
        }

        // Deduct from wallet
        final success = await _walletService.deductMoney(
          userId,
          widget.fare,
          'Payment for ride from ${widget.pickup} to ${widget.drop}',
        );

        if (!success) {
          throw Exception('Wallet payment failed. Please try again.');
        }

        // Update ride payment status
        await _firestore.collection('rides').doc(rideId).update({
          'paymentStatus': 'paid',
          'paymentMethod': 'wallet',
        });
      } else {
        // Cash payment - just update ride status
        await _firestore.collection('rides').doc(rideId).update({
          'paymentStatus': 'paid',
          'paymentMethod': 'cash',
        });
      }

      if (!mounted) return;

      // Navigate to ride completed screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => RideCompletedScreen(
            fare: widget.fare,
            paymentMethod: widget.paymentMethod,
            pickup: widget.pickup,
            drop: widget.drop,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment failed: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Amount card
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    const Text(
                      'Amount to Pay',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '₹${widget.fare.toInt()}',
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'for ${widget.vehicleType.toUpperCase()} ride',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Payment method info
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Icon(
                      widget.paymentMethod == 'wallet' 
                          ? Icons.account_balance_wallet
                          : Icons.money,
                      color: AppTheme.primaryColor,
                      size: 32,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Payment Method',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.paymentMethod == 'wallet' ? 'Wallet' : 'Cash',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            widget.paymentMethod == 'wallet' 
                                ? 'Amount will be deducted from your wallet'
                                : 'Pay cash to the captain',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const Spacer(),

            // Processing info
            if (_isProcessing) ...[
              const Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text(
                      'Processing payment...',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
            ],

            // Pay button
            ElevatedButton(
              onPressed: _isProcessing ? null : _processPayment,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isProcessing
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      widget.paymentMethod == 'wallet' 
                          ? 'Pay ₹${widget.fare.toInt()} from Wallet'
                          : 'Confirm Cash Payment ₹${widget.fare.toInt()}',
                      style: const TextStyle(fontSize: 18),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}