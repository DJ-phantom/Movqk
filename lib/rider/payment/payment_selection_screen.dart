import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../services/wallet_service.dart';
import '../../services/auth_service.dart';
import 'ride_completed_screen.dart';

class PaymentSelectionScreen extends StatefulWidget {
  final String rideId;
  final String pickup;
  final String drop;
  final double fare;
  final String vehicleType;

  const PaymentSelectionScreen({
    super.key,
    required this.rideId,
    required this.pickup,
    required this.drop,
    required this.fare,
    required this.vehicleType,
  });

  @override
  State<PaymentSelectionScreen> createState() => _PaymentSelectionScreenState();
}

class _PaymentSelectionScreenState extends State<PaymentSelectionScreen> {
  final WalletService _walletService = WalletService();
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  String _selectedPaymentMethod = 'cash';
  double _walletBalance = 0.0;
  bool _isLoadingBalance = true;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _loadWalletBalance();
  }

  Future<void> _loadWalletBalance() async {
    final userId = _authService.currentUser?.uid;
    if (userId == null) return;

    try {
      final balance = await _walletService.getBalance(userId);
      setState(() {
        _walletBalance = balance;
        _isLoadingBalance = false;
      });
    } catch (e) {
      setState(() {
        _walletBalance = 0.0;
        _isLoadingBalance = false;
      });
    }
  }

  Future<void> _processPayment() async {
    final userId = _authService.currentUser?.uid;
    if (userId == null) {
      _showError('Please login to continue');
      return;
    }

    if (_selectedPaymentMethod == 'wallet' && _walletBalance < widget.fare) {
      _showError('Insufficient wallet balance. Please add money or choose cash payment.');
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      if (_selectedPaymentMethod == 'wallet') {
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
        await _firestore.collection('rides').doc(widget.rideId).update({
          'paymentStatus': 'paid',
          'paymentMethod': 'wallet',
          'status': AppConstants.rideStatusPaid,
        });
      } else {
        // Cash payment - just update ride status
        await _firestore.collection('rides').doc(widget.rideId).update({
          'paymentStatus': 'paid',
          'paymentMethod': 'cash',
          'status': AppConstants.rideStatusPaid,
        });
      }

      if (!mounted) return;

      // Navigate to completion screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => RideCompletedScreen(
            fare: widget.fare,
            paymentMethod: _selectedPaymentMethod,
            pickup: widget.pickup,
            drop: widget.drop,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
        _showError('Payment failed: ${e.toString()}');
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Payment Method'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Ride summary card
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ride Summary',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.radio_button_checked, color: Colors.green, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.pickup,
                            style: const TextStyle(fontSize: 14),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.location_on, color: Colors.red, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.drop,
                            style: const TextStyle(fontSize: 14),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Vehicle: ${widget.vehicleType.toUpperCase()}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '₹${widget.fare.toInt()}',
                          style: const TextStyle(
                            fontSize: 24,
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
            const SizedBox(height: 24),

            // Payment methods
            const Text(
              'Choose Payment Method',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Wallet option
            _PaymentMethodTile(
              title: 'Wallet',
              subtitle: _isLoadingBalance 
                  ? 'Loading balance...'
                  : 'Balance: ₹${_walletBalance.toStringAsFixed(0)}',
              icon: Icons.account_balance_wallet,
              value: 'wallet',
              groupValue: _selectedPaymentMethod,
              onChanged: _walletBalance >= widget.fare 
                  ? (value) {
                      setState(() {
                        _selectedPaymentMethod = value!;
                      });
                    }
                  : null,
              isDisabled: _walletBalance < widget.fare,
              disabledReason: _walletBalance < widget.fare 
                  ? 'Insufficient balance'
                  : null,
            ),
            const SizedBox(height: 12),

            // Cash option
            _PaymentMethodTile(
              title: 'Cash',
              subtitle: 'Pay with cash to the captain',
              icon: Icons.money,
              value: 'cash',
              groupValue: _selectedPaymentMethod,
              onChanged: (value) {
                setState(() {
                  _selectedPaymentMethod = value!;
                });
              },
            ),

            const Spacer(),

            // Continue button
            ElevatedButton(
              onPressed: _isProcessing ? null : _processPayment,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isProcessing
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Processing Payment...',
                          style: TextStyle(fontSize: 18),
                        ),
                      ],
                    )
                  : Text(
                      'Pay ₹${widget.fare.toInt()} with ${_selectedPaymentMethod == 'wallet' ? 'Wallet' : 'Cash'}',
                      style: const TextStyle(fontSize: 18),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentMethodTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String value;
  final String groupValue;
  final ValueChanged<String?>? onChanged;
  final bool isDisabled;
  final String? disabledReason;

  const _PaymentMethodTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.isDisabled = false,
    this.disabledReason,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = value == groupValue;
    final isEnabled = onChanged != null && !isDisabled;

    return Card(
      elevation: isSelected ? 3 : 1,
      color: isSelected 
          ? AppTheme.primaryColor.withOpacity(0.1) 
          : isDisabled 
              ? Colors.grey.withOpacity(0.1)
              : null,
      child: RadioListTile<String>(
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: isSelected 
                ? AppTheme.primaryColor 
                : isDisabled 
                    ? Colors.grey
                    : null,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              subtitle,
              style: TextStyle(
                color: isDisabled ? Colors.grey : null,
              ),
            ),
            if (isDisabled && disabledReason != null)
              Text(
                disabledReason!,
                style: const TextStyle(
                  color: Colors.red,
                  fontSize: 12,
                ),
              ),
          ],
        ),
        secondary: Icon(
          icon,
          color: isSelected 
              ? AppTheme.primaryColor 
              : isDisabled 
                  ? Colors.grey
                  : Colors.grey[600],
        ),
        value: value,
        groupValue: groupValue,
        onChanged: isEnabled ? onChanged : null,
        activeColor: AppTheme.primaryColor,
      ),
    );
  }
}