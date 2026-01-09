import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import 'ride_searching_screen.dart';

class VehicleSelectionScreen extends StatefulWidget {
  final String pickup;
  final String drop;

  const VehicleSelectionScreen({
    super.key,
    required this.pickup,
    required this.drop,
  });

  @override
  State<VehicleSelectionScreen> createState() => _VehicleSelectionScreenState();
}

class _VehicleSelectionScreenState extends State<VehicleSelectionScreen> {
  String? _selectedVehicle;

  void _selectVehicle(String vehicleType) {
    setState(() {
      _selectedVehicle = vehicleType;
    });
  }

  void _bookRide() {
    if (_selectedVehicle == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a vehicle type'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RideSearchingScreen(
          pickup: widget.pickup,
          drop: widget.drop,
          vehicleType: _selectedVehicle!,
          fare: _getFare(_selectedVehicle!),
        ),
      ),
    );
  }

  double _getFare(String vehicleType) {
    switch (vehicleType) {
      case AppConstants.vehicleBike:
        return AppConstants.bikeFare;
      case AppConstants.vehicleAuto:
        return AppConstants.autoFare;
      case AppConstants.vehicleMini:
        return AppConstants.miniFare;
      default:
        return AppConstants.bikeFare;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Vehicle'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Trip details
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Trip Details',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.radio_button_checked, color: Colors.green, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'From: ${widget.pickup}',
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.location_on, color: Colors.red, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'To: ${widget.drop}',
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Vehicle options
            const Text(
              'Choose your ride',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            Expanded(
              child: ListView(
                children: [
                  _VehicleCard(
                    vehicleType: AppConstants.vehicleBike,
                    title: 'Bike',
                    subtitle: 'Quick and affordable',
                    fare: AppConstants.bikeFare,
                    icon: Icons.two_wheeler,
                    isSelected: _selectedVehicle == AppConstants.vehicleBike,
                    onTap: () => _selectVehicle(AppConstants.vehicleBike),
                  ),
                  const SizedBox(height: 12),
                  _VehicleCard(
                    vehicleType: AppConstants.vehicleAuto,
                    title: 'Auto',
                    subtitle: 'Comfortable 3-wheeler',
                    fare: AppConstants.autoFare,
                    icon: Icons.agriculture,
                    isSelected: _selectedVehicle == AppConstants.vehicleAuto,
                    onTap: () => _selectVehicle(AppConstants.vehicleAuto),
                  ),
                  const SizedBox(height: 12),
                  _VehicleCard(
                    vehicleType: AppConstants.vehicleMini,
                    title: 'Mini',
                    subtitle: 'AC car for comfort',
                    fare: AppConstants.miniFare,
                    icon: Icons.directions_car,
                    isSelected: _selectedVehicle == AppConstants.vehicleMini,
                    onTap: () => _selectVehicle(AppConstants.vehicleMini),
                  ),
                ],
              ),
            ),

            // Book ride button
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16.0),
              child: ElevatedButton(
                onPressed: _bookRide,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text(
                  _selectedVehicle != null 
                    ? 'Book ${_selectedVehicle!.toUpperCase()} - ₹${_getFare(_selectedVehicle!).toInt()}'
                    : 'Select a vehicle',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  final String vehicleType;
  final String title;
  final String subtitle;
  final double fare;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _VehicleCard({
    required this.vehicleType,
    required this.title,
    required this.subtitle,
    required this.fare,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: isSelected ? 4 : 1,
      color: isSelected ? AppTheme.primaryColor.withOpacity(0.1) : null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              // Vehicle icon
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: isSelected 
                    ? AppTheme.primaryColor 
                    : Colors.grey.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Icon(
                  icon,
                  color: isSelected ? Colors.white : Colors.grey[600],
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),

              // Vehicle details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? AppTheme.primaryColor : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),

              // Fare and selection indicator
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '₹${fare.toInt()}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? AppTheme.primaryColor : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (isSelected)
                    const Icon(
                      Icons.check_circle,
                      color: AppTheme.primaryColor,
                      size: 20,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}