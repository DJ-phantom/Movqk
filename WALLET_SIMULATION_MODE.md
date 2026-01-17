# Wallet Simulation Mode (For Testing Only)

## 🎯 Purpose
If Razorpay is not opening, you can temporarily use simulation mode to test the wallet functionality while debugging the payment integration.

## ⚠️ WARNING
**This bypasses real payments. Use ONLY for testing. Remove before production!**

## 🔧 How to Enable Simulation Mode

### Option 1: Quick Test (Recommended)

Replace the `_initiatePayment` method in `lib/wallet/wallet_screen.dart`:

```dart
Future<void> _initiatePayment(double amount) async {
  final userId = _authService.currentUser?.uid;
  if (userId == null) {
    _showErrorSnackbar('Please login to add money');
    return;
  }

  setState(() {
    _isLoading = true;
  });

  try {
    // SIMULATION MODE: Bypass Razorpay for testing
    print('SIMULATION MODE: Adding ₹$amount to wallet');
    
    // Simulate payment delay
    await Future.delayed(const Duration(seconds: 2));
    
    // Add money directly to wallet
    await _walletService.addMoney(userId, amount, 'UPI');
    
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
      _showSuccessSnackbar('₹${amount.toInt()} added successfully! (SIMULATION)');
    }
  } catch (e) {
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackbar('Failed: ${e.toString()}');
    }
  }
}
```

### Option 2: Toggle Mode (Advanced)

Add a simulation flag at the top of `_WalletScreenState`:

```dart
class _WalletScreenState extends State<WalletScreen> {
  final WalletService _walletService = WalletService();
  final PaymentService _paymentService = PaymentService();
  final AuthService _authService = AuthService();
  
  // SIMULATION MODE FLAG
  final bool _simulationMode = true; // Set to false for real payments
  
  // ... rest of the code
```

Then modify `_initiatePayment`:

```dart
Future<void> _initiatePayment(double amount) async {
  final userId = _authService.currentUser?.uid;
  if (userId == null) {
    _showErrorSnackbar('Please login to add money');
    return;
  }

  setState(() {
    _isLoading = true;
  });

  if (_simulationMode) {
    // SIMULATION MODE
    try {
      print('SIMULATION MODE: Adding ₹$amount to wallet');
      await Future.delayed(const Duration(seconds: 2));
      await _walletService.addMoney(userId, amount, 'UPI');
      
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _showSuccessSnackbar('₹${amount.toInt()} added! (SIMULATION)');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _showErrorSnackbar('Failed: ${e.toString()}');
      }
    }
  } else {
    // REAL RAZORPAY MODE
    final userName = _authService.currentUser?.displayName ?? 'User';
    final userEmail = _authService.currentUser?.email ?? 'user@example.com';
    final userPhone = _authService.currentUser?.phoneNumber ?? '9999999999';

    try {
      await _paymentService.addMoneyToWallet(
        uid: userId,
        amount: amount,
        userName: userName,
        userEmail: userEmail,
        userPhone: userPhone,
        onPaymentSuccess: (transactionId) {
          if (mounted) {
            setState(() {
              _isLoading = false;
            });
            _showSuccessSnackbar('₹${amount.toInt()} added successfully!');
          }
        },
        onPaymentFailure: (error) {
          if (mounted) {
            setState(() {
              _isLoading = false;
            });
            _showErrorSnackbar('Payment failed: $error');
          }
        },
      );
      
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted && _isLoading) {
          setState(() {
            _isLoading = false;
          });
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _showErrorSnackbar('Failed to initiate payment: ${e.toString()}');
      }
    }
  }
}
```

## ✅ What You Can Test in Simulation Mode

1. **Add Money**
   - Select amount
   - Click "Proceed to Pay"
   - Wait 2 seconds
   - Balance updates
   - Transaction recorded

2. **View Balance**
   - Real-time balance display
   - Balance persists in Firestore

3. **Transaction History**
   - Transactions appear in history
   - Proper timestamps
   - Correct amounts

4. **Ride Payments**
   - Book a ride
   - Pay from wallet
   - Balance deducted
   - Transaction recorded

5. **Insufficient Balance**
   - Try to pay more than balance
   - Error message shows
   - Balance unchanged

## 🔄 How to Switch Back to Real Payments

### Option 1 Users:
Simply revert the `_initiatePayment` method to the original code.

### Option 2 Users:
Change the flag:
```dart
final bool _simulationMode = false; // Real payments
```

## 📊 Testing Checklist

- [ ] Add ₹100 to wallet
- [ ] Check balance updates
- [ ] View transaction in history
- [ ] Add ₹500 to wallet
- [ ] Check multiple transactions
- [ ] Book a ride
- [ ] Pay from wallet
- [ ] Check balance after ride
- [ ] Try payment with insufficient balance
- [ ] Verify all transactions recorded

## 🎯 When to Use Simulation Mode

**Use When:**
- Razorpay is not opening
- Testing wallet functionality
- Debugging balance updates
- Testing transaction history
- Developing offline

**Don't Use When:**
- Testing payment gateway
- Testing payment failures
- Testing real money flow
- In production
- Showing to clients

## ⚠️ Important Notes

1. **Simulation mode bypasses all payment security**
2. **Anyone can add money without paying**
3. **No payment verification**
4. **Only for development/testing**
5. **Must be removed before production**

## 🔧 Debugging Razorpay While Using Simulation

You can use simulation mode for wallet testing while fixing Razorpay:

1. Enable simulation mode
2. Test all wallet features
3. Fix Razorpay integration separately
4. Test Razorpay with small amounts
5. Switch back to real payments
6. Final testing with real payments

## 📝 Remember

**Before going to production:**
- [ ] Remove simulation code
- [ ] Test real Razorpay payments
- [ ] Verify payment callbacks work
- [ ] Test payment failures
- [ ] Test with real money (small amounts)
- [ ] Remove all simulation flags
- [ ] Remove all console.log statements
- [ ] Deploy to production

## ✨ Quick Start

1. Copy Option 1 code above
2. Replace `_initiatePayment` in wallet_screen.dart
3. Save and hot reload
4. Test adding money
5. Verify balance updates
6. Check transaction history

That's it! You can now test the wallet system while debugging Razorpay.
