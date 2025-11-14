// lib/presentation/widgets/floating_service_button.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/service/service_cubit.dart';
import '../models/service_model.dart';
import '../utils/glassmorphism.dart';

class FloatingServiceButton extends StatefulWidget {
  const FloatingServiceButton({Key? key}) : super(key: key);

  @override
  State<FloatingServiceButton> createState() => _FloatingServiceButtonState();
}

class _FloatingServiceButtonState extends State<FloatingServiceButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _toggleExpanded() {
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ServiceCubit, ServiceState>(
      builder: (context, serviceState) {
        return Stack(
          alignment: Alignment.bottomRight,
          children: [
            // Service options
            if (_isExpanded) ...[
              _buildServiceOption(
                title: 'Service C',
                icon: Icons.local_shipping,
                color: Colors.purple,
                top: 180,
                onTap: () {
                  context.read<ServiceCubit>().selectService(ServiceType.serviceC);
                  _toggleExpanded();
                },
                isSelected: serviceState.selectedService == ServiceType.serviceC,
              ),
              _buildServiceOption(
                title: 'Service B',
                icon: Icons.delivery_dining,
                color: Colors.green,
                top: 120,
                onTap: () {
                  context.read<ServiceCubit>().selectService(ServiceType.serviceB);
                  _toggleExpanded();
                },
                isSelected: serviceState.selectedService == ServiceType.serviceB,
              ),
              _buildServiceOption(
                title: 'Service A',
                icon: Icons.directions_car,
                color: Colors.blue,
                top: 60,
                onTap: () {
                  context.read<ServiceCubit>().selectService(ServiceType.serviceA);
                  _toggleExpanded();
                },
                isSelected: serviceState.selectedService == ServiceType.serviceA,
              ),
            ],
            // Main floating button
            Positioned(
              bottom: 80,
              right: 16,
              child: GestureDetector(
                onTap: _toggleExpanded,
                child: AnimatedBuilder(
                  animation: _animation,
                  builder: (context, child) {
                    return Transform.rotate(
                      angle: _animation.value * 0.75,
                      child: GlassMorphism(
                        borderRadius: 30,
                        padding: const EdgeInsets.all(16),
                        child: Icon(
                          _isExpanded ? Icons.close : Icons.menu,
                          color: Colors.blue,
                          size: 24,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildServiceOption({
    required String title,
    required IconData icon,
    required Color color,
    required double top,
    required VoidCallback onTap,
    bool isSelected = false,
  }) {
    return Positioned(
      bottom: top,
      right: 16,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          return Transform.scale(
            scale: _animation.value,
            child: Opacity(
              opacity: _animation.value,
              child: GlassMorphism(
                borderRadius: 20,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(20),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        color: isSelected ? color : Colors.blue,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        title,
                        style: TextStyle(
                          color: isSelected ? color : Colors.grey,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}