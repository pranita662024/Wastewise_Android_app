import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/roboflow_service.dart';
import 'recycling_map_page.dart';

class PredictionPage extends StatefulWidget {
  final String imagePath;
  const PredictionPage({super.key, required this.imagePath});

  @override
  State<PredictionPage> createState() => _PredictionPageState();
}

class _PredictionPageState extends State<PredictionPage> {
  bool _isLoading = true;
  String _result = "Analyzing...";
  String _errorText = "";
  final RoboflowService _roboflowService = RoboflowService();

  bool? isCorrect;
  String? actualLabel;
  final List<String> wasteClasses = ["recyclable", "non_recyclable", "green_waste", "e_waste"];

  @override
  void initState() {
    super.initState();
    _runInference();
  }

  Future<void> _runInference() async {
    try {
      final result = await _roboflowService.classifyImage(widget.imagePath);
      setState(() {
        _result = result.trim().toLowerCase();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorText = "Analysis failed";
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A), // Deep black
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: Colors.black,
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: 'waste_image',
                child: Image.file(File(widget.imagePath), fit: BoxFit.cover),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Result Card
                  _buildStatusCard(),

                  const SizedBox(height: 30),

                  // Verification Section
                  const Text("Verify Results", 
                    style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _buildVerificationUI(),

                  const SizedBox(height: 40),

                  // Actions
                  _buildActionButtons(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.greenAccent.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.auto_awesome, color: Colors.greenAccent),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("AI Classification", style: TextStyle(color: Colors.white54, fontSize: 12)),
                Text(_result.toUpperCase(), 
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationUI() {
    return Column(
      children: [
        Row(
          children: [
            _selectionButton("CORRECT", Icons.check_circle_outline, true),
            const SizedBox(width: 12),
            _selectionButton("INCORRECT", Icons.highlight_off, false),
          ],
        ),
        if (isCorrect == false) ...[
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            dropdownColor: const Color(0xFF1A1A1A),
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white.withOpacity(0.05),
              hintText: "Select correct category",
              hintStyle: const TextStyle(color: Colors.white38),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
            ),
            items: wasteClasses.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (val) => setState(() => actualLabel = val),
          ),
        ],
      ],
    );
  }

  Widget _selectionButton(String label, IconData icon, bool type) {
    bool active = isCorrect == type;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() {
          isCorrect = type;
          if (type) actualLabel = _result;
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: active ? (type ? Colors.green : Colors.redAccent) : Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: active ? Colors.white : Colors.white38, size: 18),
              const SizedBox(width: 8),
              Text(label, style: TextStyle(color: active ? Colors.white : Colors.white38, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.greenAccent,
            foregroundColor: Colors.black,
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          onPressed: _saveAndClose,
          child: const Text("Confirm & Earn Points", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          icon: const Icon(Icons.map_outlined, color: Colors.blueAccent),
          label: const Text("See Nearby Recycling Centers", style: TextStyle(color: Colors.blueAccent)),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const RecyclingMapPage())),
        ),
      ],
    );
  }

  void _saveAndClose() {
    if (isCorrect == null || (isCorrect == false && actualLabel == null)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please verify the waste type first")));
      return;
    }
    
    // Determine the final label based on whether the AI was correct
    String finalLabel = (isCorrect == false) ? actualLabel! : _result;

    // Pop and return the verified label back to the Home Page
    // This allows the Home Page to trigger the Firebase upload and point reward!
    Navigator.pop(context, finalLabel);
  }
}