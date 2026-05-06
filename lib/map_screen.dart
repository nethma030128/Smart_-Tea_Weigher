import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => MapScreenState();
}

class MapScreenState extends State<MapScreen> {
  final Completer<GoogleMapController> _controller = Completer();
  final DatabaseReference _latestReadingRef = FirebaseDatabase.instance.ref('/latest_reading');
  final DatabaseReference _workersRef = FirebaseDatabase.instance.ref('/workers');
  Position? _devicePosition;
  bool _deviceLocationFailed = false;

  static const CameraPosition _defaultLocation = CameraPosition(
    target: LatLng(6.9271, 79.8612), // Default to Colombo, Sri Lanka
    zoom: 14.0,
  );

  @override
  void initState() {
    super.initState();
    _fetchDeviceLocation();
  }

  Future<void> _fetchDeviceLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => _deviceLocationFailed = true);
        return;
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        setState(() => _deviceLocationFailed = true);
        return;
      }
      final position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      setState(() => _devicePosition = position);
    } catch (_) {
      setState(() => _deviceLocationFailed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    // On web, the Google Maps JS API must be added to web/index.html.
    // If it's not present the JS runtime throws "cannot read properties of undefined (reading 'maps')".
    // To avoid a hard crash in web debug, show an instructional placeholder instead.
    if (kIsWeb) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Card(
            color: Colors.red.shade800,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Google Maps not available on Web',
                    style: TextStyle(
                      color: Colors.yellow.shade200,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'To enable maps on Flutter Web, add the Google Maps JavaScript API script with your API key to `web/index.html`.',
                  ),
                  const SizedBox(height: 8),
                  const SelectableText(
                    "Add this inside the <head> tag in web/index.html:\n\n<script src=\"https://maps.googleapis.com/maps/api/js?key=YOUR_API_KEY&libraries=places\"></script>\n",
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Or use an alternative map plugin that supports web without the Google API (e.g. flutter_map + OpenStreetMap).',
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    // Combine latest reading and workers in nested StreamBuilders.
    return StreamBuilder(
      stream: _latestReadingRef.onValue,
      builder: (context, AsyncSnapshot<DatabaseEvent> latestSnap) {
        return StreamBuilder(
          stream: _workersRef.onValue,
          builder: (context, AsyncSnapshot<DatabaseEvent> workersSnap) {
            // Loading state if either stream pending.
            if (latestSnap.connectionState == ConnectionState.waiting || workersSnap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            LatLng latestPosition = const LatLng(6.9271, 79.8612);
            String latestFarmer = 'Unknown';
            if (latestSnap.hasData && latestSnap.data!.snapshot.value != null) {
              final latestData = latestSnap.data!.snapshot.value as Map<dynamic, dynamic>;
              final gpsData = latestData['gps_location'] as Map<dynamic, dynamic>?;
              if (gpsData != null) {
                final lat = (gpsData['latitude'] as num?)?.toDouble();
                final lon = (gpsData['longitude'] as num?)?.toDouble();
                if (lat != null && lon != null) {
                  latestPosition = LatLng(lat, lon);
                }
              }
              latestFarmer = (latestData['farmer_id'] ?? 'Unknown').toString();
            }

            // Build worker markers
            final Set<Marker> markers = {};
            if (workersSnap.hasData && workersSnap.data!.snapshot.value != null) {
              final workersData = workersSnap.data!.snapshot.value as Map<dynamic, dynamic>;
              workersData.forEach((id, value) {
                if (value is Map) {
                  // Support both new nested and old flat structure.
                  num? latNum;
                  num? lonNum;
                  if (value['home_gps_location'] is Map) {
                    final loc = value['home_gps_location'] as Map<dynamic, dynamic>;
                    latNum = loc['latitude'] as num?;
                    lonNum = loc['longitude'] as num?;
                  } else {
                    latNum = value['latitude'] as num?;
                    lonNum = value['longitude'] as num?;
                  }
                  final lat = latNum?.toDouble();
                  final lon = lonNum?.toDouble();
                  final name = (value['name'] ?? id).toString();
                  if (lat != null && lon != null) {
                    markers.add(
                      Marker(
                        markerId: MarkerId('worker_$id'),
                        position: LatLng(lat, lon),
                        infoWindow: InfoWindow(title: name, snippet: 'ID: $id'),
                        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
                      ),
                    );
                  }
                }
              });
            }

            // Add latest reading marker.
            markers.add(
              Marker(
                markerId: const MarkerId('latest_reading'),
                position: latestPosition,
                infoWindow: InfoWindow(title: 'Last Weigh-in', snippet: 'Farmer: $latestFarmer'),
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
              ),
            );

            // Add device location marker if available.
            if (_devicePosition != null) {
              markers.add(
                Marker(
                  markerId: const MarkerId('device_location'),
                  position: LatLng(_devicePosition!.latitude, _devicePosition!.longitude),
                  infoWindow: const InfoWindow(title: 'Your Device'),
                  icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
                ),
              );
            }

            // Choose camera target: device > latest > default.
            final cameraTarget = _devicePosition != null
                ? LatLng(_devicePosition!.latitude, _devicePosition!.longitude)
                : latestPosition;
            // Don't call async map controller methods directly during build.
            // Schedule a post-frame callback only when the controller is ready
            // and the widget is still mounted to avoid using the controller
            // after the GoogleMap widget has been disposed.
            if (_controller.isCompleted) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                _moveCamera(cameraTarget);
              });
            }

            return Stack(
              children: [
                GoogleMap(
                  mapType: MapType.hybrid,
                  initialCameraPosition: _defaultLocation,
                  onMapCreated: (GoogleMapController controller) {
                    if (!_controller.isCompleted) {
                      _controller.complete(controller);
                    }
                  },
                  markers: markers,
                  myLocationEnabled: false,
                  compassEnabled: true,
                  zoomControlsEnabled: false,
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  right: 12,
                  child: Card(
                    elevation: 3,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Markers: Workers (${markers.where((m) => m.markerId.value.startsWith('worker_')).length}) • Latest • ${_devicePosition != null ? 'Device' : 'Device (pending)'}',
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          if (_deviceLocationFailed && _devicePosition == null)
                            const Text('Device location unavailable (permission or GPS).', style: TextStyle(color: Colors.red)),
                          Row(
                            children: [
                              TextButton(
                                onPressed: _fetchDeviceLocation,
                                child: const Text('Refresh Device Location'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Function to animate camera to new position
  Future<void> _moveCamera(LatLng position) async {
    if (!mounted) return;
    if (!_controller.isCompleted) return;
    try {
      final GoogleMapController controller = await _controller.future;
      if (!mounted) return;
      await controller.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: position, zoom: 16.0),
        ),
      );
    } catch (e) {
      // Controller may be unavailable if the map was disposed between
      // scheduling and execution. Silently ignore to avoid crashes.
      return;
    }
  }
}
