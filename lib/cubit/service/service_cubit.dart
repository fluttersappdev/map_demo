// lib/presentation/bloc/service/service_cubit.dart
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../models/service_model.dart';

part 'service_state.dart';

class ServiceCubit extends Cubit<ServiceState> {
  ServiceCubit() : super(const ServiceState(selectedService: ServiceType.serviceA));

  void selectService(ServiceType serviceType) {
    emit(state.copyWith(selectedService: serviceType));
  }

  void setDetails(String details) {
    emit(state.copyWith(details: details));
  }

  void setWeight(String weight) {
    emit(state.copyWith(weight: weight));
  }

  void reset() {
    emit(const ServiceState(selectedService: ServiceType.serviceA));
  }
}