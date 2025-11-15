import 'package:flutter/material.dart';
import '../../models/service_model.dart';

class ServiceProvider extends ChangeNotifier {
  ServiceType _selectedService = ServiceType.serviceA;
  String _details = '';
  String _weight = '';

  // ===== GETTERS =====
  ServiceType get selectedService => _selectedService;
  String get details => _details;
  String get weight => _weight;

  // ===== METHODS (same as Cubit) =====
  void selectService(ServiceType serviceType) {
    _selectedService = serviceType;
    notifyListeners();
  }

  void setDetails(String details) {
    _details = details;
    notifyListeners();
  }

  void setWeight(String weight) {
    _weight = weight;
    notifyListeners();
  }

  void reset() {
    _selectedService = ServiceType.serviceA;
    _details = '';
    _weight = '';
    notifyListeners();
  }
}
