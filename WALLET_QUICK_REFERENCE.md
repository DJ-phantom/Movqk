# Wallet System - Quick Reference Card

## 🚀 Quick Start Commands

```bash
# Install dependencies
flutter pub get

# Deploy Firestore rules
firebase deploy --only firestore:rules

# Run the app
flutter run
```

## 📁 Key Files

| File | Purpose |
|------|---------|
| `lib/services/wallet_service.dart` | Core wallet logic |
| `lib/services/payment_service.dart` | Razorpay integration |
| `lib/wallet/wallet_screen.dart` | Wallet UI |
| `lib/models/wallet_transaction_model.dart` | Transaction model |
| `firestore.rules` | Security rules |

## 🔑 Razorpay Test Credentials

| Type | Value |
|------|-------|
| Test UPI | success@razorpay |
| Test Card | 4111 1111 1111 1111 |
| CVV | Any 3 digits |
| Expiry | Any future date |

## 📊 Firestore Structure

```
wallets/{userId}/
  ├── balance: 0.0
  └── transactions/{txnId}/
       ├── type: "credit" | "debit"
       ├── amount: 100.0
       ├── method: "UPI" | "RIDE"
       ├── status: "success" | "failed"
       ├── reason: "Money added to wallet"
       └── timestamp: serverTimestamp
```

## 🔐 Security Rules

```javascript
match /wallets/{userId} {
  allow read, write: if request.auth.uid == userId;
  match /transactions/{txnId} {
    allow read, write: if request.auth.uid == userId;
  }
}
```

## 💡 Key Methods

### WalletService

```dart
// Get balance
double balance = await walletService.getBalance(uid);

// Stream balance
Stream<double> balanceStream = walletService.streamBalance(uid);

// Add money (after payment success)
await walletService.addMoney(uid, amount, 'UPI');

// Deduct money
bool success = await walletService.deductMoney(uid, amount, reason);

// Check balance
bool sufficient = await walletService.hasSufficientBalance(uid, amount);

// Get transactions
Stream<List<WalletTransactionModel>> txns = walletService.getTransactions(uid);
```

### PaymentService

```dart
// Initialize
paymentService.initialize();

// Add money
await paymentService.addMoneyToWallet(
  uid: userId,
  amount: 100.0,
  userName: 'John Doe',
  userEmail: 'john@example.com',
  userPhone: '9999999999',
  onPaymentSuccess: (txnId) { /* Handle success */ },
  onPaymentFailure: (error) { /* Handle failure */ },
);

// Dispose
paymentService.dispose();
```

## 🎯 Common Tasks

### Add Money Flow
1. User taps "Add Money"
2. Selects amount
3. Razorpay opens
4. User pays
5. Success callback fires
6. Wallet credited
7. UI updates

### Deduct Money Flow
1. Check sufficient balance
2. Call deductMoney()
3. Firestore transaction runs
4. Balance updated
5. Transaction recorded
6. UI updates

## ⚠️ Important Notes

### DO:
- ✅ Use Firestore transactions
- ✅ Check balance before deduction
- ✅ Handle errors properly
- ✅ Log failed transactions
- ✅ Use serverTimestamp

### DON'T:
- ❌ Update balance directly
- ❌ Skip balance validation
- ❌ Ignore error handling
- ❌ Use client timestamps
- ❌ Mix UI and business logic

## 🐛 Troubleshooting

| Issue | Solution |
|-------|----------|
| Razorpay not opening | Check internet, verify key |
| Balance not updating | Check Firestore rules deployed |
| Payment success but no credit | Check console errors, verify callback |
| Insufficient balance | Add money first |
| Transaction not showing | Refresh screen, check Firestore |

## 📞 Quick Links

- **Razorpay Docs**: https://razorpay.com/docs/
- **Firebase Console**: https://console.firebase.google.com
- **Test Cards**: https://razorpay.com/docs/payments/payments/test-card-details/

## 🎯 Production Checklist

- [ ] Get Razorpay live keys
- [ ] Update payment_service.dart
- [ ] Deploy Firestore rules
- [ ] Test with real money
- [ ] Set up monitoring
- [ ] Train support team
- [ ] Create user docs
- [ ] Go live!

## 📊 Monitoring Queries

```javascript
// Get all failed transactions
db.collectionGroup('transactions')
  .where('status', '==', 'failed')
  .get()

// Get user balance
db.collection('wallets')
  .doc(userId)
  .get()
  .then(doc => doc.data().balance)
```

## 🎉 Status

✅ **PRODUCTION READY**

Replace test keys → Deploy rules → Go live!
