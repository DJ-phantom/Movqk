# Wallet & Ride Payment - Complete Test Guide

## ✅ What's Been Fixed

### 1. **Ride Completion Flow Updated**
- When captain completes ride → Rider sees payment selection screen
- Rider can choose: Wallet or Cash
- Payment is processed based on selection
- Balance is deducted only if wallet is selected

### 2. **Payment Selection Screen Enhanced**
- Shows current wallet balance
- Disables wallet option if insufficient balance
- Shows clear error messages
- Processes payment immediately
- Updates ride status in Firestore

### 3. **Wallet Service Integration**
- Uses new production-ready wallet service
- Transaction-safe deductions
- Proper error handling
- Balance validation before deduction

## 🧪 Complete Testing Flow

### Test 1: Add Money to Wallet

1. **Open Wallet Tab**
   - Navigate to Wallet from bottom navigation
   - Check current balance (should be ₹0 initially)

2. **Add Money**
   - Tap "Add Money" button
   - Select amount (e.g., ₹500)
   - Tap "Proceed to Pay"
   - Complete payment (Razorpay or simulation mode)
   - Verify balance updates to ₹500
   - Check transaction appears in history

**Expected Result**: ✅ Balance shows ₹500, transaction recorded

---

### Test 2: Complete Ride with Wallet Payment

1. **Book a Ride**
   - Go to Home tab
   - Set pickup and drop locations
   - Tap "Book Ride"
   - Select vehicle (e.g., Bike - ₹50)
   - Wait for captain to accept

2. **Ride in Progress**
   - Captain accepts ride
   - Ride starts
   - Map shows route
   - Captain completes ride

3. **Payment Selection Appears**
   - Screen shows: "Select Payment Method"
   - Shows ride summary
   - Shows fare amount
   - Shows two options:
     - ✅ Wallet (Balance: ₹500) - Enabled
     - ⭕ Cash - Available

4. **Select Wallet Payment**
   - Tap on "Wallet" option
   - Button shows: "Pay ₹50 with Wallet"
   - Tap the button
   - Processing indicator shows

5. **Payment Completes**
   - Success screen appears
   - Shows "Payment Successful!"
   - Shows "Amount deducted from your wallet"
   - Shows payment summary

6. **Verify Wallet Balance**
   - Go back to Wallet tab
   - Balance should be: ₹500 - ₹50 = ₹450
   - Transaction shows: "-₹50 Payment for ride"

**Expected Result**: 
- ✅ Balance: ₹450
- ✅ Ride marked as paid
- ✅ Transaction recorded
- ✅ Ride appears in history

---

### Test 3: Complete Ride with Cash Payment

1. **Book Another Ride**
   - Book a ride (e.g., Auto - ₹80)
   - Wait for captain to accept and complete

2. **Payment Selection**
   - Payment selection screen appears
   - Shows:
     - ✅ Wallet (Balance: ₹450) - Enabled
     - ⭕ Cash - Available

3. **Select Cash Payment**
   - Tap on "Cash" option
   - Button shows: "Pay ₹80 with Cash"
   - Tap the button

4. **Payment Completes**
   - Success screen appears
   - Shows "Cash payment confirmed"
   - Shows payment summary

5. **Verify Wallet Balance**
   - Go to Wallet tab
   - Balance should still be: ₹450 (unchanged)
   - No new transaction for this ride

**Expected Result**:
- ✅ Balance: ₹450 (unchanged)
- ✅ Ride marked as paid
- ✅ No wallet transaction
- ✅ Ride appears in history

---

### Test 4: Insufficient Balance Scenario

1. **Check Current Balance**
   - Wallet balance: ₹450

2. **Book Expensive Ride**
   - Book a ride (e.g., Mini - ₹500)
   - Wait for captain to complete

3. **Payment Selection**
   - Payment selection screen appears
   - Shows:
     - ❌ Wallet (Balance: ₹450) - **DISABLED**
     - Shows: "Insufficient balance"
     - ✅ Cash - Available (selected by default)

4. **Try to Select Wallet**
   - Wallet option is grayed out
   - Cannot be selected
   - Must use cash

5. **Pay with Cash**
   - Cash is auto-selected
   - Complete payment with cash
   - Balance remains ₹450

**Expected Result**:
- ✅ Wallet option disabled when insufficient
- ✅ Clear error message shown
- ✅ Cash payment works
- ✅ Balance unchanged

---

### Test 5: Multiple Rides with Wallet

1. **Starting Balance**: ₹450

2. **Ride 1**: Bike (₹50)
   - Pay with wallet
   - Balance: ₹450 - ₹50 = ₹400

3. **Ride 2**: Bike (₹50)
   - Pay with wallet
   - Balance: ₹400 - ₹50 = ₹350

4. **Ride 3**: Auto (₹80)
   - Pay with wallet
   - Balance: ₹350 - ₹80 = ₹270

5. **Check Transaction History**
   - Should show 4 transactions:
     1. +₹500 (Money added)
     2. -₹50 (Ride 1)
     3. -₹50 (Ride 2)
     4. -₹80 (Ride 3)

**Expected Result**:
- ✅ All deductions correct
- ✅ Final balance: ₹270
- ✅ All transactions recorded
- ✅ No duplicate deductions

---

### Test 6: Add More Money After Rides

1. **Current Balance**: ₹270

2. **Add Money**
   - Add ₹1000
   - Balance: ₹270 + ₹1000 = ₹1270

3. **Book Expensive Ride**
   - Book Mini (₹500)
   - Pay with wallet
   - Balance: ₹1270 - ₹500 = ₹770

**Expected Result**:
- ✅ Balance: ₹770
- ✅ All transactions recorded
- ✅ No errors

---

## 🔍 What to Verify

### In Wallet Screen:
- [ ] Balance displays correctly
- [ ] Balance updates in real-time
- [ ] Transactions show with correct amounts
- [ ] Credit transactions show with "+"
- [ ] Debit transactions show with "-"
- [ ] Timestamps are correct
- [ ] Transaction descriptions are clear

### In Payment Selection:
- [ ] Current balance shown
- [ ] Wallet option enabled when sufficient balance
- [ ] Wallet option disabled when insufficient balance
- [ ] Clear error message when insufficient
- [ ] Cash option always available
- [ ] Selected option highlighted
- [ ] Button text updates based on selection

### In Firestore:
- [ ] Wallet balance matches UI
- [ ] Transactions recorded correctly
- [ ] Ride payment status updated
- [ ] No duplicate transactions
- [ ] Timestamps are server timestamps

### Edge Cases:
- [ ] Concurrent rides don't cause issues
- [ ] Network interruption handled
- [ ] App restart preserves balance
- [ ] Multiple users don't interfere
- [ ] Negative balance prevented

---

## 🐛 Common Issues & Solutions

### Issue 1: Balance Not Updating
**Check**:
- Firestore rules deployed?
- User authenticated?
- Console for errors?

**Solution**: Deploy rules: `firebase deploy --only firestore:rules`

### Issue 2: Payment Selection Not Appearing
**Check**:
- Captain completed the ride?
- Ride status is "COMPLETED"?

**Solution**: Ensure captain taps "Complete Ride" button

### Issue 3: Wallet Option Always Disabled
**Check**:
- Wallet balance loaded?
- Balance > 0?
- Console for errors?

**Solution**: Add money to wallet first

### Issue 4: Double Deduction
**Check**:
- Firestore transactions used?
- No manual balance updates?

**Solution**: This shouldn't happen with current implementation

---

## 📊 Expected Firestore Structure

### After Adding ₹500:
```
wallets/
  {userId}/
    balance: 500
    transactions/
      {txnId1}/
        type: "credit"
        amount: 500
        method: "UPI"
        status: "success"
        timestamp: serverTimestamp
```

### After Ride Payment (₹50):
```
wallets/
  {userId}/
    balance: 450
    transactions/
      {txnId1}/
        type: "credit"
        amount: 500
        ...
      {txnId2}/
        type: "debit"
        amount: 50
        method: "RIDE"
        status: "success"
        reason: "Payment for ride from..."
        timestamp: serverTimestamp
```

### Ride Document:
```
rides/
  {rideId}/
    paymentStatus: "paid"
    paymentMethod: "wallet"
    status: "PAID"
    ...
```

---

## ✅ Success Criteria

All tests pass when:
- ✅ Money can be added to wallet
- ✅ Balance updates correctly
- ✅ Wallet payment deducts correct amount
- ✅ Cash payment doesn't affect wallet
- ✅ Insufficient balance prevents wallet payment
- ✅ All transactions recorded
- ✅ No duplicate deductions
- ✅ Real-time updates work
- ✅ Ride history shows paid rides
- ✅ No errors in console

---

## 🎯 Quick Test Checklist

- [ ] Add ₹500 to wallet
- [ ] Book ride (₹50)
- [ ] Captain completes ride
- [ ] Payment selection appears
- [ ] Select wallet payment
- [ ] Payment processes
- [ ] Balance shows ₹450
- [ ] Transaction recorded
- [ ] Book another ride (₹80)
- [ ] Select cash payment
- [ ] Balance stays ₹450
- [ ] Book expensive ride (₹500)
- [ ] Wallet option disabled
- [ ] Pay with cash
- [ ] All rides in history

---

## 🎉 Result

If all tests pass, your wallet system is working perfectly and ready for production!

**The wallet functionality is now complete with:**
- ✅ Add money via Razorpay
- ✅ Pay for rides with wallet
- ✅ Pay for rides with cash
- ✅ Balance validation
- ✅ Transaction history
- ✅ Real-time updates
- ✅ Secure deductions
- ✅ No duplicate charges
