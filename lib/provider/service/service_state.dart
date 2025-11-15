// lib/presentation/bloc/service/service_state.dart
import '../../models/service_model.dart';
import 'package:equatable/equatable.dart';

class ServiceState extends Equatable {
  final ServiceType selectedService;
  final String details;
  final String weight;

  const ServiceState({
    required this.selectedService,
    this.details = '',
    this.weight = '',
  });

  ServiceState copyWith({
    ServiceType? selectedService,
    String? details,
    String? weight,
  }) {
    return ServiceState(
      selectedService: selectedService ?? this.selectedService,
      details: details ?? this.details,
      weight: weight ?? this.weight,
    );
  }

  @override
  List<Object> get props => [selectedService, details, weight];
}
