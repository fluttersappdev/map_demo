// lib/presentation/widgets/location_picker_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/map/map_cubit.dart';
import '../cubit/service/service_cubit.dart';
import '../models/address_model.dart';
import '../models/service_model.dart';
import '../repositories/address_repository.dart';
import '../utils/glassmorphism.dart';
import 'custom_button.dart';
import 'custom_text_field.dart';

class LocationPickerDialog extends StatefulWidget {
  const LocationPickerDialog({Key? key}) : super(key: key);

  @override
  State<LocationPickerDialog> createState() => _LocationPickerDialogState();
}

class _LocationPickerDialogState extends State<LocationPickerDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  final TextEditingController _detailsController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final List<AddressModel> _addresses = AddressRepository.getAllAddresses();
  AddressModel? _pickupLocation;
  AddressModel? _destinationLocation;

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
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _detailsController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ServiceCubit, ServiceState>(
      builder: (context, serviceState) {
        return AnimatedBuilder(
          animation: _animation,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(0, (1 - _animation.value) * 100),
              child: Opacity(
                opacity: _animation.value,
                child: Container(
                  height: MediaQuery.of(context).size.height * 0.85,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Handle bar
                      Container(
                        margin: const EdgeInsets.only(top: 12),
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      // Header
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Text(
                              'Select Locations',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      ),
                      // Content
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Pickup location
                              _buildLocationSelector(
                                title: 'Pickup Location',
                                icon: Icons.location_on,
                                color: Colors.green,
                                selectedLocation: _pickupLocation,
                                onLocationSelected: (location) {
                                  setState(() {
                                    _pickupLocation = location;
                                  });
                                  context.read<MapCubit>().setPickupLocation(location);
                                },
                              ),
                              const SizedBox(height: 16),
                              // Destination location
                              _buildLocationSelector(
                                title: 'Destination',
                                icon: Icons.flag,
                                color: Colors.red,
                                selectedLocation: _destinationLocation,
                                onLocationSelected: (location) {
                                  setState(() {
                                    _destinationLocation = location;
                                  });
                                  context.read<MapCubit>().setDestinationLocation(location);
                                },
                              ),
                              const SizedBox(height: 16),
                              // Service B details field
                              if (serviceState.selectedService == ServiceType.serviceB) ...[
                                CustomTextField(
                                  hintText: 'Enter details',
                                  controller: _detailsController,
                                  isMultiline: true,
                                  maxLines: 3,
                                  onChanged: (value) {
                                    context.read<ServiceCubit>().setDetails(value);
                                  },
                                ),
                                const SizedBox(height: 16),
                              ],
                              // Service C weight dropdown
                              if (serviceState.selectedService == ServiceType.serviceC) ...[
                                _buildWeightDropdown(),
                                const SizedBox(height: 16),
                                // Also include details field for Service C
                                CustomTextField(
                                  hintText: 'Enter details',
                                  controller: _detailsController,
                                  isMultiline: true,
                                  maxLines: 3,
                                  onChanged: (value) {
                                    context.read<ServiceCubit>().setDetails(value);
                                  },
                                ),
                                const SizedBox(height: 16),
                              ],
                              // Find button - always visible, but enabled only when both locations are selected
                              CustomButton(
                                text: 'Find Route',
                                backgroundColor: Colors.blue,
                                onPressed: () {
                                  if (_pickupLocation != null && _destinationLocation != null) {
                                    context.read<MapCubit>().drawRoute();
                                    Navigator.of(context).pop();
                                  }
                                },
                                isEnabled: _pickupLocation != null && _destinationLocation != null,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildLocationSelector({
    required String title,
    required IconData icon,
    required Color color,
    required AddressModel? selectedLocation,
    required Function(AddressModel) onLocationSelected,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 8),
        GlassMorphism(
          borderRadius: 12,
          padding: EdgeInsets.zero,
          child: InkWell(
            onTap: () => _showAddressSelectionDialog(
              title: title,
              icon: icon,
              color: color,
              onLocationSelected: onLocationSelected,
            ),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    icon,
                    color: color,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      selectedLocation?.name ?? 'Select $title',
                      style: TextStyle(
                        color: selectedLocation != null
                            ? Colors.black
                            : Colors.grey,
                        fontWeight: selectedLocation != null
                            ? FontWeight.w500
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_drop_down,
                    color: Colors.grey,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (selectedLocation != null)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 16),
            child: Text(
              selectedLocation.address,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildWeightDropdown() {
    final weights = ['< 1kg', '1-5kg', '5-10kg', '10-20kg', '> 20kg'];
    String? selectedWeight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Weight',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 8),
        GlassMorphism(
          borderRadius: 12,
          padding: EdgeInsets.zero,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                hint: const Text('Select weight'),
                value: selectedWeight,
                isExpanded: true,
                icon: Icon(
                  Icons.arrow_drop_down,
                  color: Colors.grey,
                ),
                items: weights.map((String weight) {
                  return DropdownMenuItem<String>(
                    value: weight,
                    child: Text(weight),
                  );
                }).toList(),
                onChanged: (String? value) {
                  setState(() {
                    selectedWeight = value;
                  });
                  if (value != null) {
                    context.read<ServiceCubit>().setWeight(value);
                  }
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showAddressSelectionDialog({
    required String title,
    required IconData icon,
    required Color color,
    required Function(AddressModel) onLocationSelected,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.6,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(icon, color: color),
                  const SizedBox(width: 12),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            // Address list
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _addresses.length,
                itemBuilder: (context, index) {
                  final address = _addresses[index];
                  return ListTile(
                    title: Text(address.name),
                    subtitle: Text(address.address),
                    onTap: () {
                      onLocationSelected(address);
                      Navigator.of(context).pop();
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}