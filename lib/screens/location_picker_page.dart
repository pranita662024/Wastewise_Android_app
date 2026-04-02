import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class LocationPickerPage extends StatefulWidget {
  const LocationPickerPage({super.key});

  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<LocationPickerPage> {
  GoogleMapController? _mapController;
  LatLng _centerPosition = const LatLng(19.0760, 72.8777); // Default Mumbai
  String _currentAddress = "Locating...";
  String _shortAddress = "Searching...";
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _getUserCurrentLocation();
  }

  // Gets the GPS location when the page opens
  Future<void> _getUserCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      LatLng currentLatLng = LatLng(position.latitude, position.longitude);
      
      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(currentLatLng, 17));
      _getAddressFromLatLng(currentLatLng);
    }
  }

  // Converts LatLng into a physical address string
  Future<void> _getAddressFromLatLng(LatLng position) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;

        // Short address for the bold title (e.g., "Dadar East")
        String short = place.subLocality?.isNotEmpty == true ? place.subLocality! : (place.locality ?? "Unknown Area");
        
        // Full address for the subtitle
        List<String> addressParts = [];
        if (place.name != null) addressParts.add(place.name!);
        if (place.subLocality != null) addressParts.add(place.subLocality!);
        if (place.locality != null) addressParts.add(place.locality!);
        if (place.postalCode != null) addressParts.add(place.postalCode!);
        if (place.administrativeArea != null) addressParts.add(place.administrativeArea!);

        setState(() {
          _shortAddress = short;
          _currentAddress = addressParts.join(', ');
        });
      }
    } catch (e) {
      setState(() {
        _shortAddress = "Unknown Location";
        _currentAddress = "Could not fetch address details.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text("Select Delivery Location", style: TextStyle(fontSize: 16)),
      ),
      body: Stack(
        children: [
          // 1. THE MAP
          GoogleMap(
            initialCameraPosition: CameraPosition(target: _centerPosition, zoom: 15),
            myLocationEnabled: true,
            myLocationButtonEnabled: false, // We will use our own custom button
            zoomControlsEnabled: false,
            onMapCreated: (controller) => _mapController = controller,
            onCameraMoveStarted: () {
              setState(() {
                _isDragging = true;
                _shortAddress = "Searching...";
                _currentAddress = "Move the pin to your exact location";
              });
            },
            onCameraMove: (position) {
              _centerPosition = position.target;
            },
            onCameraIdle: () {
              setState(() => _isDragging = false);
              _getAddressFromLatLng(_centerPosition);
            },
          ),

          // 2. THE CENTER PIN (Stays fixed in the middle of the screen)
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 40), // Offset to align point of pin to center
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                transform: Matrix4.translationValues(0, _isDragging ? -20 : 0, 0),
                child: const Icon(
                  Icons.location_on,
                  size: 50,
                  color: Colors.blueAccent, // Matches your screenshot!
                ),
              ),
            ),
          ),

          // 3. CURRENT LOCATION BUTTON
          Positioned(
            bottom: 220,
            right: 20,
            child: FloatingActionButton(
              backgroundColor: const Color(0xFF1C1C1C),
              child: const Icon(Icons.my_location, color: Colors.blueAccent),
              onPressed: _getUserCurrentLocation,
            ),
          ),

          // 4. BOTTOM ADDRESS CONFIRMATION SHEET
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Color(0xFF1C1C1C), // Dark theme to match your app
                borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("Place the pin at exact location", style: TextStyle(color: Colors.grey, fontSize: 12)),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      const Icon(Icons.location_on, color: Colors.blueAccent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _shortAddress,
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _currentAddress,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 25),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent, // Matches the Swiggy/Zomato style
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        // Return the selected full address back to the Home Page
                        Navigator.pop(context, _currentAddress);
                      },
                      child: const Text("Confirm & proceed", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}