import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:image_picker/image_picker.dart';

// Ensure these paths match your project structure
import 'package:wastewise/screens/chatbot_page.dart'; // ✅ Chatbot import
import 'package:wastewise/screens/profile_page.dart';
import 'package:wastewise/screens/report_waste_page.dart';
import 'package:wastewise/screens/prediction_page.dart';
import 'package:wastewise/screens/location_picker_page.dart';

class HomePage extends StatefulWidget {
  final User user;
  const HomePage({super.key, required this.user});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  String userLocation = "Fetching location...";
  bool isFetchingLocation = false;
  int rewardPoints = 0;
  
  // ✅ Dynamic Rank Variables
  String status = "Eco Beginner";
  String statusSymbol = "🌱";
  Color statusColor = Colors.lightGreenAccent;

  final ImagePicker _picker = ImagePicker();
  String wasteType = "Unknown";

  @override
  void initState() {
    super.initState();
    _getUserLocation();
    _listenToPoints();
    _listenForAdminNotifications();
  }

  void _listenForAdminNotifications() {
    FirebaseFirestore.instance
        .collection("reports")
        .where("userId", isEqualTo: widget.user.uid)
        .where("status", isEqualTo: "collected")
        .snapshots()
        .listen((snapshot) {
      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.modified) {
          final data = change.doc.data() as Map<String, dynamic>;
          _showCollectionAlert(data['wasteDescription'] ?? "Your reported waste");
        }
      }
    });
  }

  void _showCollectionAlert(String description) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("✅ Collected: $description"),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _listenToPoints() {
    FirebaseFirestore.instance
        .collection("recycles")
        .where("userId", isEqualTo: widget.user.uid)
        .snapshots()
        .listen((snapshot) async { 
      int total = 0;
      for (var doc in snapshot.docs) {
        String type = (doc['wasteType'] ?? "").toString().toLowerCase();
        
        if (type.contains("e_waste") || type.contains("e-waste")) {
          total += 150;
        } else if (type.contains("non_recyclable") || type.contains("non recyclable")) {
          total += 50;
        } else if (type.contains("green_waste") || type.contains("green waste")) {
          total += 70;
        } else if (type.contains("recyclable")) {
          total += 100;
        }
      }
      
      if (mounted) {
        setState(() {
          rewardPoints = total;
          
          if (total >= 7500) {
            status = "Eco Hero";
            statusSymbol = "👑";
            statusColor = Colors.amber; 
          } else if (total >= 5000) {
            status = "Eco Warrior";
            statusSymbol = "🌳";
            statusColor = Colors.green[800]!; 
          } else if (total >= 2500) {
            status = "Green Contributor";
            statusSymbol = "♻️";
            statusColor = Colors.green; 
          } else {
            status = "Eco Beginner";
            statusSymbol = "🌱";
            statusColor = Colors.lightGreenAccent; 
          }
        });
      }

      try {
        User? currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser != null) {
          String rawName = currentUser.displayName ?? "";
          String finalName = rawName.isNotEmpty ? rawName : (currentUser.email?.split('@')[0] ?? "Eco User");

          await FirebaseFirestore.instance.collection('users').doc(currentUser.uid).set({
            'points': total,
            'name': finalName,
            'email': currentUser.email,
          }, SetOptions(merge: true)); 
        }
      } catch (e) {
        debugPrint("Error updating leaderboard points: $e");
      }
      
    });
  }

  Future<void> _getUserLocation() async {
    if (isFetchingLocation) return;
    setState(() => isFetchingLocation = true);

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      
      Position pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high, 
              timeLimit: Duration(seconds: 5)));
              
      List<Placemark> placemarks = await placemarkFromCoordinates(pos.latitude, pos.longitude);
          
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        
        List<String> addressParts = [];

        void addPart(String? part) {
          if (part != null && part.trim().isNotEmpty) {
            String cleanedPart = part.replaceAll(',', '').trim(); 
            if (!addressParts.contains(cleanedPart)) {
              addressParts.add(cleanedPart);
            }
          }
        }

        addPart(place.subLocality);          
        addPart(place.locality);             
        addPart(place.postalCode);           
        addPart(place.administrativeArea);   

        String finalLocation = addressParts.isEmpty 
            ? "Location Unknown" 
            : addressParts.join(', ');

        setState(() {
          userLocation = finalLocation;
          isFetchingLocation = false;
        });
      }
    } catch (e) {
      debugPrint("Location Error: $e");
      setState(() {
        userLocation = "Tap to retry location";
        isFetchingLocation = false;
      });
    }
  }

  Future<void> _openMapLocationPicker() async {
    final selectedAddress = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const LocationPickerPage()),
    );

    if (selectedAddress != null && selectedAddress is String) {
      setState(() {
        userLocation = selectedAddress;
      });
    }
  }

  Widget _getCurrentPage() {
    switch (_selectedIndex) {
      case 0:
        return _buildHomeUI();
      case 1:
        return _buildDashboardUI();
      case 2:
        return ProfilePage(user: widget.user);
      default:
        return _buildHomeUI();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: _getCurrentPage(),
      
      // ✅ ADDED FLOATING ACTION BUTTON FOR CHATBOT
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.lightGreenAccent,
        child: const Icon(Icons.chat_bubble_outline, color: Colors.black),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ChatbotPage()),
          );
        },
      ),
      
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.black,
        selectedItemColor: Colors.lightGreenAccent,
        unselectedItemColor: Colors.grey,
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.grid_view_rounded), label: "Home"),
          BottomNavigationBarItem(
              icon: Icon(Icons.analytics_outlined), label: "Dashboard"),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_2_outlined), label: "Profile"),
        ],
      ),
    );
  }

  Widget _buildDashboardUI() {
    return SafeArea(
      child: DefaultTabController(
        length: 2,
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Dashboard",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 20),
                    _buildProgressCard(),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _SliverAppBarDelegate(
                TabBar(
                  labelColor: Colors.lightGreenAccent,
                  unselectedLabelColor: Colors.grey,
                  indicatorColor: Colors.lightGreenAccent,
                  tabs: const [
                    Tab(text: "Recycles"),
                    Tab(text: "Reports"),
                  ],
                ),
              ),
            ),
          ],
          body: TabBarView(
            children: [
              _buildRecycleList(),
              _buildReportList(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecycleList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("recycles")
          .where("userId", isEqualTo: widget.user.uid)
          .orderBy("timestamp", descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _emptyState("No recycles yet");
        }
        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var data = snapshot.data!.docs[index].data() as Map<String, dynamic>;
            return _activityTile(data);
          },
        );
      },
    );
  }

  Widget _buildReportList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("reports")
          .where("userId", isEqualTo: widget.user.uid)
          .orderBy("timestamp", descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _emptyState("No waste reported yet");
        }
        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var data = snapshot.data!.docs[index].data() as Map<String, dynamic>;
            return _reportTile(data);
          },
        );
      },
    );
  }

  Widget _activityTile(Map<String, dynamic> data) {
    String? base64String = data['imageUrl'];
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: const Color(0xFF1C1C1C),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white10)),
      child: Row(children: [
        if (base64String != null && base64String.isNotEmpty)
          _imageThumbnail(base64String)
        else
          const Icon(Icons.recycling, color: Colors.lightGreenAccent, size: 40),
        const SizedBox(width: 16),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(data['wasteType'] ?? "Unknown",
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold)),
          const Text("Classification Result",
              style: TextStyle(color: Colors.grey, fontSize: 12)),
        ])),
        const Icon(Icons.verified, color: Colors.lightGreenAccent, size: 20),
      ]),
    );
  }

  Widget _reportTile(Map<String, dynamic> data) {
    String? base64String = data['imageUrl'];
    String statusStr = (data['status'] ?? "pending").toString().toUpperCase();
    Color statusColor = statusStr == "COLLECTED" ? Colors.green : Colors.orange;

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: const Color(0xFF1C1C1C),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white10)),
      child: Row(children: [
        if (base64String != null && base64String.isNotEmpty)
          _imageThumbnail(base64String)
        else
          const Icon(Icons.report_gmailerrorred_rounded,
              color: Colors.orange, size: 40),
        const SizedBox(width: 16),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(data['wasteDescription'] ?? "Waste Reported",
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          Text(data['address'] ?? "Unknown Location",
              style: const TextStyle(color: Colors.grey, fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ])),
        Text(statusStr,
            style: TextStyle(
                color: statusColor, fontSize: 10, fontWeight: FontWeight.bold)),
      ]),
    );
  }

  Widget _imageThumbnail(String base64String) {
    return GestureDetector(
      onTap: () => _showFullScreenImage(base64String),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(
          base64Decode(base64String),
          height: 50,
          width: 50,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => const Icon(
              Icons.broken_image,
              color: Colors.redAccent,
              size: 40),
        ),
      ),
    );
  }

  void _showFullScreenImage(String base64String) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.memory(base64Decode(base64String)),
            ),
            const SizedBox(height: 10),
            IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 30),
                onPressed: () => Navigator.pop(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressCard() {
    const double goal = 10000;
    double progressValue = (rewardPoints / goal).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
            colors: [Color(0xFF1DB954), Color(0xFF191414)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
      ),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text("Total Earned",
                style: TextStyle(color: Colors.white70, fontSize: 14)),
            Text("$rewardPoints Points",
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold)),
          ]),
          const Icon(Icons.auto_graph_rounded, color: Colors.white, size: 40),
        ]),
        const SizedBox(height: 20),
        LinearProgressIndicator(
            value: progressValue,
            backgroundColor: Colors.white24,
            color: Colors.lightGreenAccent,
            minHeight: 8),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text("Level: $statusSymbol $status",
              style: TextStyle(
                  color: statusColor, fontWeight: FontWeight.w600)),
          const Text("Goal: 10,000",
              style: TextStyle(color: Colors.white70)),
        ]),
      ]),
    );
  }

  Widget _buildHomeUI() {
    User? currentUser = FirebaseAuth.instance.currentUser;
    String rawName = currentUser?.displayName ?? widget.user.displayName ?? "";
    String username = rawName.isNotEmpty ? rawName : (widget.user.email?.split('@')[0] ?? "User");

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            GestureDetector(onTap: _openMapLocationPicker, child: _locationChip()),
            const Icon(Icons.eco_rounded,
                color: Colors.lightGreenAccent, size: 32),
          ]),
          const SizedBox(height: 25),
          _userCard(username), 
          const SizedBox(height: 35),
          const Text("Quick Actions",
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            GestureDetector(
                onTap: _showRecycleOptions,
                child: _actionCard(Icons.camera_alt_outlined, "Recycle")),
            
            GestureDetector(
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ReportWastePage(prefilledLocation: userLocation))),
                child: _actionCard(Icons.map_outlined, "Report Waste")),
            
            GestureDetector(
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const TipsPage())),
                child: _actionCard(Icons.lightbulb_circle_outlined, "Tips")),
          ]),
          const SizedBox(height: 35),
          _recyclePointsSection(),
        ]),
      ),
    );
  }

  void _showRecycleOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1C1C1C),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (_) => Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
                leading:
                    const Icon(Icons.camera_alt, color: Colors.lightGreenAccent),
                title: const Text("Capture Image",
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
                onTap: () {
                  Navigator.pop(context);
                  _pickAndPredict(ImageSource.camera);
                }),
            ListTile(
                leading:
                    const Icon(Icons.photo, color: Colors.lightGreenAccent),
                title: const Text("Gallery Upload",
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
                onTap: () {
                  Navigator.pop(context);
                  _pickAndPredict(ImageSource.gallery);
                }),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndPredict(ImageSource source) async {
    final XFile? image = await _picker.pickImage(source: source, maxWidth: 500);
    if (image == null) return;

    final bytes = await image.readAsBytes();
    String base64Image = base64Encode(bytes);

    if (!mounted) return;
    final String? resultLabel = await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => PredictionPage(imagePath: image.path)));
    if (resultLabel != null) {
      setState(() => wasteType = resultLabel);
      _saveRecycleToFirestore(base64Image);
    }
  }

  Future<void> _saveRecycleToFirestore(String base64Image) async {
    try {
      await FirebaseFirestore.instance.collection("recycles").add({
        "userId": widget.user.uid,
        "wasteType": wasteType,
        "location": userLocation,
        "imageUrl": base64Image,
        "status": "completed",
        "timestamp": FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("Points Updated!"), backgroundColor: Colors.green));
      }
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  Widget _userCard(String username) {
    return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
                colors: [Color(0xFF0F3D2E), Color(0xFF1C7C54)])),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text("Let's Recycle, $username!",
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text("Reward Points: $rewardPoints",
              style: const TextStyle(color: Colors.white70)),
          
          Text("Rank: $statusSymbol $status",
              style: TextStyle(
                  color: statusColor, fontWeight: FontWeight.bold))
        ]));
  }

  Widget _locationChip() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.lightGreenAccent.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: isFetchingLocation
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.lightGreenAccent,
                  ),
                )
              : const Icon(
                  Icons.location_on_rounded,
                  size: 20,
                  color: Colors.lightGreenAccent,
                ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                Text(
                  "Current Location",
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(width: 4),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: Colors.white54,
                  size: 16,
                ),
              ],
            ),
            const SizedBox(height: 2),
            SizedBox(
              width: MediaQuery.of(context).size.width * 0.55, 
              child: Text(
                userLocation,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12, 
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
                maxLines: 2, 
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _actionCard(IconData icon, String label) {
    return Container(
        width: 90,
        height: 90,
        decoration: BoxDecoration(
            color: const Color(0xFF1C1C1C), borderRadius: BorderRadius.circular(20)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: Colors.lightGreenAccent, size: 30),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 12))
        ]));
  }

  Widget _recyclePointsSection() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text("Points Guide",
          style: TextStyle(
              color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 15),
      GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 1.3,
          children: const [
            _RecyclePointCard(
                title: "Recyclable",
                points: "+100",
                icon: Icons.recycling,
                color: Color(0xFF1ABC9C)),
            _RecyclePointCard(
                title: "Green Waste",
                points: "+70",
                icon: Icons.eco,
                color: Color(0xFF2ECC71)),
            _RecyclePointCard(
                title: "E-Waste",
                points: "+150",
                icon: Icons.bolt,
                color: Color(0xFF9B59B6)),
            _RecyclePointCard(
                title: "Non Recyclable",
                points: "+50",
                icon: Icons.delete_outline,
                color: Color(0xFFE67E22)),
          ])
    ]);
  }

  Widget _emptyState(String msg) => Center(
      child: Padding(
          padding: const EdgeInsets.all(40),
          child: Text(msg, style: const TextStyle(color: Colors.grey))));
}

class _RecyclePointCard extends StatelessWidget {
  final String title, points;
  final IconData icon;
  final Color color;
  const _RecyclePointCard(
      {required this.title,
      required this.points,
      required this.icon,
      required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
            color: const Color(0xFF1C1C1C),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withOpacity(0.3))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 22),
          const Spacer(),
          Text(title,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
          Text(points,
              style: TextStyle(
                  color: color, fontSize: 18, fontWeight: FontWeight.bold))
        ]));
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate(this._tabBar);
  final TabBar _tabBar;
  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;
  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(color: Colors.black, child: _tabBar);
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) => false;
}

/// ---------------- TIPS PAGE CLASS ----------------
class TipsPage extends StatelessWidget {
  const TipsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text("Eco Tips",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _tipItem(Icons.wash, "Rinse Before Recycling",
                "Leftover food can contaminate entire batches of recycling."),
            _tipItem(Icons.remove_shopping_cart, "Reduce Plastic Use",
                "Carry reusable bags to reduce non-biodegradable waste."),
            _tipItem(Icons.battery_alert, "E-Waste Safety",
                "Never throw batteries in the trash; use dedicated e-waste bins."),
            _tipItem(Icons.compost, "Start Composting",
                "Biodegradable waste can become rich soil for your plants."),
            _tipItem(Icons.lightbulb, "Energy Conservation",
                "Turn off lights when leaving a room and use energy-efficient bulbs."),
            _tipItem(Icons.water_drop, "Conserve Water",
                "Fix leaks promptly and turn off the tap while brushing your teeth."),
          ],
        ),
      ),
    );
  }

  Widget _tipItem(IconData icon, String title, String desc) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.lightGreenAccent, size: 32),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
                const SizedBox(height: 5),
                Text(desc,
                    style: const TextStyle(color: Colors.grey, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}