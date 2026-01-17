# Captain Module - Visual Feature Guide

## 🗺️ Map View

### What You See:

```
┌─────────────────────────────────────┐
│  Captain Dashboard                  │
├─────────────────────────────────────┤
│                                     │
│  ┌─────────────────────────────┐   │
│  │ ✓ You are Online - Looking │   │  ← Status Bar (Green/Grey)
│  └─────────────────────────────┘   │
│                                     │
│         🏍️  ← Your Location        │
│        (Green when online)          │
│                                     │
│    📍₹50    📍₹80                  │  ← Available Rides
│   (Orange markers with prices)      │
│                                     │
│                                     │
│                          📍         │  ← My Location Button
│                                     │
├─────────────────────────────────────┤
│  Vehicle Selection                  │
│  [Bike] [Auto] [Mini]              │
│                                     │
│  [    Go Online / Go Offline    ]  │
│                                     │
│  Today's Earnings: ₹450            │
│  3 rides completed                  │
│                                     │
│  [ 2 Ride Requests Available ]     │  ← Tap to see list
└─────────────────────────────────────┘
```

## 📋 Available Rides Dialog

### When You Tap "X Ride Requests Available":

```
┌─────────────────────────────────────┐
│  Available Ride Requests            │
├─────────────────────────────────────┤
│                                     │
│  ┌───────────────────────────────┐ │
│  │ ₹50  Connaught Place          │ │
│  │      To: India Gate           │ │
│  │                    [X] [View] │ │  ← X = Reject, View = Details
│  └───────────────────────────────┘ │
│                                     │
│  ┌───────────────────────────────┐ │
│  │ ₹80  Karol Bagh               │ │
│  │      To: Rajouri Garden       │ │
│  │                    [X] [View] │ │
│  └───────────────────────────────┘ │
│                                     │
│                        [Close]      │
└─────────────────────────────────────┘
```

## 🚫 Reject Flow

### Option 1: Reject from List

```
Step 1: Tap orange button
   ↓
Step 2: See list of rides
   ↓
Step 3: Tap [X] button
   ↓
Step 4: Ride disappears
   ↓
Step 5: "Ride rejected. It won't appear again." ✓
```

### Option 2: Reject from Details

```
Step 1: Tap ride marker on map OR tap [View]
   ↓
Step 2: See ride details popup
   ↓
Step 3: Tap [Reject] button
   ↓
Step 4: Return to map
   ↓
Step 5: "Ride rejected. It won't appear again." ✓
```

## 🎯 Ride Request Screen

### When You View a Ride:

```
┌─────────────────────────────────────┐
│                                     │
│  🚗  New Ride Request         ₹50  │
│                                     │
│  ┌─────────────────────────────┐   │
│  │ ● Pickup                    │   │
│  │   Connaught Place           │   │
│  │                             │   │
│  │ 📍 Drop                     │   │
│  │   India Gate                │   │
│  └─────────────────────────────┘   │
│                                     │
│  🚗 Vehicle: BIKE                  │
│  📏 Distance: 5.2 km               │
│  ⏱️ Duration: 18 min                │
│                                     │
│  [   Reject   ]  [   Accept   ]    │  ← Choose action
│                                     │
└─────────────────────────────────────┘
```

## 🔄 Status Changes

### Going Online:

```
OFFLINE                    ONLINE
   ↓                         ↓
Grey marker  →  Tap "Go Online"  →  Green marker
No rides                    See available rides
                           Orange markers appear
```

### Going Offline:

```
ONLINE                     OFFLINE
   ↓                         ↓
Green marker  →  Tap "Go Offline"  →  Grey marker
See rides                   Rides disappear
                           Stop tracking
```

## 💡 Visual Indicators

### Map Markers:

| Marker | Meaning | Color |
|--------|---------|-------|
| 🏍️ / 🛺 / 🚗 | Your location (vehicle icon) | Green (online) / Grey (offline) |
| 📍 with ₹ | Available ride pickup | Orange |
| Status bar | Online/Offline status | Green / Grey |

### Buttons:

| Button | Action | Location |
|--------|--------|----------|
| 📍 (bottom right) | Center map on your location | Map view |
| Orange button | View available rides list | Bottom section |
| [X] | Reject ride (won't appear again) | Ride list |
| [View] | See ride details | Ride list |
| [Reject] | Reject ride from details | Ride details |
| [Accept] | Accept ride | Ride details |

## 🎨 Color Coding

- **Green**: Online, Active, Success
- **Grey**: Offline, Inactive
- **Orange**: Available rides, Warnings
- **Red**: Reject, Cancel
- **Blue**: Information

## 📱 Interaction Flow

```
Open App
   ↓
See Map with Your Location
   ↓
Select Vehicle Type
   ↓
Tap "Go Online"
   ↓
Marker Turns Green
   ↓
Available Rides Appear (Orange Markers)
   ↓
Option A: Tap Marker → View Details
Option B: Tap Orange Button → See List
   ↓
Choose: Accept or Reject
   ↓
If Reject: Ride Never Appears Again ✓
If Accept: Navigate to Ride Progress
```

## 🎯 Key Takeaways

1. **Green = Online**: Your marker is green when you're online
2. **Orange = Rides**: Orange markers are available rides
3. **X = Never Again**: Rejected rides won't come back
4. **Tap Markers**: Quick way to view ride details
5. **Manual Control**: You decide when to check rides

---

**Everything is visual and intuitive!** 👀
