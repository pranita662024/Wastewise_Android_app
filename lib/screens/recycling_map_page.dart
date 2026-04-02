import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart'; // ✅ Imported for auto-centering

class RecyclingMapPage extends StatefulWidget {
  const RecyclingMapPage({super.key});

  @override
  State<RecyclingMapPage> createState() => _RecyclingMapPageState();
}

class _RecyclingMapPageState extends State<RecyclingMapPage> {
  Set<Marker> _markers = {};
  // Defaulting to Mumbai just in case location is turned off
  final LatLng _defaultPosition = const LatLng(19.0760, 72.8777); 
  bool _isLoading = true;
  GoogleMapController? _mapController;

  // ✅ Dark Mode Map Style JSON
  final String _darkMapStyle = '''
  [
    {
      "elementType": "geometry",
      "stylers": [{"color": "#212121"}]
    },
    {
      "elementType": "labels.icon",
      "stylers": [{"visibility": "off"}]
    },
    {
      "elementType": "labels.text.fill",
      "stylers": [{"color": "#757575"}]
    },
    {
      "elementType": "labels.text.stroke",
      "stylers": [{"color": "#212121"}]
    },
    {
      "featureType": "administrative",
      "elementType": "geometry",
      "stylers": [{"color": "#757575"}]
    },
    {
      "featureType": "poi",
      "elementType": "geometry",
      "stylers": [{"color": "#181818"}]
    },
    {
      "featureType": "road",
      "elementType": "geometry.fill",
      "stylers": [{"color": "#2c2c2c"}]
    },
    {
      "featureType": "road",
      "elementType": "labels.text.fill",
      "stylers": [{"color": "#8a8a8a"}]
    },
    {
      "featureType": "water",
      "elementType": "geometry",
      "stylers": [{"color": "#000000"}]
    }
  ]
  ''';

  @override
  void initState() {
    super.initState();
    fetchCenters();
    _moveToUserLocation(); // ✅ Triggers the camera move
  }

  // ✅ Function to find the user and move the camera there
  Future<void> _moveToUserLocation() async {
    try {
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high)
      );
      
      if (_mapController != null) {
        _mapController!.animateCamera(
          CameraUpdate.newLatLngZoom(
            LatLng(position.latitude, position.longitude),
            13.0, // Zoom level (closer in)
          ),
        );
      }
    } catch (e) {
      debugPrint("Could not get user location for map: $e");
    }
  }

  Future<void> fetchCenters() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection("centers").get();
      Set<Marker> markers = {};

      for (var doc in snapshot.docs) {
        final data = doc.data();
        
        var latVal = data["latitude"];
        var lngVal = data["longitude"];

        if (latVal != null && lngVal != null) {
          double lat = (latVal as num).toDouble();
          double lng = (lngVal as num).toDouble();
          
          String name = data["name"] ?? "Recycling Center";
          String type = data["type"] ?? "General Waste";

          markers.add(
            Marker(
              markerId: MarkerId(doc.id),
              position: LatLng(lat, lng),
              infoWindow: InfoWindow(
                title: name,
                snippet: "Accepts: ${type.toUpperCase()}",
              ),
              icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
            ),
          );
        }
      }

      setState(() {
        _markers = markers;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching centers: $e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text("Nearby Centers", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.black.withOpacity(0.8), // ✅ Slightly darker opacity
        foregroundColor: Colors.white,
        elevation: 0,
        // 🔴 Removed the upload button completely!
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(target: _defaultPosition, zoom: 11),
            markers: _markers,
            myLocationEnabled: true, 
            myLocationButtonEnabled: true,
            onMapCreated: (controller) {
              _mapController = controller;
              // ✅ Apply the dark style when the map loads
              _mapController!.setMapStyle(_darkMapStyle);
              _moveToUserLocation(); // Ensure it moves once map is ready
            },
          ),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(color: Colors.greenAccent),
            ),
        ],
      ),
    );
  }
}