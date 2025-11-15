// lib/presentation/provider/map_provider.dart
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';

import '../../models/address_model.dart';
import '../../utils/app_constants.dart';
import '../../services/location_service.dart';
import 'map_state.dart';

class MapProvider extends ChangeNotifier {
  final LocationService _locationService;
  final PolylinePoints _polylinePoints =
  PolylinePoints(apiKey: AppConstants.googleApiKey);

  MapState _state = const MapState();
  MapState get state => _state;

  MapProvider({required LocationService locationService})
      : _locationService = locationService;

  void _emit(MapState newState) {
    _state = newState;
    notifyListeners();
  }

  // -------------------- INITIALIZE MAP --------------------
  Future<void> initializeMap() async {
    _emit(state.copyWith(isLoading: true));

    try {
      final currentLocation = await _locationService.getCurrentLocation();
      if (currentLocation != null) {
        _emit(state.copyWith(
          currentLocation: currentLocation,
          mapPosition: currentLocation,
          isLoading: false,
        ));
      } else {
        _emit(state.copyWith(
          isLoading: false,
          errorMessage: 'Could not get current location',
        ));
      }
    } catch (e) {
      _emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Error initializing map: $e',
      ));
    }
  }

  // -------------------- PERMISSION CHECK --------------------
  Future<void> checkLocationPermission() async {
    _emit(state.copyWith(isCheckingPermission: true));

    try {
      final isServiceEnabled = await _locationService.isLocationServiceEnabled();
      if (!isServiceEnabled) {
        _emit(state.copyWith(
          isCheckingPermission: false,
          isLocationServiceEnabled: false,
          errorMessage: 'Location service is disabled',
        ));
        return;
      }

      var permission = await _locationService.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await _locationService.requestPermission();
        if (permission == LocationPermission.denied) {
          _emit(state.copyWith(
            isCheckingPermission: false,
            isLocationPermissionGranted: false,
            errorMessage: 'Location permission denied',
          ));
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _emit(state.copyWith(
          isCheckingPermission: false,
          isLocationPermissionGranted: false,
          errorMessage: 'Location permission permanently denied',
        ));
        return;
      }

      final location = await _locationService.getCurrentLocation();

      if (location != null) {
        _emit(state.copyWith(
          isCheckingPermission: false,
          isLocationServiceEnabled: true,
          isLocationPermissionGranted: true,
          currentLocation: location,
          mapPosition: location,
        ));
      } else {
        _emit(state.copyWith(
          isCheckingPermission: false,
          errorMessage: 'Could not get current location',
        ));
      }
    } catch (e) {
      _emit(state.copyWith(
        isCheckingPermission: false,
        errorMessage: 'Error checking location permission: $e',
      ));
    }
  }

  // -------------------- ACTIONS --------------------
  Future<void> enableLocationService() async {
    final result = await _locationService.openLocationSettings();
    if (result) {
      await checkLocationPermission();
    }
  }

  Future<void> requestLocationPermission() async {
    final result = await _locationService.openAppSettings();
    if (result) {
      await checkLocationPermission();
    }
  }

  void setPickupLocation(AddressModel pickup) {
    _emit(state.copyWith(pickupLocation: pickup));
  }

  void setDestinationLocation(AddressModel destination) {
    _emit(state.copyWith(destinationLocation: destination));
  }

  // -------------------- DRAW ROUTE --------------------
  Future<void> drawRoute() async {
    if (state.pickupLocation == null || state.destinationLocation == null) {
      _emit(state.copyWith(errorMessage: 'Please select both pickup and destination'));
      return;
    }

    _emit(state.copyWith(isLoading: true));

    try {
      final pickup = LatLng(
        state.pickupLocation!.latitude,
        state.pickupLocation!.longitude,
      );

      final destination = LatLng(
        state.destinationLocation!.latitude,
        state.destinationLocation!.longitude,
      );

      final request = PolylineRequest(
        origin: PointLatLng(pickup.latitude, pickup.longitude),
        destination: PointLatLng(destination.latitude, destination.longitude),
        mode: TravelMode.driving,
        optimizeWaypoints: false,
      );

      final result = await _polylinePoints.getRouteBetweenCoordinates(request: request);

      if (result.points.isNotEmpty) {
        final coords = result.points
            .map((point) => LatLng(point.latitude, point.longitude))
            .toList();

        _emit(state.copyWith(
          isLoading: false,
          polylineCoordinates: coords,
          mapBounds: _calculateBounds(pickup, destination),
        ));
      } else {
        _emit(state.copyWith(
          isLoading: false,
          errorMessage: 'Could not draw route',
        ));
      }
    } catch (e) {
      _emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Error drawing route: $e',
      ));
    }
  }

  LatLngBounds _calculateBounds(LatLng p1, LatLng p2) {
    return LatLngBounds(
      southwest: LatLng(
        p1.latitude < p2.latitude ? p1.latitude : p2.latitude,
        p1.longitude < p2.longitude ? p1.longitude : p2.longitude,
      ),
      northeast: LatLng(
        p1.latitude > p2.latitude ? p1.latitude : p2.latitude,
        p1.longitude > p2.longitude ? p1.longitude : p2.longitude,
      ),
    );
  }

  // -------------------- CLEAR ROUTE --------------------
  void clearRoute() {
    _emit(MapState(
      isLoading: false,
      isLocationPermissionGranted: state.isLocationPermissionGranted,
      isLocationServiceEnabled: state.isLocationServiceEnabled,
      currentLocation: state.currentLocation,
      errorMessage: null,
      pickupLocation: null,
      destinationLocation: null,
      polylineCoordinates: [],
      mapBounds: null,
    ));
  }

  void clearError() {
    _emit(state.copyWith(errorMessage: null));
  }

  // -------------------- MOVE TO CURRENT LOCATION --------------------
  Future<void> goToCurrentLocation() async {
    final isServiceEnabled = await _locationService.isLocationServiceEnabled();

    if (!isServiceEnabled) {
      _emit(state.copyWith(
          errorMessage: "Location service disabled",
          isLocationServiceEnabled: false));
      return;
    }

    var permission = await _locationService.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await _locationService.requestPermission();
      if (permission == LocationPermission.denied) {
        _emit(state.copyWith(errorMessage: "Permission denied"));
        return;
      }
    }

    final location = await _locationService.getCurrentLocation();
    if (location != null) {
      _emit(state.copyWith(
        currentLocation: location,
        shouldMoveToCurrentLocation: true,
      ));
    } else {
      _emit(state.copyWith(errorMessage: "Unable to fetch location"));
    }
  }

  void clearMoveToLocationFlag() {
    if (state.shouldMoveToCurrentLocation) {
      _emit(state.copyWith(shouldMoveToCurrentLocation: false));
    }
  }
}
