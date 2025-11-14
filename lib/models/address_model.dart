// lib/data/models/address_model.dart
class AddressModel {
  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;

  AddressModel({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is AddressModel &&
              runtimeType == other.runtimeType &&
              id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'AddressModel{id: $id, name: $name, address: $address, latitude: $latitude, longitude: $longitude}';
  }
}