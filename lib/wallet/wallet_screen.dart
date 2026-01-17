import 'package:flutter/material.dart';
import 'dart:async';
import '../core/theme/app_theme.dart';
import '../services/wallet_service.dart';
import '../services/payment_service.dart';
import '../services/auth_service.dart';
import '../models/wallet_transaction_model.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final WalletService _walletService = WalletService();
  final PaymentService _paymentService = PaymentService();
  final AuthService _authService = AuthService();
  
  StreamSubscription? _balanceSubscription;
  StreamSubscription? _transactionsSubscription;
  
  double _walletBalance = 0.0;
  List<WalletTransactionModel> _transactions = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _paymentService.initialize();
    _loadWalletData();
  }

  @override
  void dispose() {
    _balanceSubscription?.cancel();
    _transactionsSubscription?.cancel();
    _paymentService.dispose();
    super.dispose();
  }

  void _loadWalletData() {
    final userId = _authService.currentUser?.uid;
    if (userId == null) return;

    // Listen to wallet balance changes
    _balanceSubscription = _walletService.streamBalance(userId).listen(
      (balance) {
        if (mounted) {
          setState(() {
            _walletBalance = balance;
          });
        }
      },
      onError: (error) {
        print('Error streaming balance: $error');
      },
    );

    // Listen to transaction changes
    _transactionsSubscription = _walletService.getTransactions(userId).listen(
      (transactions) {
        if (mounted) {
          setState(() {
            _transactions = transactions;
          });
        }
      },
      onError: (error) {
        print('Error streaming transactions: $error');
      },
    );
  }

  Future<void> _showAddMoneyDialog() async {
    final amounts = [100.0, 200.0, 500.0, 1000.0, 2000.0];
    double? selectedAmount;
    final TextEditingController customAmountController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Money to Wallet'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select or enter amount:'),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: amounts.map((amount) {
                  return ChoiceChip(
                    label: Text('₹${amount.toInt()}'),
                    selected: selectedAmount == amount,
                    onSelected: (selected) {
                      setDialogState(() {
                        selectedAmount = selected ? amount : null;
                        customAmountController.clear();
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: customAmountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Custom Amount',
                  prefixText: '₹',
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
                  setDialogState(() {
                    selectedAmount = null;
                  });
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                double? amount = selectedAmount;
                if (customAmountController.text.isNotEmpty) {
                  amount = double.tryParse(customAmountController.text);
                }
                
                if (amount != null && amount > 0) {
                  Navigator.of(context).pop();
                  _initiatePayment(amount);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please select or enter a valid amount'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                }
              },
              child: const Text('Proceed to Pay'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _initiatePayment(double amount) async {
    final userId = _authService.currentUser?.uid;
    final userName = _authService.currentUser?.displayName ?? 'User';
    final userEmail = _authService.currentUser?.email ?? 'user@example.com';
    final userPhone = _authService.currentUser?.phoneNumber ?? '9999999999';

    if (userId == null) {
      _showErrorSnackbar('Please login to add money');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await _paymentService.addMoneyToWallet(
        uid: userId,
        amount: amount,
        userName: userName,
        userEmail: userEmail,
        userPhone: userPhone,
        onPaymentSuccess: (transactionId) {
          if (mounted) {
            setState(() {
              _isLoading = false;
            });
            _showSuccessSnackbar('₹${amount.toInt()} added successfully!');
          }
        },
        onPaymentFailure: (error) {
          if (mounted) {
            setState(() {
              _isLoading = false;
            });
            _showErrorSnackbar('Payment failed: $error');
          }
        },
      );
      
      // Reset loading after a timeout if Razorpay doesn't open
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted && _isLoading) {
          setState(() {
            _isLoading = false;
          });
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _showErrorSnackbar('Failed to initiate payment: ${e.toString()}');
      }
    }
  }

  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Wallet'),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Wallet Balance Card
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.primaryColor, AppTheme.primaryColor.withOpacity(0.8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryColor.withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Wallet Balance',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.security, color: Colors.white, size: 14),
                          SizedBox(width: 4),
                          Text(
                            'Secure',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '₹${_walletBalance.toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _showAddMoneyDialog,
                    icon: _isLoading 
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                            ),
                          )
                        : const Icon(Icons.add),
                    label: Text(_isLoading ? 'Processing...' : 'Add Money'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppTheme.primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Transactions Section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Text(
                  'Recent Transactions',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                if (_transactions.isNotEmpty)
                  Text(
                    '${_transactions.length} transactions',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          
          Expanded(
            child: _transactions.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.receipt_long,
                          size: 64,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'No transactions yet',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Add money to get started',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _transactions.length,
                    itemBuilder: (context, index) {
                      final transaction = _transactions[index];
                      return _TransactionTile(transaction: transaction);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final WalletTransactionModel transaction;

  const _TransactionTile({required this.transaction});

  @override
  Widget build(BuildContext context) {
    final isSuccess = transaction.status == 'success';
    
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isSuccess
              ? (transaction.isCredit 
                  ? Colors.green.withOpacity(0.1)
                  : Colors.red.withOpacity(0.1))
              : Colors.grey.withOpacity(0.1),
          child: Icon(
            _getTransactionIcon(),
            color: isSuccess
                ? (transaction.isCredit ? Colors.green : Colors.red)
                : Colors.grey,
          ),
        ),
        title: Text(
          transaction.description,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _formatDate(transaction.timestamp),
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
            if (!isSuccess)
              Text(
                'Failed',
                style: TextStyle(
                  color: Colors.red[700],
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
        trailing: Text(
          transaction.formattedAmount,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: isSuccess
                ? (transaction.isCredit ? Colors.green : Colors.red)
                : Colors.grey,
          ),
        ),
      ),
    );
  }

  IconData _getTransactionIcon() {
    if (transaction.method == 'UPI') {
      return transaction.isCredit ? Icons.add_circle : Icons.remove_circle;
    } else if (transaction.method == 'RIDE') {
      return Icons.directions_car;
    }
    return Icons.receipt;
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today, ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Yesterday, ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}
