// lib/data/models/service_model.dart
enum ServiceType {
  serviceA,
  serviceB,
  serviceC,
}

class ServiceModel {
  final ServiceType type;
  final String name;
  final String description;

  ServiceModel({
    required this.type,
    required this.name,
    required this.description,
  });
}