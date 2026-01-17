/// Fare Calculation Service
/// Calculates ride fare based on distance and vehicle type
/// 
/// Fare Formula: fare = baseFare + (distanceInKm × perKmRate)
/// 
/// Vehicle Rates:
/// - Bike: ₹40 base + ₹5/km
/// - Auto: ₹80 base + ₹7/km
/// - Mini: ₹150 base + ₹15/km

class FareCalculationService {
  // Singleton pattern for reusability
  static final FareCalculationService _instance = FareCalculationService._internal();
  factory FareCalculationService() => _instance;
  FareCalculationService._internal();

  // Base fares for each vehicle type
  static const double _bikeBaseFare = 40.0;
  static const double _autoBaseFare = 80.0;
  static const double _miniBaseFare = 150.0;

  // Per kilometer rates for each vehicle type
  static const double _bikePerKmRate = 5.0;
  static const double _autoPerKmRate = 7.0;
  static const double _miniPerKmRate = 15.0;

  /// Calculate fare based on distance and vehicle type
  /// 
  /// Parameters:
  /// - distanceInKm: Distance in kilometers (double)
  /// - vehicleType: Vehicle type ("bike", "auto", "mini")
  /// 
  /// Returns:
  /// - int: Final fare rounded to nearest integer
  /// 
  /// Edge cases:
  /// - If distance <= 0, returns base fare only
  /// - If vehicle type is unknown, defaults to bike rates
  /// - Never returns negative values
  int calculateFare(double distanceInKm, String vehicleType) {
    // Ensure distance is not negative
    if (distanceInKm < 0) {
      distanceInKm = 0;
    }

    // Select base fare and per km rate based on vehicle type
    double baseFare;
    double perKmRate;

    switch (vehicleType.toLowerCase()) {
      case 'bike':
        baseFare = _bikeBaseFare;
        perKmRate = _bikePerKmRate;
        break;
      case 'auto':
        baseFare = _autoBaseFare;
        perKmRate = _autoPerKmRate;
        break;
      case 'mini':
        baseFare = _miniBaseFare;
        perKmRate = _miniPerKmRate;
        break;
      default:
        // Default to bike rates if vehicle type is unknown
        baseFare = _bikeBaseFare;
        perKmRate = _bikePerKmRate;
        break;
    }

    // Calculate fare: baseFare + (distance × perKmRate)
    double calculatedFare = baseFare + (distanceInKm * perKmRate);

    // Round to nearest integer and ensure non-negative
    int finalFare = calculatedFare.round();
    
    // Ensure fare is never negative
    if (finalFare < 0) {
      finalFare = baseFare.round();
    }

    return finalFare;
  }

  /// Get base fare for a vehicle type (useful for UI display)
  int getBaseFare(String vehicleType) {
    switch (vehicleType.toLowerCase()) {
      case 'bike':
        return _bikeBaseFare.round();
      case 'auto':
        return _autoBaseFare.round();
      case 'mini':
        return _miniBaseFare.round();
      default:
        return _bikeBaseFare.round();
    }
  }

  /// Get per km rate for a vehicle type (useful for UI display)
  int getPerKmRate(String vehicleType) {
    switch (vehicleType.toLowerCase()) {
      case 'bike':
        return _bikePerKmRate.round();
      case 'auto':
        return _autoPerKmRate.round();
      case 'mini':
        return _miniPerKmRate.round();
      default:
        return _bikePerKmRate.round();
    }
  }
}
