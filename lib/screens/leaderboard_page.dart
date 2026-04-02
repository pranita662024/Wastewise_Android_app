import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key});

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  bool _isSyncing = false;
  late Future<Map<String, dynamic>> _analyticsFuture;

  @override
  void initState() {
    super.initState();
    // Fetch the analytics data once when the page loads
    _analyticsFuture = _fetchAnalytics();
  }

  // ✅ FETCHES REAL DATA FROM YOUR FIREBASE
  Future<Map<String, dynamic>> _fetchAnalytics() async {
    try {
      // 1. Get Total Registered Users (Fast count query)
      var userCountQuery = await FirebaseFirestore.instance.collection('users').count().get();
      int totalUsers = userCountQuery.count ?? 0;

      // 2. Get All Recycles for Data Breakdown
      var recyclesSnapshot = await FirebaseFirestore.instance.collection('recycles').get();
      int totalScans = recyclesSnapshot.docs.length;

      int eWaste = 0;
      int greenWaste = 0;
      int recyclable = 0;
      int nonRecyclable = 0;

      // 3. Count exact categories
      for (var doc in recyclesSnapshot.docs) {
        String type = (doc.data()['wasteType'] ?? "").toString().toLowerCase();
        
        if (type.contains("e-waste") || type.contains("e_waste")) {
          eWaste++;
        } else if (type.contains("non-recyclable") || type.contains("non_recyclable") || type.contains("non recyclable")) {
          nonRecyclable++;
        } else if (type.contains("green waste") || type.contains("green_waste")) {
          greenWaste++;
        } else if (type.contains("recyclable")) {
          recyclable++;
        }
      }

      // 4. Calculate Percentages safely
      int eWastePct = totalScans > 0 ? ((eWaste / totalScans) * 100).round() : 0;
      int greenWastePct = totalScans > 0 ? ((greenWaste / totalScans) * 100).round() : 0;
      int recyclablePct = totalScans > 0 ? ((recyclable / totalScans) * 100).round() : 0;
      int nonRecyclablePct = totalScans > 0 ? ((nonRecyclable / totalScans) * 100).round() : 0;

      // 5. Find Most Common Waste Type
      Map<String, int> counts = {
        "Recyclable": recyclable,
        "Green Waste": greenWaste,
        "E-Waste": eWaste,
        "Non-Recyclable": nonRecyclable,
      };
      
      String mostCommon = "None";
      int maxCount = 0;
      counts.forEach((key, value) {
        if (value > maxCount) {
          maxCount = value;
          mostCommon = key;
        }
      });

      return {
        "totalUsers": totalUsers,
        "totalScans": totalScans,
        "mostCommon": mostCommon,
        "recyclablePct": recyclablePct,
        "greenWastePct": greenWastePct,
        "eWastePct": eWastePct,
        "nonRecyclablePct": nonRecyclablePct,
      };
    } catch (e) {
      debugPrint("Analytics fetch error: $e");
      return {}; // Return empty if error occurs
    }
  }

  // ✅ Rank Logic
  Map<String, dynamic> _getRankDetails(int points) {
    if (points >= 7500) {
      return {"title": "Eco Hero", "symbol": "👑", "color": Colors.amber};
    } else if (points >= 5000) {
      return {"title": "Eco Warrior", "symbol": "🌳", "color": Colors.green[800]!};
    } else if (points >= 2500) {
      return {"title": "Green Contributor", "symbol": "♻️", "color": Colors.green};
    } else {
      return {"title": "Eco Beginner", "symbol": "🌱", "color": Colors.lightGreenAccent};
    }
  }

  // ✅ UPDATED SMARTER SYNC: Pulls from recycles and force-creates users if they don't exist!
  Future<void> _syncAllUsersPoints() async {
    setState(() => _isSyncing = true);

    try {
      // 1. Get ALL recycles from the database to find EVERY user who has ever scanned
      var recyclesSnapshot = await FirebaseFirestore.instance.collection('recycles').get();

      // 2. Group points by userId
      Map<String, int> userPoints = {};
      
      for (var doc in recyclesSnapshot.docs) {
        String uid = doc.data()['userId'] ?? "";
        if (uid.isEmpty) continue; // Skip if no user ID

        String type = (doc.data()['wasteType'] ?? "").toString().toLowerCase();
        int pointsToAdd = 0;
        
        if (type.contains("e_waste") || type.contains("e-waste")) {
          pointsToAdd = 150;
        } else if (type.contains("non_recyclable") || type.contains("non recyclable") || type.contains("non-recyclable")) {
          pointsToAdd = 50;
        } else if (type.contains("green_waste") || type.contains("green waste")) {
          pointsToAdd = 70;
        } else if (type.contains("recyclable")) {
          pointsToAdd = 100;
        }

        // Add points to this user's total
        userPoints[uid] = (userPoints[uid] ?? 0) + pointsToAdd;
      }

      // 3. Force-create or update these users in the 'users' Firestore collection
      for (var uid in userPoints.keys) {
        // Check if they already exist so we don't overwrite their custom name/avatar
        var userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
        String name = "Eco User"; 
        
        if (userDoc.exists && userDoc.data()!.containsKey('name')) {
          name = userDoc['name'];
        }

        // Save the calculated points and name directly to the database
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'points': userPoints[uid],
          'name': name,
        }, SetOptions(merge: true));
      }

      // 4. Refresh the top analytics to reflect the newly created users
      setState(() {
        _analyticsFuture = _fetchAnalytics();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("✅ Sync complete! All missing users added."), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      debugPrint("Sync Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Sync failed: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text("Impact & Leaderboard", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            icon: _isSyncing 
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.lightGreenAccent, strokeWidth: 2))
              : const Icon(Icons.sync, color: Colors.lightGreenAccent),
            tooltip: "Sync All Points",
            onPressed: _isSyncing ? null : _syncAllUsersPoints,
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            
            // --- SECTION 1: REAL-TIME ANALYTICS ---
            const Text("Global Analytics", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),

            FutureBuilder<Map<String, dynamic>>(
              future: _analyticsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(40.0),
                      child: CircularProgressIndicator(color: Colors.lightGreenAccent),
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Text("Failed to load analytics.", style: TextStyle(color: Colors.grey));
                }

                var data = snapshot.data!;
                
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: _buildStatCard("Total Scans", "${data['totalScans']}", Icons.qr_code_scanner, Colors.blue)),
                        const SizedBox(width: 15),
                        Expanded(child: _buildStatCard("Total Users", "${data['totalUsers']}", Icons.people, Colors.purple)),
                      ],
                    ),
                    const SizedBox(height: 15),
                    _buildStatCard("Most Common Waste", "${data['mostCommon']}", Icons.auto_graph_rounded, Colors.orange, fullWidth: true),
                    
                    const SizedBox(height: 30),
                    
                    // --- SECTION 2: WASTE DISTRIBUTION ---
                    const Text("Waste Type Distribution", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 15),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1C1C1C),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: Column(
                        children: [
                          _buildDataBar("Recyclable", data['recyclablePct'], const Color(0xFF1ABC9C)),
                          _buildDataBar("Green Waste", data['greenWastePct'], const Color(0xFF2ECC71)),
                          _buildDataBar("E-Waste", data['eWastePct'], const Color(0xFF9B59B6)),
                          _buildDataBar("Non-Recyclable", data['nonRecyclablePct'], const Color(0xFFE67E22)),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 40),

            // --- SECTION 3: TOP 10 LEADERBOARD ---
            const Text("Top 10 Recyclers", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),

            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .orderBy('points', descending: true)
                  .limit(10)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(40.0),
                    child: Center(child: CircularProgressIndicator(color: Colors.lightGreenAccent)),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(30),
                    decoration: BoxDecoration(color: const Color(0xFF1C1C1C), borderRadius: BorderRadius.circular(16)),
                    child: const Center(
                      child: Text("No top recyclers yet. Hit sync or start recycling!", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 14)),
                    ),
                  );
                }

                var users = snapshot.data!.docs;

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    var userData = users[index].data() as Map<String, dynamic>;
                    String name = userData['name'] ?? userData['email']?.split('@')[0] ?? "Anonymous Recycler";
                    int points = userData['points'] ?? 0;
                    
                    var rankInfo = _getRankDetails(points);
                    Color badgeColor = rankInfo["color"];
                    String symbol = rankInfo["symbol"];
                    String title = rankInfo["title"];

                    bool isTopThree = index < 3;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      decoration: BoxDecoration(
                        color: isTopThree ? badgeColor.withOpacity(0.1) : const Color(0xFF1C1C1C),
                        borderRadius: BorderRadius.circular(16),
                        border: isTopThree ? Border.all(color: badgeColor.withOpacity(0.5), width: 1.5) : Border.all(color: Colors.white10),
                      ),
                      child: Row(
                        children: [
                          // Rank Number
                          SizedBox(
                            width: 30,
                            child: Text(
                              "#${index + 1}",
                              style: TextStyle(
                                color: isTopThree ? badgeColor : Colors.grey, 
                                fontSize: isTopThree ? 20 : 16, 
                                fontWeight: FontWeight.bold
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          
                          // User Info
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Text(symbol, style: const TextStyle(fontSize: 14)),
                                    const SizedBox(width: 5),
                                    Text(title, style: TextStyle(color: badgeColor, fontSize: 12, fontWeight: FontWeight.w600)),
                                  ],
                                )
                              ],
                            ),
                          ),

                          // Points
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text("$points", style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                              const Text("pts", style: TextStyle(color: Colors.grey, fontSize: 12)),
                            ],
                          )
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // --- Helper Widgets ---

  Widget _buildStatCard(String title, String value, IconData icon, Color color, {bool fullWidth = false}) {
    return Container(
      width: fullWidth ? double.infinity : null,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 15),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildDataBar(String label, int percentage, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              Text("$percentage%", style: TextStyle(color: color, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),
          Stack(
            children: [
              Container(
                height: 8,
                width: double.infinity,
                decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(10)),
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  return Container(
                    height: 8,
                    width: constraints.maxWidth * (percentage / 100),
                    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}