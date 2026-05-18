import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'dart:async';
import 'post_ride_screen.dart';

class RideFindingScreen extends StatefulWidget {
  const RideFindingScreen({super.key});

  @override
  State<RideFindingScreen> createState() => _RideFindingScreenState();
}

class _RideFindingScreenState extends State<RideFindingScreen> {
  final Completer<GoogleMapController> _controller = Completer();
  LatLng _currentCenter = const LatLng(24.8607, 67.0011); 

  final TextEditingController _pickupController = TextEditingController();
  final TextEditingController _dropoffController = TextEditingController();

  String _searchDestination = '';
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};

  @override
  void initState() {
    super.initState();
    _setMarker(_currentCenter);
  }

  void _setMarker(LatLng pos) {
    setState(() {
      _markers = {
        Marker(
          markerId: const MarkerId('current_pos'),
          position: pos,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        )
      };
      _polylines = {};
    });
  }

  Future<void> _goToPlace(LatLng pos) async {
    final GoogleMapController controller = await _controller.future;
    controller.animateCamera(CameraUpdate.newCameraPosition(
      CameraPosition(target: pos, zoom: 16.0),
    ));
    _setMarker(pos);
  }

  void _simulateSearchToPin() {
    if (_dropoffController.text.toLowerCase().contains('dha')) {
      final pos = const LatLng(24.7937, 67.0643); // DHA Karachi
      _goToPlace(pos);
    } else if (_dropoffController.text.isNotEmpty) {
      final pos = LatLng(_currentCenter.latitude + 0.01, _currentCenter.longitude + 0.01);
      _goToPlace(pos);
    }
  }

  Future<void> _showRouteForRide(Map<String, dynamic> ride) async {
    // For prototype purposes, we simulate the route coordinates
    final LatLng start = const LatLng(24.9458, 67.1132); // University mock
    final LatLng end = const LatLng(24.7937, 67.0643); // DHA mock
    
    setState(() {
      _markers = {
        Marker(markerId: const MarkerId('start'), position: start, infoWindow: InfoWindow(title: ride['pickup'])),
        Marker(markerId: const MarkerId('end'), position: end, icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen), infoWindow: InfoWindow(title: ride['destination'])),
      };
      _polylines = {
        Polyline(
          polylineId: const PolylineId('route'),
          points: [start, const LatLng(24.8607, 67.0011), end],
          color: const Color(0xFF1A237E),
          width: 5,
        )
      };
    });

    final GoogleMapController controller = await _controller.future;
    controller.animateCamera(CameraUpdate.newLatLngBounds(
      LatLngBounds(southwest: end, northeast: start), 
      50.0
    ));
  }

  Future<void> _requestToJoin(String docId, int currentSeats) async {
    if (currentSeats <= 0) return;
    try {
      await FirebaseFirestore.instance.collection('rides').doc(docId).update({
        'seatsAvailable': currentSeats - 1,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Request sent and seat booked!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      debugPrint('Error booking ride: $e');
    }
  }

  @override
  void dispose() {
    _pickupController.dispose();
    _dropoffController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: Stack(
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.5,
            child: GoogleMap(
              mapType: MapType.normal,
              initialCameraPosition: CameraPosition(
                target: _currentCenter,
                zoom: 14.0,
              ),
              myLocationEnabled: true,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              markers: _markers,
              polylines: _polylines,
              onMapCreated: (GoogleMapController controller) {
                _controller.complete(controller);
              },
            ),
          ),
          
          Positioned(
            top: MediaQuery.of(context).size.height * 0.3,
            left: 0,
            right: 0,
            height: MediaQuery.of(context).size.height * 0.2,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFFF8F9FA).withOpacity(0.0),
                    const Color(0xFFF8F9FA),
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.95),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10)),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildSearchField(
                        controller: _pickupController,
                        hint: 'Current Location (Pickup)',
                        icon: Icons.my_location,
                        iconColor: const Color(0xFF1A237E),
                      ),
                      const Padding(
                        padding: EdgeInsets.only(left: 20.0),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: SizedBox(
                            height: 20,
                            child: VerticalDivider(color: Colors.black26, thickness: 1.5),
                          ),
                        ),
                      ),
                      _buildSearchField(
                        controller: _dropoffController,
                        hint: 'Where to? (e.g. DHA Phase 6)',
                        icon: Icons.location_on,
                        iconColor: const Color(0xFF50C878),
                        onChanged: (val) {
                          setState(() {
                            _searchDestination = val.toLowerCase();
                          });
                        },
                        onSubmitted: (_) {
                          _simulateSearchToPin();
                        }
                      ),
                    ],
                  ),
                ),
                
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 16.0),
                    child: FloatingActionButton.small(
                      heroTag: 'live_center',
                      backgroundColor: Colors.white,
                      child: const Icon(Icons.my_location, color: Color(0xFF1A237E)),
                      onPressed: () {
                        _goToPlace(const LatLng(24.8607, 67.0011)); 
                      },
                    ),
                  ),
                ),
                
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Available Rides',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A237E)),
                        ),
                        const SizedBox(height: 16),
                        Expanded(child: _buildRidesList()),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'post_ride',
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const PostRideScreen()));
        },
        backgroundColor: const Color(0xFF1A237E),
        icon: const Icon(Icons.add_road, color: Colors.white),
        label: const Text('Post a Ride', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildSearchField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required Color iconColor,
    Function(String)? onChanged,
    Function(String)? onSubmitted,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2F5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.black45, fontSize: 14),
          prefixIcon: Icon(icon, color: iconColor),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  Widget _buildRidesList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('rides').orderBy('timestamp', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF1A237E)));
        }
        
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text("No rides available.", style: TextStyle(color: Colors.black54)));
        }

        final rides = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          if (data['status'] != 'active' || (data['seatsAvailable'] ?? 0) <= 0) return false;
          if (_searchDestination.isEmpty) return true;
          final dest = (data['destination'] ?? '').toString().toLowerCase();
          return dest.contains(_searchDestination);
        }).toList();

        if (rides.isEmpty) {
          return const Center(child: Text("No matching rides found.", style: TextStyle(color: Colors.black54)));
        }

        return ListView.builder(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 80), 
          itemCount: rides.length,
          itemBuilder: (context, index) {
            final doc = rides[index];
            final ride = doc.data() as Map<String, dynamic>;
            return _buildRideCard(doc.id, ride);
          },
        );
      },
    );
  }

  Widget _buildRideCard(String docId, Map<String, dynamic> ride) {
    final driverName = ride['driverName'] ?? 'Unknown Driver';
    final seats = ride['seatsAvailable'] ?? 0;
    final price = ride['price'] != null && ride['price'] > 0 ? '${ride['price']} Rs' : 'Free';
    final time = ride['time'] ?? 'Now';
    final carModel = ride['carModel'] ?? 'Generic Car';
    final carColor = ride['carColor'] ?? 'Color Unknown';
    final licensePlate = ride['licensePlate'] ?? 'N/A';
    
    return GestureDetector(
      onTap: () => _showRouteForRide(ride),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5)),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: const Color(0xFF1A237E).withOpacity(0.1),
                  child: const Icon(Icons.person, color: Color(0xFF1A237E)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(driverName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(width: 6),
                          const Icon(Icons.verified, color: Color(0xFF50C878), size: 14),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.directions_car, color: Colors.black45, size: 14),
                          const SizedBox(width: 4),
                          Text('$carColor $carModel', style: const TextStyle(color: Colors.black87, fontSize: 12)),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(4)),
                            child: Text(licensePlate, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black54)),
                          )
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(price, style: const TextStyle(color: Color(0xFF1A237E), fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 4),
                    Text(time, style: const TextStyle(color: Colors.black54, fontSize: 12)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(color: Colors.black12),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.my_location, size: 16, color: Colors.black45),
                const SizedBox(width: 8),
                Expanded(child: Text(ride['pickup'] ?? 'University Campus', style: const TextStyle(fontSize: 13, color: Colors.black87), maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.location_on, size: 16, color: Color(0xFF50C878)),
                const SizedBox(width: 8),
                Expanded(child: Text(ride['destination'] ?? 'Destination', style: const TextStyle(fontSize: 13, color: Colors.black87), maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF50C878).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('$seats seats left', style: const TextStyle(color: Color(0xFF2E8B57), fontSize: 13, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 45,
                    child: ElevatedButton(
                      onPressed: seats > 0 ? () => _requestToJoin(docId, seats) : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1A237E),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: const Text('Request to Join', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}