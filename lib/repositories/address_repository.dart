// lib/data/repositories/address_repository.dart
import '../models/address_model.dart';

class AddressRepository {
  static final List<AddressModel> _dummyAddresses = [
    AddressModel(
      id: '1',
      name: 'Dhoraji Bus Stand',
      address: 'Station Road, Dhoraji, Gujarat 360410, India',
      latitude: 21.7346,
      longitude: 70.4479,
    ),
    AddressModel(
      id: '2',
      name: 'Shri Swaminarayan Temple',
      address: 'Temple Road, Dhoraji, Gujarat 360410, India',
      latitude: 21.7355,
      longitude: 70.4492,
    ),
    AddressModel(
      id: '3',
      name: 'Dhoraji Main Market',
      address: 'Market Chowk, Dhoraji, Gujarat 360410, India',
      latitude: 21.7348,
      longitude: 70.4485,
    ),
    AddressModel(
      id: '4',
      name: 'J. V. M. Medical College',
      address: 'Jetpur Road, Dhoraji, Gujarat 360410, India',
      latitude: 21.7401,
      longitude: 70.4532,
    ),
    AddressModel(
      id: '5',
      name: 'Civil Hospital, Dhoraji',
      address: 'Hospital Road, Near Gandhi Chowk, Dhoraji, Gujarat 360410, India',
      latitude: 21.7368,
      longitude: 70.4510,
    ),
    AddressModel(
      id: '6',
      name: 'Kalawad Road Crossing',
      address: 'Kalawad Highway, Dhoraji, Gujarat 360410, India',
      latitude: 21.7400,
      longitude: 70.4400,
    ),
    AddressModel(
      id: '7',
      name: 'Bilkha Road',
      address: 'Bilkha Road, Dhoraji, Gujarat 360410, India',
      latitude: 21.7500,
      longitude: 70.4600,
    ),
    AddressModel(
      id: '8',
      name: 'Rajkot Highway Junction',
      address: 'NH 8B, Rajkot Highway, Dhoraji, Gujarat 360410, India',
      latitude: 21.7200,
      longitude: 70.4300,
    ),
    AddressModel(
      id: '9',
      name: 'Shri Saurashtra Kutch Vidhyapith',
      address: 'Vidhyapith Road, Dhoraji, Gujarat 360410, India',
      latitude: 21.7380,
      longitude: 70.4525,
    ),
    AddressModel(
      id: '10',
      name: 'Gandhi Chowk',
      address: 'Gandhi Chowk, Dhoraji, Gujarat 360410, India',
      latitude: 21.7335,
      longitude: 70.4475,
    ),
  ];

  static List<AddressModel> getAllAddresses() {
    return List.from(_dummyAddresses);
  }

  static AddressModel? getAddressById(String id) {
    try {
      return _dummyAddresses.firstWhere((address) => address.id == id);
    } catch (e) {
      return null;
    }
  }
}