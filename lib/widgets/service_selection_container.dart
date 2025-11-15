// lib/presentation/widgets/service_selection_container.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/service_model.dart';
import '../provider/service/service_provider.dart';

class ServiceSelectionContainer extends StatelessWidget {
  const ServiceSelectionContainer({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // ✅ Correct provider access
    final service = context.watch<ServiceProvider>();

    return Positioned(
      top: 40,
      left: 16,
      right: 16,
      child: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(5),
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(5),
          ),
          child: Row(
            children: [
              Expanded(
                child: _buildServiceOption(
                  context: context,
                  title: 'Service A',
                  icon: Icons.directions_car,
                  onTap: () => service.selectService(ServiceType.serviceA),
                  isSelected: service.selectedService == ServiceType.serviceA,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _buildServiceOption(
                  context: context,
                  title: 'Service B',
                  icon: Icons.delivery_dining,
                  onTap: () => service.selectService(ServiceType.serviceB),
                  isSelected: service.selectedService == ServiceType.serviceB,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _buildServiceOption(
                  context: context,
                  title: 'Service C',
                  icon: Icons.local_shipping,
                  onTap: () => service.selectService(ServiceType.serviceC),
                  isSelected: service.selectedService == ServiceType.serviceC,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServiceOption({
    required BuildContext context,
    required String title,
    required IconData icon,
    required VoidCallback onTap,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 35,
        width: double.infinity,
        decoration: BoxDecoration(
          color: isSelected ? Colors.black : Colors.white,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: Colors.grey[300]!,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : Colors.black,
              size: 16,
            ),
            const SizedBox(width: 5),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.black,
                fontWeight:
                isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 9,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
