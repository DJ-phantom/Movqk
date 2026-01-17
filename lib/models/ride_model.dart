import 'package:cloud_firestore/cloud_firestore.dart';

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
  final String? paymentMethod; // "wallet" or "cash"
  final String? paymentStatus; // "pending" or "paid"
  final bool? walletDeducted; // prevent double deduction
  
  // Location coordinates
  final double? pickupLat;
  final double? pickupLng;
  final double? dropLat;
  final double? dropLng;
  final double? captainLat;
  final double? captainLng;
  
  // Trip details
  final double? distance; // in kilometers
  final int? estimatedTime; // in minutes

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
    this.paymentMethod,
    this.paymentStatus,
    this.walletDeducted,
    this.pickupLat,
    this.pickupLng,
    this.dropLat,
    this.dropLng,
    this.captainLat,
    this.captainLng,
    this.distance,
    this.estimatedTime,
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
      createdAt: map['createdAt'] != null 
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      paymentMethod: map['paymentMethod'],
      paymentStatus: map['paymentStatus'],
      walletDeducted: map['walletDeducted'],
      pickupLat: map['pickupLat']?.toDouble(),
      pickupLng: map['pickupLng']?.toDouble(),
      dropLat: map['dropLat']?.toDouble(),
      dropLng: map['dropLng']?.toDouble(),
      captainLat: map['captainLat']?.toDouble(),
      captainLng: map['captainLng']?.toDouble(),
      distance: map['distance']?.toDouble(),
      estimatedTime: map['estimatedTime']?.toInt(),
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
      'createdAt': FieldValue.serverTimestamp(),
      'paymentMethod': paymentMethod,
      'paymentStatus': paymentStatus,
      'walletDeducted': walletDeducted,
      'pickupLat': pickupLat,
      'pickupLng': pickupLng,
      'dropLat': dropLat,
      'dropLng': dropLng,
      'captainLat': captainLat,
      'captainLng': captainLng,
      'distance': distance,
      'estimatedTime': estimatedTime,
    };
  }

  RideModel copyWith({
    String? captainId,
    String? status,
    String? paymentMethod,
    String? paymentStatus,
    bool? walletDeducted,
    double? captainLat,
    double? captainLng,
    double? distance,
    int? estimatedTime,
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
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      walletDeducted: walletDeducted ?? this.walletDeducted,
      pickupLat: pickupLat,
      pickupLng: pickupLng,
      dropLat: dropLat,
      dropLng: dropLng,
      captainLat: captainLat ?? this.captainLat,
      captainLng: captainLng ?? this.captainLng,
      distance: distance ?? this.distance,
      estimatedTime: estimatedTime ?? this.estimatedTime,
    );
  }
}