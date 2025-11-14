// lib/presentation/bloc/map/map_state.dart
part of 'map_cubit.dart';

class MapState extends Equatable {
  final bool isLoading;
  final bool isCheckingPermission;
  final bool isLocationServiceEnabled;
  final bool isLocationPermissionGranted;
  final LatLng? currentLocation;
  final LatLng? mapPosition;
  final AddressModel? pickupLocation;
  final AddressModel? destinationLocation;
  final List<LatLng> polylineCoordinates;
  final LatLngBounds? mapBounds;
  final String? errorMessage;
  final bool shouldMoveToCurrentLocation; // Add this new property

  const MapState({
    this.isLoading = false,
    this.isCheckingPermission = false,
    this.isLocationServiceEnabled = true,
    this.isLocationPermissionGranted = true,
    this.currentLocation,
    this.mapPosition,
    this.pickupLocation,
    this.destinationLocation,
    this.polylineCoordinates = const [],
    this.mapBounds,
    this.errorMessage,
    this.shouldMoveToCurrentLocation = false, // Add this with a default value

  });

  MapState copyWith({
    bool? isLoading,
    bool? isCheckingPermission,
    bool? isLocationServiceEnabled,
    bool? isLocationPermissionGranted,
    LatLng? currentLocation,
    LatLng? mapPosition,
    AddressModel? pickupLocation,
    AddressModel? destinationLocation,
    List<LatLng>? polylineCoordinates,
    LatLngBounds? mapBounds,
    String? errorMessage,
    bool? shouldMoveToCurrentLocation,
  }) {
    return MapState(
      isLoading: isLoading ?? this.isLoading,
      isCheckingPermission: isCheckingPermission ?? this.isCheckingPermission,
      isLocationServiceEnabled: isLocationServiceEnabled ?? this.isLocationServiceEnabled,
      isLocationPermissionGranted: isLocationPermissionGranted ?? this.isLocationPermissionGranted,
      currentLocation: currentLocation ?? this.currentLocation,
      mapPosition: mapPosition ?? this.mapPosition,
      pickupLocation: pickupLocation ?? this.pickupLocation,
      destinationLocation: destinationLocation ?? this.destinationLocation,
      polylineCoordinates: polylineCoordinates ?? this.polylineCoordinates,
      mapBounds: mapBounds ?? this.mapBounds,
      errorMessage: errorMessage,
      shouldMoveToCurrentLocation: shouldMoveToCurrentLocation ?? this.shouldMoveToCurrentLocation,
    );
  }

  @override
  List<Object?> get props => [
    isLoading,
    isCheckingPermission,
    isLocationServiceEnabled,
    isLocationPermissionGranted,
    currentLocation,
    mapPosition,
    pickupLocation,
    destinationLocation,
    polylineCoordinates,
    mapBounds,
    errorMessage,
    shouldMoveToCurrentLocation, // Add this to props
  ];
}