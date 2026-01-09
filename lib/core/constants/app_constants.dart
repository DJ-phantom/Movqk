class AppConstants {
  static const String appName = 'Movqk';
  static const Duration splashDuration = Duration(seconds: 3);
  
  // Ride Status
  static const String rideStatusSearching = 'SEARCHING';
  static const String rideStatusAccepted = 'ACCEPTED';
  static const String rideStatusOngoing = 'ONGOING';
  static const String rideStatusCompleted = 'COMPLETED';
  static const String rideStatusPaid = 'PAID';
  
  // User Roles
  static const String roleRider = 'rider';
  static const String roleCaptain = 'captain';
  
  // Vehicle Types
  static const String vehicleBike = 'bike';
  static const String vehicleAuto = 'auto';
  static const String vehicleMini = 'mini';
  
  // Pricing (in rupees)
  static const double bikeFare = 50.0;
  static const double autoFare = 80.0;
  static const double miniFare = 120.0;
}