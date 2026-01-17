import 'package:cloud_firestore/cloud_firestore.dart';

class CaptainModel {
  final String id;
  final String userId;
  final bool isOnline;
  final double lat;
  final double lng;
  final String vehicleType; // Added vehicle type
  final DateTime? updatedAt;

  CaptainModel({
    required this.id,
    required this.userId,
    required this.isOnline,
    required this.lat,
    required this.lng,
    required this.vehicleType,
    this.updatedAt,
  });

  // Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'isOnline': isOnline,
      'lat': lat,
      'lng': lng,
      'vehicleType': vehicleType,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  // Create from Firestore document
  factory CaptainModel.fromMap(Map<String, dynamic> map, String id) {
    return CaptainModel(
      id: id,
      userId: map['userId'] ?? '',
      isOnline: map['isOnline'] ?? false,
      lat: (map['lat'] ?? 0.0).toDouble(),
      lng: (map['lng'] ?? 0.0).toDouble(),
      vehicleType: map['vehicleType'] ?? 'bike',
      updatedAt: map['updatedAt'] != null 
          ? (map['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }

  // Copy with method for updates
  CaptainModel copyWith({
    String? id,
    String? userId,
    bool? isOnline,
    double? lat,
    double? lng,
    String? vehicleType,
    DateTime? updatedAt,
  }) {
    return CaptainModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      isOnline: isOnline ?? this.isOnline,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      vehicleType: vehicleType ?? this.vehicleType,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}