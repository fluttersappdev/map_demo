// main.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:map_demo/provider/map/map_provider.dart';
import 'package:map_demo/provider/map/map_state.dart';
import 'package:map_demo/provider/service/service_provider.dart';
import 'package:provider/provider.dart';

import 'package:map_demo/services/location_service.dart';
import 'package:map_demo/utils/app_constants.dart';
import 'package:map_demo/utils/map_constants.dart';
import 'package:map_demo/widgets/custom_button.dart';
import 'package:map_demo/widgets/service_selection_container.dart';
import 'package:map_demo/widgets/toast_notification.dart';
// your ServiceProvider (ChangeNotifier)

import 'models/address_model.dart';
import 'models/service_model.dart';
import 'repositories/address_repository.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        // LocationService as a normal provider (single instance)
        Provider<LocationService>(create: (_) => LocationService()),

        // MapProvider (converted from MapCubit)
        ChangeNotifierProvider<MapProvider>(
          create: (context) =>
              MapProvider(locationService: context.read<LocationService>()),
        ),

        // ServiceProvider (converted from ServiceCubit)
        ChangeNotifierProvider<ServiceProvider>(
          create: (_) => ServiceProvider(),
        ),
      ],
      child: MaterialApp(
        theme: ThemeData(
          useMaterial3: false,
        ),
        title: 'Map Demo',
        debugShowCheckedModeBanner: false,
        home: const MapPage(),
      ),
    ),
  );
}

class MapPage extends StatefulWidget {
  const MapPage({Key? key}) : super(key: key);

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> with SingleTickerProviderStateMixin {
  GoogleMapController? _mapController;
  late AnimationController _animationController;
  late Animation<double> _animation;

  // Form controllers
  final TextEditingController _detailsController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _pickupController = TextEditingController();
  final TextEditingController _destinationController = TextEditingController();

  // Focus nodes (so we can focus and control behavior)
  final FocusNode _pickupFocus = FocusNode();
  final FocusNode _destinationFocus = FocusNode();

  // State variables
  final List<AddressModel> _addresses = AddressRepository.getAllAddresses();
  AddressModel? _pickupLocation;
  AddressModel? _destinationLocation;
  bool _showPickupAddresses = false;
  bool _showDestinationAddresses = false;

  // Predictions: list of maps with keys 'description' and 'place_id'
  List<Map<String, String>> _pickupPredictions = [];
  List<Map<String, String>> _destinationPredictions = [];

  // Debounce timers
  Timer? _pickupDebounce;
  Timer? _destinationDebounce;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _animation = CurvedAnimation(parent: _animationController, curve: Curves.easeInOut);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // initialize MapProvider (was cubit.initializeMap)
      context.read<MapProvider>().initializeMap();
      _animationController.forward();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _detailsController.dispose();
    _weightController.dispose();
    _pickupController.dispose();
    _destinationController.dispose();
    _pickupFocus.dispose();
    _destinationFocus.dispose();
    _pickupDebounce?.cancel();
    _destinationDebounce?.cancel();
    super.dispose();
  }

  void _clearAllData() {
    setState(() {
      _pickupLocation = null;
      _destinationLocation = null;
      _pickupController.clear();
      _destinationController.clear();
      _detailsController.clear();
      _weightController.clear();
      _showPickupAddresses = false;
      _showDestinationAddresses = false;
      _pickupPredictions.clear();
      _destinationPredictions.clear();
    });
    context.read<MapProvider>().clearRoute();
    context.read<ServiceProvider>().reset();
  }

  // Fetch autocomplete predictions using Places Autocomplete API
  Future<void> _fetchPlacePredictions({
    required String input,
    required bool isPickup,
  }) async {
    if (input.trim().isEmpty) {
      setState(() {
        if (isPickup)
          _pickupPredictions.clear();
        else
          _destinationPredictions.clear();
      });
      return;
    }

    final encoded = Uri.encodeQueryComponent(input);
    final url =
        'https://maps.googleapis.com/maps/api/place/autocomplete/json?input=$encoded&key=${AppConstants.googleApiKey}&components=country:in';

    try {
      final res = await http.get(Uri.parse(url));
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        final status = data['status'] as String?;
        if (status == 'OK' || status == 'ZERO_RESULTS') {
          final predictions = (data['predictions'] as List<dynamic>)
              .map<Map<String, String>>((p) => {
            'description': p['description'] as String? ?? '',
            'place_id': p['place_id'] as String? ?? '',
          })
              .toList();

          setState(() {
            if (isPickup) {
              _pickupPredictions = predictions;
            } else {
              _destinationPredictions = predictions;
            }
          });
        } else {
          setState(() {
            if (isPickup)
              _pickupPredictions.clear();
            else
              _destinationPredictions.clear();
          });
        }
      } else {
        setState(() {
          if (isPickup)
            _pickupPredictions.clear();
          else
            _destinationPredictions.clear();
        });
      }
    } catch (e) {
      setState(() {
        if (isPickup)
          _pickupPredictions.clear();
        else
          _destinationPredictions.clear();
      });
    }
  }

  // Get place details to obtain lat & lng (Place Details API)
  Future<AddressModel?> _getPlaceDetails(String placeId) async {
    if (placeId.isEmpty) return null;

    final url =
        'https://maps.googleapis.com/maps/api/place/details/json?place_id=$placeId&fields=name,formatted_address,geometry&key=${AppConstants.googleApiKey}';

    try {
      final res = await http.get(Uri.parse(url));
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if ((data['status'] as String?) == 'OK') {
          final result = data['result'];
          final name = result['name'] as String? ?? '';
          final address = result['formatted_address'] as String? ?? '';
          final location = result['geometry']?['location'];
          final lat = (location != null && location['lat'] != null)
              ? (location['lat'] as num).toDouble()
              : 0.0;
          final lng = (location != null && location['lng'] != null)
              ? (location['lng'] as num).toDouble()
              : 0.0;

          return AddressModel(
            id: placeId,
            name: name.isNotEmpty ? name : address,
            address: address,
            latitude: lat,
            longitude: lng,
          );
        }
      }
    } catch (e) {
      // ignore
    }
    return null;
  }

  // Called when user types into pickup field
  void _onPickupTextChanged(String value) {
    _pickupDebounce?.cancel();
    _pickupDebounce = Timer(const Duration(milliseconds: 500), () {
      _fetchPlacePredictions(input: value, isPickup: true);
      if (value.trim().isNotEmpty) {
        setState(() {
          _showPickupAddresses = true;
          _showDestinationAddresses = false;
        });
      } else {
        setState(() {
          _showPickupAddresses = false;
        });
      }
    });
  }

  // Called when user types into destination field
  void _onDestinationTextChanged(String value) {
    _destinationDebounce?.cancel();
    _destinationDebounce = Timer(const Duration(milliseconds: 500), () {
      _fetchPlacePredictions(input: value, isPickup: false);
      if (value.trim().isNotEmpty) {
        setState(() {
          _showDestinationAddresses = true;
          _showPickupAddresses = false;
        });
      } else {
        setState(() {
          _showDestinationAddresses = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Access providers
    final mapProv = context.watch<MapProvider>();
    final MapState state = mapProv.state;
    final serviceProv = context.watch<ServiceProvider>();

    // Side-effects (like BlocListener)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // errors -> snackbar
      if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.errorMessage!)));
        mapProv.clearError();
      }

      // Move to current location once when flag set
      if (state.shouldMoveToCurrentLocation && _mapController != null && state.currentLocation != null) {
        _mapController!.animateCamera(
          CameraUpdate.newLatLngZoom(state.currentLocation!, MapConstants.defaultZoom),
        );
        // reset flag
        mapProv.clearMoveToLocationFlag();
      }

      // Update map bounds when route is calculated
      if (state.mapBounds != null && _mapController != null) {
        _mapController!.animateCamera(CameraUpdate.newLatLngBounds(state.mapBounds!, 100));
      }
    });

    return Scaffold(
      body: Stack(
        children: [
          // Map
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: state.currentLocation ?? const LatLng(40.7128, -74.0060),
              zoom: MapConstants.defaultZoom,
            ),
            onMapCreated: (controller) {
              _mapController = controller;
            },
            myLocationEnabled: state.isLocationPermissionGranted,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: false,
            mapToolbarEnabled: false,
            markers: _buildMarkers(state),
            mapType: MapType.terrain,
            polylines: _buildPolylines(state),
          ),

          // Location permission toast
          if (!state.isLocationPermissionGranted || !state.isLocationServiceEnabled)
            ToastNotification(
              title: state.isLocationServiceEnabled ? 'Location Permission Required' : 'Location Service Disabled',
              message: state.isLocationServiceEnabled
                  ? 'Please enable location permission to use this feature'
                  : 'Please enable GPS to use this feature',
              onActionPressed: state.isLocationServiceEnabled
                  ? () => context.read<MapProvider>().requestLocationPermission()
                  : () => context.read<MapProvider>().enableLocationService(),
              actionText: state.isLocationServiceEnabled ? 'Settings' : 'Enable',
            ),

          // Service selection container
          const ServiceSelectionContainer(),

          // Current location button - positioned above the bottom sheet
          Consumer<ServiceProvider>(
            builder: (context, sp, _) {
              // Adjust bottom offset using selectedService
              final bottomOffset = MediaQuery.of(context).size.height * 0.45 +
                  (sp.selectedService == ServiceType.serviceA ? 0 : sp.selectedService == ServiceType.serviceB ? 20 : 90);

              return Positioned(
                bottom: bottomOffset,
                right: 16,
                child: CustomButton(
                  text: '',
                  onPressed: () {
                    _clearAllData();
                    context.read<MapProvider>().goToCurrentLocation();
                  },
                  isEnabled: true,
                  width: 50,
                  height: 50,
                  borderRadius: 25,
                  padding: EdgeInsets.zero,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.my_location, color: Colors.blue),
                ),
              );
            },
          ),

          // Compact location picker at the bottom
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, (1 - _animation.value) * 100),
                  child: Opacity(
                    opacity: _animation.value,
                    child: Consumer<ServiceProvider>(
                      builder: (context, serviceState, _) {
                        return Container(
                          height: MediaQuery.of(context).size.height *
                              (serviceState.selectedService == ServiceType.serviceA
                                  ? 0.32
                                  : serviceState.selectedService == ServiceType.serviceB
                                  ? 0.45
                                  : 0.55), // Dynamic height

                          decoration: const BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(24),
                              topRight: Radius.circular(24),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black12,
                                blurRadius: 10,
                                spreadRadius: 0,
                                offset: Offset(0, -5),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              // Handle bar
                              Container(
                                margin: const EdgeInsets.only(top: 12),
                                width: 40,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: Colors.grey[300],
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),

                              // Header
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Center(
                                        child: Text(
                                          'Select Locations',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Location selectors
                              Expanded(
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  child: Column(
                                    children: [
                                      // Pickup
                                      _buildCompactLocationInput(
                                        context: context,
                                        title: 'Pickup',
                                        icon: Icons.location_on,
                                        color: Colors.green,
                                        controller: _pickupController,
                                        predictions: _pickupPredictions,
                                        onLocationSelected: (location) {
                                          setState(() {
                                            _pickupLocation = location;
                                            _pickupPredictions.clear();
                                            _showPickupAddresses = false;
                                          });
                                          context.read<MapProvider>().setPickupLocation(location);
                                        },
                                        onToggleAddresses: () {
                                          setState(() {
                                            _showPickupAddresses = !_showPickupAddresses;
                                            _showDestinationAddresses = false;
                                          });
                                          if (_showPickupAddresses) {
                                            _pickupFocus.requestFocus();
                                          } else {
                                            _pickupFocus.unfocus();
                                          }
                                        },
                                      ),

                                      const SizedBox(height: 12),

                                      // Destination
                                      _buildCompactLocationInput(
                                        context: context,
                                        title: 'Destination',
                                        icon: Icons.flag,
                                        color: Colors.red,
                                        controller: _destinationController,
                                        predictions: _destinationPredictions,
                                        onLocationSelected: (location) {
                                          setState(() {
                                            _destinationLocation = location;
                                            _destinationPredictions.clear();
                                            _showDestinationAddresses = false;
                                          });
                                          context.read<MapProvider>().setDestinationLocation(location);
                                        },
                                        onToggleAddresses: () {
                                          setState(() {
                                            _showDestinationAddresses = !_showDestinationAddresses;
                                            _showPickupAddresses = false;
                                          });
                                          if (_showDestinationAddresses) {
                                            _destinationFocus.requestFocus();
                                          } else {
                                            _destinationFocus.unfocus();
                                          }
                                        },
                                      ),

                                      const SizedBox(height: 16),

                                      // Service-specific fields
                                      Consumer<ServiceProvider>(
                                        builder: (context, sprov, _) {
                                          return Column(
                                            children: [
                                              if (sprov.selectedService == ServiceType.serviceB) ...[
                                                _buildDetailsField(),
                                                const SizedBox(height: 16),
                                              ],
                                              if (sprov.selectedService == ServiceType.serviceC) ...[
                                                _buildWeightDropdown(),
                                                const SizedBox(height: 16),
                                                _buildDetailsField(),
                                                const SizedBox(height: 16),
                                              ],
                                            ],
                                          );
                                        },
                                      ),

                                      // Find button — FULL WIDTH
                                      SizedBox(
                                        width: double.infinity,
                                        child: CustomButton(
                                          text: 'Find Driver',
                                          backgroundColor: Colors.black,
                                          onPressed: () {
                                            if (_pickupLocation != null && _destinationLocation != null) {
                                              context.read<MapProvider>().drawRoute();
                                            }
                                          },
                                          isEnabled: _pickupLocation != null && _destinationLocation != null,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactLocationInput({
    required BuildContext context,
    required String title,
    required IconData icon,
    required Color color,
    required TextEditingController controller,
    required List<Map<String, String>> predictions,
    required Function(AddressModel) onLocationSelected,
    required VoidCallback onToggleAddresses,
  }) {
    final bool hasPredictions = (predictions.isNotEmpty);
    final bool isPickup = title.toLowerCase().contains('pickup');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Boxed textfield area (Option A)
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onToggleAddresses,
          child: Theme(
            data: Theme.of(context).copyWith(
              inputDecorationTheme: InputDecorationTheme(
                filled: true,
                fillColor: Colors.grey.shade50,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: BorderSide(color: Colors.grey.shade300, width: 1.0),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: BorderSide(color: Colors.grey.shade500, width: 1.4),
                ),
              ),
            ),
            child: Stack(
              alignment: Alignment.centerRight,
              children: [
                TextField(
                  controller: controller,
                  focusNode: isPickup ? _pickupFocus : _destinationFocus,
                  style: const TextStyle(fontSize: 16, color: Colors.black),
                  decoration: InputDecoration(
                    prefixIcon: Icon(icon, color: color, size: 20),
                    hintText: 'Enter $title location',
                    hintStyle: TextStyle(color: Colors.grey[500]),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.only(left: 0, top: 0, bottom: 0, right: 40),
                  ),
                  onChanged: (val) {
                    if (isPickup)
                      _onPickupTextChanged(val);
                    else
                      _onDestinationTextChanged(val);
                  },
                  onTap: () {
                    onToggleAddresses();
                    final text = controller.text;
                    if (text.trim().isNotEmpty) {
                      _fetchPlacePredictions(input: text, isPickup: isPickup);
                    }
                  },
                ),

                Positioned(
                  right: 4,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (controller.text.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              controller.clear();
                              if (isPickup) {
                                _pickupPredictions.clear();
                                _showPickupAddresses = false;
                              } else {
                                _destinationPredictions.clear();
                                _showDestinationAddresses = false;
                              }
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                            child: Icon(Icons.clear, size: 20, color: Colors.grey[600]),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Predictions list
        if ((isPickup && _showPickupAddresses && _pickupPredictions.isNotEmpty) ||
            (!isPickup && _showDestinationAddresses && _destinationPredictions.isNotEmpty))
          Container(
            margin: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240), // allows scrolling when many items
              child: ListView.separated(
                shrinkWrap: true,
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.zero,
                itemCount: predictions.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final p = predictions[index];
                  final desc = p['description'] ?? '';
                  final placeId = p['place_id'] ?? '';

                  return ListTile(
                    dense: true,
                    leading: Icon(Icons.location_on, color: Colors.grey[600], size: 18),
                    title: Text(desc, style: const TextStyle(fontSize: 14)),
                    onTap: () async {
                      // fill text, hide suggestions, fetch details
                      controller.text = desc;
                      FocusScope.of(context).unfocus();
                      setState(() {
                        if (isPickup) {
                          _showPickupAddresses = false;
                          _pickupPredictions.clear();
                        } else {
                          _showDestinationAddresses = false;
                          _destinationPredictions.clear();
                        }
                      });

                      // Get lat/lng via Place Details API
                      final details = await _getPlaceDetails(placeId);
                      if (details != null) {
                        onLocationSelected(details);
                      } else {
                        // Fallback: create basic AddressModel with empty lat/lng
                        final fallback = AddressModel(
                          id: placeId,
                          name: desc,
                          address: desc,
                          latitude: 0,
                          longitude: 0,
                        );
                        onLocationSelected(fallback);
                      }
                    },
                  );
                },
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDetailsField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Details',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextField(
            controller: _detailsController,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'Enter details',
              border: InputBorder.none,
              contentPadding: EdgeInsets.all(12),
            ),
            onChanged: (value) {
              context.read<ServiceProvider>().setDetails(value);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildWeightDropdown() {
    final weights = ['< 1kg', '1-5kg', '5-10kg', '10-20kg', '> 20kg'];
    String? selectedWeight = context.watch<ServiceProvider>().weight.isEmpty ? null : context.watch<ServiceProvider>().weight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Weight',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              hint: const Text('Select weight'),
              value: selectedWeight,
              isExpanded: true,
              icon: Icon(Icons.arrow_drop_down, color: Colors.grey[600]),
              items: weights.map((String weight) {
                return DropdownMenuItem<String>(
                  value: weight,
                  child: Text(weight),
                );
              }).toList(),
              onChanged: (String? value) {
                if (value != null) {
                  context.read<ServiceProvider>().setWeight(value);
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Set<Marker> _buildMarkers(MapState state) {
    final Set<Marker> markers = {};

    // Current location marker - only show when polyline is not displayed
    if (state.currentLocation != null && state.polylineCoordinates.isEmpty) {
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
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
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
