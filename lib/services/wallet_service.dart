import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/wallet_transaction_model.dart';

/// Production-ready Wallet Service
/// Handles all wallet operations with Firestore transactions
/// Follows industry standards for secure wallet management
class WalletService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get user wallet balance
  /// Returns 0.0 if wallet doesn't exist
  Future<double> getBalance(String uid) async {
    try {
      final walletDoc = await _firestore.collection('wallets').doc(uid).get();
      
      if (!walletDoc.exists) {
        // Initialize wallet if it doesn't exist
        await _initializeWallet(uid);
        return 0.0;
      }
      
      final data = walletDoc.data();
      return (data?['balance'] ?? 0.0).toDouble();
    } catch (e) {
      throw Exception('Failed to get balance: ${e.toString()}');
    }
  }

  /// Stream wallet balance for real-time updates
  Stream<double> streamBalance(String uid) {
    return _firestore
        .collection('wallets')
        .doc(uid)
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists) {
        return 0.0;
      }
      final data = snapshot.data();
      return (data?['balance'] ?? 0.0).toDouble();
    });
  }

  /// Add money to wallet
  /// Uses Firestore transaction to prevent race conditions
  /// Should only be called after successful payment
  Future<void> addMoney(String uid, double amount, String method) async {
    if (amount <= 0) {
      throw Exception('Amount must be greater than 0');
    }

    try {
      await _firestore.runTransaction((transaction) async {
        // Get wallet document reference
        final walletRef = _firestore.collection('wallets').doc(uid);
        final walletSnapshot = await transaction.get(walletRef);

        double currentBalance = 0.0;
        
        if (walletSnapshot.exists) {
          final data = walletSnapshot.data();
          currentBalance = (data?['balance'] ?? 0.0).toDouble();
        }

        // Calculate new balance
        final newBalance = currentBalance + amount;

        // Update wallet balance
        transaction.set(
          walletRef,
          {'balance': newBalance},
          SetOptions(merge: true),
        );

        // Create transaction record
        final txnRef = walletRef.collection('transactions').doc();
        final txnData = WalletTransactionModel(
          id: txnRef.id,
          type: 'credit',
          amount: amount,
          method: method,
          status: 'success',
          reason: 'Money added to wallet',
          timestamp: DateTime.now(),
        );

        transaction.set(txnRef, txnData.toMap());
      });
    } catch (e) {
      throw Exception('Failed to add money: ${e.toString()}');
    }
  }

  /// Deduct money from wallet
  /// Uses Firestore transaction to prevent negative balance
  /// Returns true if successful, false if insufficient balance
  Future<bool> deductMoney(String uid, double amount, String reason) async {
    if (amount <= 0) {
      throw Exception('Amount must be greater than 0');
    }

    try {
      bool success = false;

      await _firestore.runTransaction((transaction) async {
        // Get wallet document reference
        final walletRef = _firestore.collection('wallets').doc(uid);
        final walletSnapshot = await transaction.get(walletRef);

        if (!walletSnapshot.exists) {
          throw Exception('Wallet not found');
        }

        final data = walletSnapshot.data();
        final currentBalance = (data?['balance'] ?? 0.0).toDouble();

        // Check if sufficient balance
        if (currentBalance < amount) {
          throw Exception('Insufficient balance');
        }

        // Calculate new balance
        final newBalance = currentBalance - amount;

        // Update wallet balance
        transaction.update(walletRef, {'balance': newBalance});

        // Create transaction record
        final txnRef = walletRef.collection('transactions').doc();
        final txnData = WalletTransactionModel(
          id: txnRef.id,
          type: 'debit',
          amount: amount,
          method: 'RIDE',
          status: 'success',
          reason: reason,
          timestamp: DateTime.now(),
        );

        transaction.set(txnRef, txnData.toMap());
        success = true;
      });

      return success;
    } catch (e) {
      if (e.toString().contains('Insufficient balance')) {
        return false;
      }
      throw Exception('Failed to deduct money: ${e.toString()}');
    }
  }

  /// Get transaction history
  /// Returns stream of transactions ordered by timestamp
  Stream<List<WalletTransactionModel>> getTransactions(String uid) {
    return _firestore
        .collection('wallets')
        .doc(uid)
        .collection('transactions')
        .orderBy('timestamp', descending: true)
        .limit(50) // Limit to last 50 transactions
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return WalletTransactionModel.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }

  /// Check if user has sufficient balance
  Future<bool> hasSufficientBalance(String uid, double amount) async {
    try {
      final balance = await getBalance(uid);
      return balance >= amount;
    } catch (e) {
      return false;
    }
  }

  /// Initialize wallet for new user
  /// Private method called automatically when needed
  Future<void> _initializeWallet(String uid) async {
    try {
      await _firestore.collection('wallets').doc(uid).set({
        'balance': 0.0,
      });
    } catch (e) {
      // Ignore if wallet already exists
      print('Wallet initialization: ${e.toString()}');
    }
  }

  /// Record failed transaction
  /// Used when payment fails or deduction fails
  Future<void> recordFailedTransaction({
    required String uid,
    required String type,
    required double amount,
    required String method,
    required String reason,
  }) async {
    try {
      final walletRef = _firestore.collection('wallets').doc(uid);
      final txnRef = walletRef.collection('transactions').doc();
      
      final txnData = WalletTransactionModel(
        id: txnRef.id,
        type: type,
        amount: amount,
        method: method,
        status: 'failed',
        reason: reason,
        timestamp: DateTime.now(),
      );

      await txnRef.set(txnData.toMap());
    } catch (e) {
      print('Failed to record failed transaction: ${e.toString()}');
    }
  }
}