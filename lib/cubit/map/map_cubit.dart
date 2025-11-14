// lib/presentation/bloc/map/map_cubit.dart
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:map_demo/services/location_service.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';

import '../../models/address_model.dart';
import '../../utils/app_constants.dart';

part 'map_state.dart';

class MapCubit extends Cubit<MapState> {
  final LocationService _locationService;
  final PolylinePoints _polylinePoints = PolylinePoints(apiKey: AppConstants.googleApiKey);

  MapCubit({required LocationService locationService})
      : _locationService = locationService,
        super(const MapState());

  Future<void> initializeMap() async {
    emit(state.copyWith(isLoading: true));

    try {
      final currentLocation = await _locationService.getCurrentLocation();
      if (currentLocation != null) {
        emit(state.copyWith(
          currentLocation: currentLocation,
          mapPosition: currentLocation,
          isLoading: false,
        ));
      } else {
        emit(state.copyWith(
          isLoading: false,
          errorMessage: 'Could not get current location',
        ));
      }
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Error initializing map: $e',
      ));
    }
  }

  Future<void> checkLocationPermission() async {
    emit(state.copyWith(isCheckingPermission: true));

    try {
      final isServiceEnabled = await _locationService.isLocationServiceEnabled();
      if (!isServiceEnabled) {
        emit(state.copyWith(
          isCheckingPermission: false,
          isLocationServiceEnabled: false,
          errorMessage: 'Location service is disabled',
        ));
        return;
      }

      final permission = await _locationService.checkPermission();
      if (permission == LocationPermission.denied) {
        final requestResult = await _locationService.requestPermission();
        if (requestResult == LocationPermission.denied) {
          emit(state.copyWith(
            isCheckingPermission: false,
            isLocationPermissionGranted: false,
            errorMessage: 'Location permission denied',
          ));
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        emit(state.copyWith(
          isCheckingPermission: false,
          isLocationPermissionGranted: false,
          errorMessage: 'Location permission permanently denied',
        ));
        return;
      }

      final location = await _locationService.getCurrentLocation();
      if (location != null) {
        emit(state.copyWith(
          isCheckingPermission: false,
          isLocationServiceEnabled: true,
          isLocationPermissionGranted: true,
          currentLocation: location,
          mapPosition: location,
        ));
        print("getlocation---->"+location.latitude.toString());
      } else {
        emit(state.copyWith(
          isCheckingPermission: false,
          errorMessage: 'Could not get current location',
        ));

        print("getlocation---->nottt");
      }
    } catch (e) {
      emit(state.copyWith(
        isCheckingPermission: false,
        errorMessage: 'Error checking location permission: $e',
      ));
    }
  }

  Future<void> enableLocationService() async {
    try {
      final result = await _locationService.openLocationSettings();
      if (result) {
        await checkLocationPermission();
      }
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Error enabling location service: $e'));
    }
  }

  Future<void> requestLocationPermission() async {
    try {
      final result = await _locationService.openAppSettings();
      if (result) {
        await checkLocationPermission();
      }
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Error requesting location permission: $e'));
    }
  }

  void setPickupLocation(AddressModel pickupLocation) {
    emit(state.copyWith(pickupLocation: pickupLocation));
  }

  void setDestinationLocation(AddressModel destinationLocation) {
    emit(state.copyWith(destinationLocation: destinationLocation));
  }

  Future<void> drawRoute() async {
    if (state.pickupLocation == null || state.destinationLocation == null) {
      emit(state.copyWith(errorMessage: 'Please select both pickup and destination'));
      return;
    }

    emit(state.copyWith(isLoading: true));

    try {
      final pickupLatLng = LatLng(
        state.pickupLocation!.latitude,
        state.pickupLocation!.longitude,
      );
      final destinationLatLng = LatLng(
        state.destinationLocation!.latitude,
        state.destinationLocation!.longitude,
      );

      // Create a PolylineRequest object
      final request = PolylineRequest(
        origin: PointLatLng(pickupLatLng.latitude, pickupLatLng.longitude),
        destination: PointLatLng(destinationLatLng.latitude, destinationLatLng.longitude),
        mode: TravelMode.driving,
        optimizeWaypoints: false,
      );

      final result = await _polylinePoints.getRouteBetweenCoordinates(
        request: request,
      );

      if (result.points.isNotEmpty) {
        final polylineCoordinates = result.points
            .map((point) => LatLng(point.latitude, point.longitude))
            .toList();

        final bounds = _calculateBounds(pickupLatLng, destinationLatLng);

        emit(state.copyWith(
          isLoading: false,
          polylineCoordinates: polylineCoordinates,
          mapBounds: bounds,
        ));
      } else {
        emit(state.copyWith(
          isLoading: false,
          errorMessage: 'Could not draw route',
        ));
      }
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Error drawing route: $e',
      ));
    }
  }

  LatLngBounds _calculateBounds(LatLng southwest, LatLng northeast) {
    return LatLngBounds(
      southwest: LatLng(
        southwest.latitude < northeast.latitude ? southwest.latitude : northeast.latitude,
        southwest.longitude < northeast.longitude ? southwest.longitude : northeast.longitude,
      ),
      northeast: LatLng(
        southwest.latitude > northeast.latitude ? southwest.latitude : northeast.latitude,
        southwest.longitude > northeast.longitude ? southwest.longitude : northeast.longitude,
      ),
    );
  }

  void clearRoute() {
    emit(MapState(
      // Keep these properties as they are in the current state
      isLoading: false,
      isLocationPermissionGranted: state.isLocationPermissionGranted,
      isLocationServiceEnabled: state.isLocationServiceEnabled,
      currentLocation: state.currentLocation,
      errorMessage: null, // Clear any error message

      // Explicitly set these to null/empty to clear the route
      pickupLocation: null, // This will definitely be null
      destinationLocation: null, // This will definitely be null
      polylineCoordinates: [], // This will definitely be empty
      mapBounds: null, // This will definitely be null
    ));

    /*emit(state.copyWith(
      pickupLocation: null,
      destinationLocation: null,
      polylineCoordinates: [],
      mapBounds: null,
    ));*/
  }

  void clearError() {
    emit(state.copyWith(errorMessage: null));
  }

  // Add this new method
  Future<void> goToCurrentLocation() async {
    // First, ensure we have permission
    final isServiceEnabled = await _locationService.isLocationServiceEnabled();
    if (!isServiceEnabled) {
      emit(state.copyWith(
        isLocationServiceEnabled: false,
        errorMessage: 'Location service is disabled. Please enable GPS.',
      ));
      return;
    }

    final permission = await _locationService.checkPermission();
    if (permission == LocationPermission.denied) {
      final requestResult = await _locationService.requestPermission();
      if (requestResult == LocationPermission.denied) {
        emit(state.copyWith(
          isLocationPermissionGranted: false,
          errorMessage: 'Location permission denied.',
        ));
        return;
      }
    }

    // If we have permission, get the location and trigger the move
    final location = await _locationService.getCurrentLocation();
    if (location != null) {
      emit(state.copyWith(
        currentLocation: location,
        isLocationPermissionGranted: true,
        isLocationServiceEnabled: true,
        shouldMoveToCurrentLocation: true, // Set the flag to true
      ));
      print("getlocation");
    } else {
      emit(state.copyWith(errorMessage: 'Could not get current location.'));
    }
  }

  // Add this method to reset the flag after the UI has moved
  void clearMoveToLocationFlag() {
    if (state.shouldMoveToCurrentLocation) {
      emit(state.copyWith(shouldMoveToCurrentLocation: false));
    }
  }

}