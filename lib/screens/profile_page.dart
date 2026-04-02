import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart'; 

import 'login_page.dart';
import 'about_page.dart';
import 'leaderboard_page.dart';

class ProfilePage extends StatefulWidget {
  final User user;
  const ProfilePage({super.key, required this.user});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late String displayName;
  late String displayEmail;
  bool _isLoading = false;

  String? _avatarData; 
  final ImagePicker _picker = ImagePicker();

  final List<String> ecoCharacters = [
    '🌱', '🌍', '🌳', '🦊', '🐼', '🐯', '🐢', '🐳', '🐝', '🌻', '🦜', '🦥'
  ];

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    setState(() {
      String rawName = currentUser?.displayName ?? "";
      displayName = rawName.isNotEmpty ? rawName : (currentUser?.email?.split('@')[0] ?? "User Name");
      displayEmail = currentUser?.email ?? "No Email";
    });

    if (currentUser != null) {
      try {
        var doc = await FirebaseFirestore.instance.collection('users').doc(currentUser.uid).get();
        if (doc.exists && doc.data()!.containsKey('avatar')) {
          if (mounted) {
            setState(() {
              _avatarData = doc['avatar'];
            });
          }
        }
      } catch (e) {
        debugPrint("Error loading avatar: $e");
      }
    }
  }

  Future<void> _updateAvatar(String data) async {
    setState(() => _avatarData = data);
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(currentUser.uid).set(
          {'avatar': data}, 
          SetOptions(merge: true)
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Profile picture updated!"), backgroundColor: Colors.green));
        }
      } catch (e) {
        debugPrint("Error saving avatar: $e");
      }
    }
  }

  Future<void> _pickFromGallery() async {
    Navigator.pop(context); 
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery, 
        imageQuality: 20, 
        maxWidth: 400,
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        String base64Image = "base64:${base64Encode(bytes)}"; 
        await _updateAvatar(base64Image);
      }
    } catch (e) {
      debugPrint("Error picking image: $e");
    }
  }

  void _showAvatarSelectionSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1C1C1C),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Choose Profile Picture", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.lightGreenAccent),
              title: const Text("Upload from Gallery", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              tileColor: const Color(0xFF2C2C2C),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onTap: _pickFromGallery,
            ),
            
            const SizedBox(height: 20),
            const Text("Or pick an Eco Character:", style: TextStyle(color: Colors.grey, fontSize: 14)),
            const SizedBox(height: 15),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 15,
                mainAxisSpacing: 15,
              ),
              itemCount: ecoCharacters.length,
              itemBuilder: (context, index) {
                String emoji = ecoCharacters[index];
                return GestureDetector(
                  onTap: () {
                    Navigator.pop(context); 
                    _updateAvatar("emoji:$emoji"); 
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF2C2C2C),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Center(
                      child: Text(emoji, style: const TextStyle(fontSize: 32)),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Could not launch phone dialer")));
    }
  }

  // Submit Feedback to Firebase
  Future<void> _submitFeedback(String feedbackText) async {
    if (feedbackText.trim().isEmpty) return;

    try {
      await FirebaseFirestore.instance.collection('feedbacks').add({
        'uid': FirebaseAuth.instance.currentUser?.uid,
        'email': displayEmail,
        'name': displayName,
        'feedback': feedbackText,
        'timestamp': FieldValue.serverTimestamp(),
      });
      
      if (mounted) {
        Navigator.pop(context); // Close the dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Thank you for your feedback!"), backgroundColor: Colors.green)
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error submitting feedback: $e"), backgroundColor: Colors.red)
        );
      }
    }
  }

  // Feedback UI Dialog
  void _showFeedbackDialog() {
    final TextEditingController feedbackController = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1C1C1C),
          title: const Text("Send Feedback", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: TextField(
            controller: feedbackController,
            maxLines: 4,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: "Tell us how we can improve...",
              hintStyle: const TextStyle(color: Colors.grey),
              filled: true,
              fillColor: const Color(0xFF2C2C2C),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context), 
              child: const Text("Cancel", style: TextStyle(color: Colors.grey))
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.lightGreenAccent),
              onPressed: isSubmitting ? null : () async {
                setDialogState(() => isSubmitting = true);
                await _submitFeedback(feedbackController.text);
                setDialogState(() => isSubmitting = false);
              },
              child: isSubmitting 
                ? const SizedBox(height: 15, width: 15, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                : const Text("Submit", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteAccount() async {
    try {
      setState(() => _isLoading = true);
      await FirebaseAuth.instance.currentUser?.delete();
      
      if (mounted) {
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const LoginPage()), (Route<dynamic> route) => false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Account deleted successfully")));
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        String message = "Error deleting account";
        if (e.code == 'requires-recent-login') {
          message = "Please logout and login again before deleting your account for security.";
        }
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1C),
        title: const Text("Delete Account?", style: TextStyle(color: Colors.white)),
        content: const Text(
          "This action is permanent and cannot be undone. All your data will be removed.",
          style: TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel", style: TextStyle(color: Colors.lightGreenAccent))),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteAccount();
            },
            child: const Text("Delete", style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  Future<void> _updateName(String newName) async {
    if (newName.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Name cannot be empty")));
      return;
    }
    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.currentUser?.updateDisplayName(newName.trim());
      await FirebaseAuth.instance.currentUser?.reload();
      _loadUserData(); 
      if (mounted) Navigator.of(context).pop(); 
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showEditProfileSheet() {
    final TextEditingController nameController = TextEditingController(text: displayName.contains("@") ? "" : displayName);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1C1C1C),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            left: 20, right: 20, top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Edit Profile Name", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              TextField(
                controller: nameController,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDecoration("Full Name", Icons.person),
              ),
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.lightGreenAccent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                  ),
                  onPressed: _isLoading ? null : () {
                    setSheetState(() => _isLoading = true);
                    _updateName(nameController.text).then((_) {
                      if (mounted) setSheetState(() => _isLoading = false);
                    });
                  },
                  child: _isLoading 
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2)) 
                    : const Text("Save Changes", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: Colors.lightGreenAccent),
      labelStyle: const TextStyle(color: Colors.grey),
      filled: true,
      fillColor: const Color(0xFF2C2C2C),
      enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.transparent), borderRadius: BorderRadius.circular(12)),
      focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.lightGreenAccent), borderRadius: BorderRadius.circular(12)),
    );
  }

  Widget _buildAvatarImage() {
    if (_avatarData == null) {
      return const Icon(Icons.person, color: Colors.black, size: 35);
    } else if (_avatarData!.startsWith("base64:")) {
      String base64Str = _avatarData!.replaceAll("base64:", "");
      return ClipOval(
        child: Image.memory(
          base64Decode(base64Str),
          fit: BoxFit.cover,
          width: 60,
          height: 60,
        ),
      );
    } else if (_avatarData!.startsWith("emoji:")) {
      String emoji = _avatarData!.replaceAll("emoji:", "");
      return Text(emoji, style: const TextStyle(fontSize: 35));
    }
    return const Icon(Icons.person, color: Colors.black, size: 35);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text("Profile", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        automaticallyImplyLeading: false, 
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFF1C1C1C), borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _showAvatarSelectionSheet,
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 35, 
                          backgroundColor: Colors.lightGreenAccent, 
                          child: _buildAvatarImage(), 
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(color: Colors.black, shape: BoxShape.circle),
                            child: const Icon(Icons.camera_alt, color: Colors.lightGreenAccent, size: 14),
                          ),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(displayName, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(displayEmail, style: const TextStyle(color: Colors.grey, fontSize: 14)),
                      ],
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.edit, color: Colors.lightGreenAccent), onPressed: _showEditProfileSheet),
                ],
              ),
            ),
            const SizedBox(height: 20),

            _buildListTile(Icons.leaderboard, "Weekly Leaderboard", color: Colors.amber, onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const LeaderboardPage()));
            }),
            
            _buildListTile(Icons.phone, "Contact Us", onTap: () => _makePhoneCall("+918401754412")), 
            
            _buildListTile(Icons.info_outline, "About Us", onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const AboutPage()));
            }),
            
            _buildListTile(Icons.feedback_outlined, "Give Feedback", onTap: _showFeedbackDialog),

            _buildListTile(Icons.share, "Share App", onTap: () => Share.share('Check out WasteWise! Manage your waste and earn rewards. ♻️')),
            
            const Divider(color: Color(0xFF333333), height: 30, thickness: 1),

            ListTile(
              leading: const Icon(Icons.logout, color: Colors.white),
              title: const Text("Logout", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
              onTap: () async {
                await FirebaseAuth.instance.signOut();
                if (mounted) {
                   Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const LoginPage()), (route) => false);
                }
              },
            ),

            ListTile(
              leading: const Icon(Icons.delete_forever, color: Colors.redAccent),
              title: const Text("Delete Account", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w500)),
              onTap: _showDeleteConfirmation,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListTile(IconData icon, String title, {VoidCallback? onTap, Color? color}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: const Color(0xFF1C1C1C), borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(icon, color: color ?? Colors.lightGreenAccent),
        title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}