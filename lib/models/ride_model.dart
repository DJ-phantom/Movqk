class RideModel {
  final String id;
  final String riderId;
  final String? captainId;
  final String pickup;
  final String drop;
  final String status;
  final double price;
  final String vehicleType;
  final DateTime createdAt;

  RideModel({
    required this.id,
    required this.riderId,
    this.captainId,
    required this.pickup,
    required this.drop,
    required this.status,
    required this.price,
    required this.vehicleType,
    required this.createdAt,
  });

  factory RideModel.fromMap(Map<String, dynamic> map, String id) {
    return RideModel(
      id: id,
      riderId: map['riderId'] ?? '',
      captainId: map['captainId'],
      pickup: map['pickup'] ?? '',
      drop: map['drop'] ?? '',
      status: map['status'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      vehicleType: map['vehicleType'] ?? '',
      createdAt: DateTime.parse(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'riderId': riderId,
      'captainId': captainId,
      'pickup': pickup,
      'drop': drop,
      'status': status,
      'price': price,
      'vehicleType': vehicleType,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  RideModel copyWith({
    String? captainId,
    String? status,
  }) {
    return RideModel(
      id: id,
      riderId: riderId,
      captainId: captainId ?? this.captainId,
      pickup: pickup,
      drop: drop,
      status: status ?? this.status,
      price: price,
      vehicleType: vehicleType,
      createdAt: createdAt,
    );
  }
}