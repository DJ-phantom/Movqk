# Testing Guide - All Features

## 🧪 Test 1: Ride History

### Steps:
1. **As Rider**: Book a ride
2. **As Captain**: Accept the ride
3. **As Captain**: Start the ride
4. **As Captain**: Complete the ride
5. **Check**: Captain's ride history → Ride should appear with status "COMPLETED"
6. **Check**: Rider's ride history → Ride should appear with status "COMPLETED"
7. **As Rider**: Pay for the ride (wallet or cash)
8. **Check**: Both histories → Status should update to "PAID"

### Expected Results:
- ✅ Ride appears in captain history after completion
- ✅ Ride appears in rider history after completion
- ✅ Status updates to PAID after payment
- ✅ Real-time updates (no refresh needed)

---

## 🧪 Test 2: Popup Notification

### Steps:
1. **As Captain**: Make sure you're OFFLINE
2. **As Rider**: Book a new ride
3. **As Captain**: Go ONLINE
4. **Check**: Popup should appear with ride details
5. **Option A**: Click "Reject" → Popup closes, ride won't appear again
6. **Option B**: Click "View Details" → Opens ride request screen

### Expected Results:
- ✅ Popup appears ONCE when new ride is available
- ✅ Shows pickup, drop, vehicle type, and price
- ✅ Reject button works and hides ride permanently
- ✅ View Details button opens ride request screen
- ✅ No duplicate popups for same ride

---

## 🧪 Test 3: Old Rides Cleanup

### Steps:
1. **As Rider**: Book a ride
2. **Wait**: Don't accept it for 15+ minutes
3. **As Captain**: Go online
4. **Check**: Old ride should NOT appear

### Expected Results:
- ✅ Rides older than 15 minutes don't appear
- ✅ Only fresh rides show to captains
- ✅ Old rides are auto-cancelled in database

---

## 🧪 Test 4: Reject Functionality

### Steps:
1. **As Captain**: See available rides (popup or list)
2. **Click**: Reject button (X or Reject)
3. **Check**: Ride disappears immediately
4. **Close app**: Completely close the app
5. **Reopen app**: Open app and go online
6. **Check**: Rejected ride should NOT appear

### Expected Results:
- ✅ Rejected rides disappear immediately
- ✅ Rejected rides never appear again
- ✅ Works even after app restart
- ✅ Confirmation message shows

---

## 🧪 Test 5: Map Integration

### Steps:
1. **As Captain**: Open app
2. **Check**: Map shows your location
3. **Go Online**: Tap "Go Online"
4. **Check**: Your marker turns green
5. **As Rider**: Book a ride
6. **Check**: Orange marker appears on captain's map
7. **Tap**: Orange marker
8. **Check**: Opens ride request screen

### Expected Results:
- ✅ Map loads with captain location
- ✅ Green marker when online
- ✅ Grey marker when offline
- ✅ Orange markers for available rides
- ✅ Tap markers to view details

---

## 🧪 Test 6: Multiple Rides

### Steps:
1. **As Rider 1**: Book a ride
2. **As Captain**: See popup for Ride 1
3. **Click**: Reject
4. **As Rider 2**: Book another ride
5. **Check**: Popup should appear for Ride 2
6. **Click**: Accept
7. **Check**: Ride 1 should not appear anywhere

### Expected Results:
- ✅ Each new ride shows popup once
- ✅ Rejected rides don't reappear
- ✅ Can accept/reject multiple rides
- ✅ Only valid rides show

---

## 🧪 Test 7: Complete Flow

### Full Journey Test:
1. **Rider**: Book ride → Status: SEARCHING
2. **Captain**: See popup → Accept
3. **Check**: Status changes to ACCEPTED
4. **Captain**: Start ride → Status: ONGOING
5. **Captain**: Complete ride → Status: COMPLETED
6. **Check**: Appears in both ride histories
7. **Rider**: Pay with wallet → Status: PAID
8. **Check**: Status updates in both histories
9. **Check**: Wallet balance deducted (if wallet payment)

### Expected Results:
- ✅ All status transitions work
- ✅ Ride appears in history after completion
- ✅ Payment updates status
- ✅ Wallet deduction works (if wallet payment)
- ✅ Real-time updates throughout

---

## 🐛 Common Issues & Solutions

### Issue: Ride history is empty
**Solution**: Make sure rides are COMPLETED or PAID. Ongoing rides don't appear in history.

### Issue: Old rides still appearing
**Solution**: Wait for captain to go online (triggers cleanup) or manually refresh.

### Issue: Popup not showing
**Solution**: Make sure captain is online and ride is fresh (< 15 minutes old).

### Issue: Rejected ride reappears
**Solution**: Check if app has storage permission. Rejections are stored locally.

### Issue: Map not loading
**Solution**: Check internet connection and location permissions.

---

## ✅ Quick Checklist

Before marking as complete, verify:

- [ ] Ride history updates in real-time
- [ ] Popup shows once for new rides
- [ ] Old rides (15+ min) don't appear
- [ ] Rejected rides never reappear
- [ ] Map shows captain location
- [ ] Map shows available rides
- [ ] Accept/reject buttons work
- [ ] Payment updates ride status
- [ ] Both captain and rider see history
- [ ] No mock data anywhere

---

## 📱 Test Devices

Test on:
- [ ] Android device
- [ ] Different screen sizes
- [ ] With/without internet
- [ ] With/without location permission

---

**All tests should pass!** ✅
