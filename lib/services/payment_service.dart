import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'wallet_service.dart';

/// Production-ready Payment Service
/// Handles Razorpay integration for UPI payments
/// TEST MODE - Replace keys with live keys for production
class PaymentService {
  late Razorpay _razorpay;
  final WalletService _walletService = WalletService();
  
  // Callbacks
  Function(String)? onSuccess;
  Function(String)? onFailure;
  bool _isInitialized = false;

  /// Initialize Razorpay
  /// Call this before using payment methods
  void initialize() {
    try {
      _razorpay = Razorpay();
      _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
      _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
      _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
      _isInitialized = true;
      print('Razorpay initialized successfully');
    } catch (e) {
      print('Error initializing Razorpay: $e');
      _isInitialized = false;
    }
  }

  /// Dispose Razorpay instance
  /// Call this when done with payments
  void dispose() {
    try {
      _razorpay.clear();
      _isInitialized = false;
    } catch (e) {
      print('Error disposing Razorpay: $e');
    }
  }

  /// Open Razorpay checkout for adding money to wallet
  /// 
  /// Parameters:
  /// - uid: User ID
  /// - amount: Amount in rupees (will be converted to paise)
  /// - userName: User's name for payment
  /// - userEmail: User's email for payment
  /// - userPhone: User's phone for payment
  /// 
  /// Callbacks:
  /// - onSuccess: Called when payment succeeds with transaction ID
  /// - onFailure: Called when payment fails with error message
  Future<void> addMoneyToWallet({
    required String uid,
    required double amount,
    required String userName,
    required String userEmail,
    required String userPhone,
    required Function(String transactionId) onPaymentSuccess,
    required Function(String error) onPaymentFailure,
  }) async {
    if (!_isInitialized) {
      onPaymentFailure('Payment service not initialized');
      return;
    }

    // Store callbacks
    this.onSuccess = (txnId) async {
      try {
        // Credit wallet only after successful payment
        await _walletService.addMoney(uid, amount, 'UPI');
        onPaymentSuccess(txnId);
      } catch (e) {
        // Record failed transaction
        await _walletService.recordFailedTransaction(
          uid: uid,
          type: 'credit',
          amount: amount,
          method: 'UPI',
          reason: 'Payment succeeded but wallet credit failed: ${e.toString()}',
        );
        onPaymentFailure('Payment succeeded but wallet update failed');
      }
    };
    
    this.onFailure = (error) async {
      // Record failed transaction
      await _walletService.recordFailedTransaction(
        uid: uid,
        type: 'credit',
        amount: amount,
        method: 'UPI',
        reason: 'Payment failed: $error',
      );
      onPaymentFailure(error);
    };

    // Convert amount to paise (Razorpay uses paise)
    final amountInPaise = (amount * 100).toInt();

    // Razorpay options
    var options = {
      'key': 'rzp_test_1DP5mmOlF5G5ag', // TEST KEY - Replace with your key
      'amount': amountInPaise,
      'name': 'Movqk',
      'description': 'Add money to wallet',
      'prefill': {
        'contact': userPhone,
        'email': userEmail,
        'name': userName,
      },
      'theme': {
        'color': '#FF6B35', // Your app's primary color
      },
    };

    try {
      print('Opening Razorpay with amount: ₹$amount ($amountInPaise paise)');
      _razorpay.open(options);
    } catch (e) {
      print('Error opening Razorpay: $e');
      onPaymentFailure('Failed to open payment: ${e.toString()}');
    }
  }

  /// Handle payment success callback
  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    print('Payment Success: ${response.paymentId}');
    final transactionId = response.paymentId ?? 'unknown';
    onSuccess?.call(transactionId);
  }

  /// Handle payment error callback
  void _handlePaymentError(PaymentFailureResponse response) {
    print('Payment Error: ${response.code} - ${response.message}');
    final errorMessage = response.message ?? 'Payment failed';
    onFailure?.call(errorMessage);
  }

  /// Handle external wallet callback
  void _handleExternalWallet(ExternalWalletResponse response) {
    print('External Wallet: ${response.walletName}');
    final walletName = response.walletName ?? 'Unknown';
    onFailure?.call('External wallet payment not supported: $walletName');
  }
}
