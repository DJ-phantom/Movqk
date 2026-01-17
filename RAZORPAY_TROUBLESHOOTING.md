# Razorpay Integration - Troubleshooting Guide

## Issue: Stuck at "Processing..." when clicking "Proceed to Pay"

### ✅ Fixes Applied:

1. **Added Error Handling in PaymentService**
   - Added initialization check
   - Added console logs for debugging
   - Better error messages

2. **Added Timeout in WalletScreen**
   - Loading state resets after 2 seconds if Razorpay doesn't open
   - Prevents infinite loading

3. **Added Razorpay Activity to AndroidManifest.xml**
   - Required for Razorpay to work on Android
   - CheckoutActivity configuration added

4. **Created ProGuard Rules**
   - Prevents Razorpay classes from being obfuscated
   - Required for release builds

### 🔍 How to Debug:

1. **Check Console Logs**
   ```
   Look for these messages:
   - "Razorpay initialized successfully"
   - "Opening Razorpay with amount: ₹100 (10000 paise)"
   - "Payment Success: pay_xxxxx" (on success)
   - "Payment Error: xxx - message" (on failure)
   ```

2. **Run the App**
   ```bash
   flutter run
   ```

3. **Test Payment Flow**
   - Open Wallet tab
   - Tap "Add Money"
   - Select amount (e.g., ₹100)
   - Tap "Proceed to Pay"
   - Check console for logs

### 🐛 Common Issues & Solutions:

#### Issue 1: Razorpay Checkout Not Opening
**Symptoms**: Stuck at "Processing...", no Razorpay UI appears

**Solutions**:
1. **Check Internet Connection**
   - Razorpay needs internet to load
   - Test on real device with mobile data

2. **Verify Razorpay Key**
   - Current test key: `rzp_test_1DP5mmOlF5G5ag`
   - This is a public test key, should work

3. **Check Android Permissions**
   - Internet permission is already added
   - No additional permissions needed

4. **Rebuild the App**
   ```bash
   flutter clean
   flutter pub get
   flutter run
   ```

#### Issue 2: "Payment service not initialized"
**Solution**: The service is initialized in `initState()`, this should not happen. If it does:
```dart
// Check if _paymentService.initialize() is being called
// It's called in WalletScreen's initState()
```

#### Issue 3: App Crashes on Payment
**Solution**: 
1. Check console for error messages
2. Verify AndroidManifest.xml has Razorpay activity
3. Ensure proguard-rules.pro is created

#### Issue 4: Payment Success but Balance Not Updated
**Solution**:
1. Check Firestore rules are deployed
2. Verify user is authenticated
3. Check console for wallet service errors

### 📱 Testing Steps:

1. **Clean Build**
   ```bash
   flutter clean
   flutter pub get
   ```

2. **Run on Real Device** (Recommended)
   ```bash
   flutter run
   ```
   Razorpay works better on real devices than emulators

3. **Test Payment**
   - Use test UPI: `success@razorpay`
   - Or test card: `4111 1111 1111 1111`

4. **Check Logs**
   - Watch console for Razorpay logs
   - Look for success/error messages

### 🔧 Alternative: Simulate Payment (For Testing Only)

If Razorpay still doesn't work, you can temporarily simulate payments for testing:

**File**: `lib/wallet/wallet_screen.dart`

Replace `_initiatePayment` with:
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
    // TEMPORARY: Simulate payment success for testing
    await Future.delayed(const Duration(seconds: 2));
    
    // Add money directly
    await _walletService.addMoney(userId, amount, 'UPI');
    
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
      _showSuccessSnackbar('₹${amount.toInt()} added successfully!');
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

**⚠️ WARNING**: This bypasses Razorpay completely. Use ONLY for testing wallet functionality. Remove before production!

### 🎯 Expected Behavior:

1. **Click "Proceed to Pay"**
   - Loading state shows
   - Console logs: "Opening Razorpay with amount..."
   - Razorpay checkout opens (web view)

2. **Complete Payment**
   - Enter test credentials
   - Click Pay
   - Console logs: "Payment Success: pay_xxxxx"
   - Balance updates
   - Success message shows

3. **Cancel Payment**
   - Click back/cancel
   - Console logs: "Payment Error: ..."
   - Loading stops
   - Error message shows

### 📊 Verification Checklist:

- [ ] Internet connection active
- [ ] App rebuilt after changes
- [ ] AndroidManifest.xml updated
- [ ] ProGuard rules created
- [ ] Console logs visible
- [ ] Testing on real device (preferred)
- [ ] User is logged in
- [ ] Firestore rules deployed

### 🆘 Still Not Working?

1. **Check Razorpay Status**
   - Visit: https://status.razorpay.com
   - Ensure services are operational

2. **Try Different Amount**
   - Some amounts might have restrictions
   - Try ₹100, ₹200, ₹500

3. **Check Razorpay Dashboard**
   - Login to Razorpay dashboard
   - Check if test mode is active
   - Verify API key is correct

4. **Use Simulation Method**
   - Temporarily use the simulation code above
   - Test wallet functionality
   - Fix Razorpay integration separately

### 📞 Support:

- **Razorpay Docs**: https://razorpay.com/docs/payment-gateway/flutter-integration/
- **Razorpay Support**: support@razorpay.com
- **Flutter Razorpay Plugin**: https://pub.dev/packages/razorpay_flutter

### ✅ Quick Fix Summary:

1. Rebuild app: `flutter clean && flutter pub get && flutter run`
2. Test on real device
3. Check console logs
4. Verify internet connection
5. If still stuck, use simulation method temporarily

The fixes I've applied should resolve the "stuck at processing" issue. The timeout will ensure the UI doesn't stay in loading state forever.
