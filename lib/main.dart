import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:map_demo/services/location_service.dart';
import 'package:map_demo/utils/app_constants.dart';
import 'package:map_demo/utils/glassmorphism.dart';
import 'package:map_demo/utils/map_constants.dart';
import 'package:map_demo/widgets/custom_button.dart';
import 'package:map_demo/widgets/floating_service_button.dart';
import 'package:map_demo/widgets/location_picker_dialog.dart';
import 'package:map_demo/widgets/open_location_picker_dialog.dart';
import 'package:map_demo/widgets/toast_notification.dart';

import 'cubit/map/map_cubit.dart';
import 'cubit/service/service_cubit.dart';

void main() {
  runApp(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider(
          create: (context) => LocationService(),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (context) => MapCubit(
              locationService: context.read<LocationService>(),
            ),
          ),
          BlocProvider(
            create: (context) => ServiceCubit(),
          ),
        ],
        child: MaterialApp(
          title: 'Map Demo',
          debugShowCheckedModeBanner: false,
          // Use a consistent theme
          home: const MapPage(),
        ),
      ),
    ),
  );
}


class MapPage extends StatefulWidget {
  const MapPage({Key? key}) : super(key: key);

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  GoogleMapController? _mapController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MapCubit>().initializeMap();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<MapCubit, MapState>(
        listener: (context, state) {
          if (state.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.errorMessage!)),
            );
          }

          // THIS IS THE NEW PART: Listen for the flag and move the camera
          if (state.shouldMoveToCurrentLocation && _mapController != null && state.currentLocation != null) {
            _mapController!.animateCamera(
              CameraUpdate.newLatLngZoom(
                state.currentLocation!,
                MapConstants.defaultZoom,
              ),
            );
            // IMPORTANT: Reset the flag to prevent re-animation on every rebuild
            context.read<MapCubit>().clearMoveToLocationFlag();
          }

          // Update map bounds when route is calculated
          if (state.mapBounds != null && _mapController != null) {
            _mapController!.animateCamera(
              CameraUpdate.newLatLngBounds(state.mapBounds!, 100),
            );
          }
        },
        builder: (context, state) {
          return Stack(
            children: [
              // Map
              GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: state.currentLocation ?? const LatLng(40.7128, -74.0060),
                  zoom: MapConstants.defaultZoom,
                ),
                onMapCreated: (controller) {
                  _mapController = controller;
                  controller.setMapStyle(AppConstants.mapStyle);
                },
                myLocationEnabled: state.isLocationPermissionGranted,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                compassEnabled: false,
                mapToolbarEnabled: false,
                markers: _buildMarkers(state),
                polylines: _buildPolylines(state),
              ),

              // Location permission toast
              if (!state.isLocationPermissionGranted || !state.isLocationServiceEnabled)
                ToastNotification(
                  title: state.isLocationServiceEnabled
                      ? 'Location Permission Required'
                      : 'Location Service Disabled',
                  message: state.isLocationServiceEnabled
                      ? 'Please enable location permission to use this feature'
                      : 'Please enable GPS to use this feature',
                  onActionPressed: state.isLocationServiceEnabled
                      ? () => context.read<MapCubit>().requestLocationPermission()
                      : () => context.read<MapCubit>().enableLocationService(),
                  actionText: state.isLocationServiceEnabled ? 'Settings' : 'Enable',
                ),

              if (state.pickupLocation == null && state.destinationLocation == null)
                const OpenLocationPickerDialog(),
              // Current location button
              Positioned(
                bottom: 16,
                right: 16,
                child: CustomButton(
                  text: '',
                  // Call the NEW method here
                  onPressed: () => context.read<MapCubit>().goToCurrentLocation(),
                  isEnabled: true,
                  width: 50,
                  height: 50,
                  borderRadius: 25,
                  padding: EdgeInsets.zero,
                  backgroundColor: Colors.white,
                  child: Icon(
                    Icons.my_location,
                    color: Colors.blue,
                  ),
                ),
              ),
              // Floating service button
              Expanded(child: FloatingServiceButton()),
              // Location picker dialog trigger


              // Selected locations display
              if (state.pickupLocation != null || state.destinationLocation != null)
                Positioned(
                  bottom: 80,
                  left: 16,
                  right: 80,
                  child: GestureDetector(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (context) => const LocationPickerDialog(),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            spreadRadius: 0,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (state.pickupLocation != null)
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.location_on,
                                        color: Colors.green,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          state.pickupLocation!.name,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                if (state.pickupLocation != null && state.destinationLocation != null)
                                  const SizedBox(height: 4),
                                if (state.destinationLocation != null)
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.flag,
                                        color: Colors.red,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          state.destinationLocation!.name,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => context.read<MapCubit>().clearRoute(),
                            icon: const Icon(Icons.clear),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Set<Marker> _buildMarkers(MapState state) {
    final Set<Marker> markers = {};

    // Current location marker
    if (state.currentLocation != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('current_location'),
          position: state.currentLocation!,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          infoWindow: const InfoWindow(title: 'Current Location'),
        ),
      );
    }

    // Pickup location marker
    if (state.pickupLocation != null) {
      markers.add(
        Marker(
          markerId: MarkerId('pickup_${state.pickupLocation!.id}'),
          position: LatLng(
            state.pickupLocation!.latitude,
            state.pickupLocation!.longitude,
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          infoWindow: InfoWindow(title: state.pickupLocation!.name),
        ),
      );
    }

    // Destination location marker
    if (state.destinationLocation != null) {
      markers.add(
        Marker(
          markerId: MarkerId('destination_${state.destinationLocation!.id}'),
          position: LatLng(
            state.destinationLocation!.latitude,
            state.destinationLocation!.longitude,
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: InfoWindow(title: state.destinationLocation!.name),
        ),
      );
    }

    return markers;
  }

  Set<Polyline> _buildPolylines(MapState state) {
    final Set<Polyline> polylines = {};

    if (state.polylineCoordinates.isNotEmpty) {
      polylines.add(
        Polyline(
          polylineId: const PolylineId('route'),
          color: Colors.blue,
          width: MapConstants.polylineWidth,
          points: state.polylineCoordinates,
        ),
      );
    }

    return polylines;
  }
}