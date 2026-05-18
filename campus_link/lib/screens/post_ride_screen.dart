import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PostRideScreen extends StatefulWidget {
  const PostRideScreen({super.key});

  @override
  State<PostRideScreen> createState() => _PostRideScreenState();
}

class _PostRideScreenState extends State<PostRideScreen> {
  final _formKey = GlobalKey<FormState>();

  final _pickupController = TextEditingController();
  final _destinationController = TextEditingController();
  final _carModelController = TextEditingController();
  final _carColorController = TextEditingController();
  final _licensePlateController = TextEditingController();
  final _seatsController = TextEditingController(text: '3');
  final _priceController = TextEditingController();
  final _timeController = TextEditingController();
  final _notesController = TextEditingController();

  bool _isLoading = false;

  @override
  void dispose() {
    _pickupController.dispose();
    _destinationController.dispose();
    _carModelController.dispose();
    _carColorController.dispose();
    _licensePlateController.dispose();
    _seatsController.dispose();
    _priceController.dispose();
    _timeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _postRide() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      final driverName = user?.displayName ?? 'Anonymous Driver';
      final driverId = user?.uid ?? 'unknown_user';

      await FirebaseFirestore.instance.collection('rides').add({
        'driverId': driverId,
        'driverName': driverName,
        'pickup': _pickupController.text.trim(),
        'destination': _destinationController.text.trim(),
        'carModel': _carModelController.text.trim(),
        'carColor': _carColorController.text.trim(),
        'licensePlate': _licensePlateController.text.trim(),
        'seatsAvailable': int.tryParse(_seatsController.text.trim()) ?? 3,
        'price': int.tryParse(_priceController.text.trim()) ?? 0,
        'time': _timeController.text.trim(),
        'notes': _notesController.text.trim(),
        'status': 'active',
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ride posted successfully!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to post ride: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Color(0xFF1A237E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Post a Ride', style: TextStyle(color: Color(0xFF1A237E), fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Route Details'),
              _buildTextField(controller: _pickupController, hint: 'Pickup Location', icon: Icons.my_location),
              _buildTextField(controller: _destinationController, hint: 'Final Destination', icon: Icons.location_on),
              
              const SizedBox(height: 20),
              _buildSectionTitle('Vehicle Specifications'),
              _buildTextField(controller: _carModelController, hint: 'Car Model (e.g., Honda City)', icon: Icons.directions_car),
              Row(
                children: [
                  Expanded(child: _buildTextField(controller: _carColorController, hint: 'Color', icon: Icons.color_lens)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildTextField(controller: _licensePlateController, hint: 'License Plate', icon: Icons.pin)),
                ],
              ),
              
              const SizedBox(height: 20),
              _buildSectionTitle('Capacity & Pricing'),
              Row(
                children: [
                  Expanded(child: _buildTextField(controller: _seatsController, hint: 'Seats', icon: Icons.event_seat, isNumber: true)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildTextField(controller: _priceController, hint: 'Price (Rs)', icon: Icons.payments, isNumber: true)),
                ],
              ),

              const SizedBox(height: 20),
              _buildSectionTitle('Timing & Notes'),
              _buildTextField(controller: _timeController, hint: 'Departure Time (e.g., 2:00 PM)', icon: Icons.access_time),
              _buildTextField(controller: _notesController, hint: 'Any specific notes?', icon: Icons.note, maxLines: 3),
              
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _postRide,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1A237E),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 5,
                    shadowColor: const Color(0xFF1A237E).withOpacity(0.5),
                  ),
                  child: _isLoading 
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Publish Ride', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 8),
      child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isNumber = false,
    int maxLines = 1,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        maxLines: maxLines,
        validator: (value) => value!.isEmpty ? 'Required' : null,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.black38),
          prefixIcon: Icon(icon, color: const Color(0xFF1A237E)),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          filled: true,
          fillColor: Colors.transparent,
          contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        ),
      ),
    );
  }
}
