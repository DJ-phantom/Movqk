import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../models/ride_model.dart';
import 'payment_screen.dart';

class RideCompletedScreen extends StatelessWidget {
  final RideModel ride;

  const RideCompletedScreen({
    super.key,
    required this.ride,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ride Completed'),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            // Success icon
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(50),
              ),
              child: const Icon(
                Icons.check_circle,
                size: 60,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              'Ride Completed!',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 16),

            const Text(
              'Thank you for riding with us',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 32),

            // Trip summary card
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Trip Summary',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Route
                    Row(
                      children: [
                        const Icon(Icons.radio_button_checked, color: Colors.green, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            ride.pickup,
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.location_on, color: Colors.red, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            ride.drop,
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 32),

                    // Trip details
                    _DetailRow(
                      label: 'Distance',
                      value: '5.2 km', // Mock data
                    ),
                    const SizedBox(height: 12),
                    _DetailRow(
                      label: 'Duration',
                      value: '18 mins', // Mock data
                    ),
                    const SizedBox(height: 12),
                    _DetailRow(
                      label: 'Vehicle',
                      value: ride.vehicleType.toUpperCase(),
                    ),
                    const SizedBox(height: 12),
                    _DetailRow(
                      label: 'Date & Time',
                      value: _formatDateTime(ride.createdAt),
                    ),
                    const Divider(height: 32),

                    // Fare breakdown
                    _DetailRow(
                      label: 'Base Fare',
                      value: '₹${(ride.price * 0.8).toInt()}', // Mock calculation
                    ),
                    const SizedBox(height: 8),
                    _DetailRow(
                      label: 'Distance Charge',
                      value: '₹${(ride.price * 0.2).toInt()}', // Mock calculation
                    ),
                    const SizedBox(height: 8),
                    _DetailRow(
                      label: 'Taxes',
                      value: '₹0',
                    ),
                    const Divider(height: 16),
                    _DetailRow(
                      label: 'Total Fare',
                      value: '₹${ride.price.toInt()}',
                      isTotal: true,
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),

            // Pay button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PaymentScreen(ride: ride),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text(
                  'Pay ₹${ride.price.toInt()}',
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} at ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isTotal;

  const _DetailRow({
    required this.label,
    required this.value,
    this.isTotal = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 18 : 16,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            color: isTotal ? null : Colors.grey[600],
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isTotal ? 18 : 16,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.w500,
            color: isTotal ? AppTheme.primaryColor : null,
          ),
        ),
      ],
    );
  }
}