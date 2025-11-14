// lib/services/location_service.dart
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:location/location.dart';

import '../utils/location_utils.dart';

class LocationService {
  Future<LatLng?> getCurrentLocation() async {
    try {
      final position = await LocationUtils.getCurrentLocation();
      if (position != null) {
        return LatLng(position.latitude, position.longitude);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<bool> isLocationServiceEnabled() async {
    return await LocationUtils.isLocationServiceEnabled();
  }

  Future<LocationPermission> checkPermission() async {
    return await LocationUtils.checkPermission();
  }

  Future<LocationPermission> requestPermission() async {
    return await LocationUtils.requestPermission();
  }

  Future<bool> openLocationSettings() async {
    return await LocationUtils.openLocationSettings();
  }

  Future<bool> openAppSettings() async {
    return await LocationUtils.openAppSettings();
  }
}