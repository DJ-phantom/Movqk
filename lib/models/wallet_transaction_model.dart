import 'package:cloud_firestore/cloud_firestore.dart';

class WalletTransactionModel {
  final String id;
  final String type; // "credit" or "debit"
  final double amount;
  final String method; // "UPI" or "RIDE"
  final String status; // "success" or "failed"
  final String? reason; // Optional reason for transaction
  final DateTime timestamp;

  WalletTransactionModel({
    required this.id,
    required this.type,
    required this.amount,
    required this.method,
    required this.status,
    this.reason,
    required this.timestamp,
  });

  // Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'amount': amount,
      'method': method,
      'status': status,
      'reason': reason,
      'timestamp': FieldValue.serverTimestamp(),
    };
  }

  // Create from Firestore document
  factory WalletTransactionModel.fromMap(Map<String, dynamic> map, String id) {
    return WalletTransactionModel(
      id: id,
      type: map['type'] ?? 'credit',
      amount: (map['amount'] ?? 0.0).toDouble(),
      method: map['method'] ?? 'UPI',
      status: map['status'] ?? 'success',
      reason: map['reason'],
      timestamp: map['timestamp'] != null 
          ? (map['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  // Helper method to get formatted amount with sign
  String get formattedAmount {
    final sign = type == 'credit' ? '+' : '-';
    return '$sign₹${amount.toStringAsFixed(0)}';
  }

  // Helper method to check if transaction is credit
  bool get isCredit => type == 'credit';
  
  // Helper method to get description
  String get description {
    if (reason != null && reason!.isNotEmpty) {
      return reason!;
    }
    
    if (type == 'credit') {
      return 'Money added via $method';
    } else {
      return 'Payment for ride';
    }
  }
}