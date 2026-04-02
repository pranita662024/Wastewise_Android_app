import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  // --- Dynamic Functions ---

  // 1. Launches the default email app (UPDATED FIX)
  Future<void> _launchEmail(BuildContext context) async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: 'pranitashirsekar22@gmail.com',
      query: 'subject=Inquiry from WasteWise App', // Optional pre-filled subject
    );
    
    try {
      // Force launch the external email app directly
      await launchUrl(emailUri, mode: LaunchMode.externalApplication);
    } catch (e) {
      // If it fails (like on an emulator), show a helpful fallback message
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("No email app found. Please email: pranitashirsekar22@gmail.com"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  // 2. Shows Interactive FAQs in a Bottom Sheet
  void _showFAQsBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1C1C1C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        builder: (context, scrollController) => Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(20.0),
              child: Text("Frequently Asked Questions", 
                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _buildFAQItem(
                    "How do I earn reward points?", 
                    "You earn points by logging your daily recycling activities through the app. Make sure to categorize your waste correctly!"
                  ),
                  _buildFAQItem(
                    "How does the AI classification work?", 
                    "Simply upload a photo of your waste, and our integrated AI will analyze the image to tell you exactly which bin it belongs in."
                  ),
                  _buildFAQItem(
                    "Can I redeem my points for real items?", 
                    "Yes! You can use your points in the rewards section to claim eco-friendly products and discounts."
                  ),
                  _buildFAQItem(
                    "Is my personal data secure?", 
                    "Absolutely. WasteWise uses secure Firebase authentication and database protocols to keep your information safe."
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 3. Shows Terms & Conditions in a Bottom Sheet
  void _showTermsBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1C1C1C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        builder: (context, scrollController) => Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Terms & Conditions", 
                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () => Navigator.pop(context),
                  )
                ],
              ),
              const Divider(color: Colors.white24),
              const SizedBox(height: 10),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  child: const Text(
                    "Welcome to WasteWise. By using this application, you agree to the following terms:\n\n"
                    "1. Usage of App:\nUsers must use the application responsibly for tracking and managing waste. Any fraudulent logging of recycling to earn points will result in an account ban.\n\n"
                    "2. AI Features:\nThe AI classification tool is an assistant, not a definitive authority. Always double-check local recycling guidelines if you are unsure.\n\n"
                    "3. Rewards:\nReward availability may change at any time. Points have no cash value outside of the WasteWise ecosystem.\n\n"
                    "4. Privacy:\nWe do not sell your personal data. Images uploaded for classification are processed securely.\n\n"
                    "By continuing to use WasteWise, you consent to these terms and our general privacy policy.",
                    style: TextStyle(color: Colors.white70, fontSize: 15, height: 1.6),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, 
      appBar: AppBar(
        backgroundColor: const Color(0xFF1C1C1C),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "About Us",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 1. App Logo / Icon Section
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.lightGreenAccent.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.eco_rounded,
                color: Colors.lightGreenAccent,
                size: 64,
              ),
            ),
            const SizedBox(height: 16),

            // 2. App Title & Version
            const Text(
              "WasteWise",
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              "Version 1.0.0",
              style: TextStyle(color: Colors.white54, fontSize: 14),
            ),
            const SizedBox(height: 40),

            // 3. Mission Statement
            _buildSectionTitle("Our Mission"),
            const SizedBox(height: 12),
            const Text(
              "WasteWise is an eco-friendly recycling platform designed to help users manage "
              "waste responsibly, earn meaningful rewards, and actively contribute to a cleaner, "
              "greener environment. We believe that recycling should be simple, accessible, and rewarding.",
              style: TextStyle(color: Colors.white70, fontSize: 16, height: 1.6),
            ),
            const SizedBox(height: 32),

            // 4. Key Features
            _buildSectionTitle("What We Do"),
            const SizedBox(height: 16),
            _buildFeatureItem(
              icon: Icons.recycling, 
              title: "Smart Waste Management", 
              subtitle: "Learn how to categorize and separate waste easily."
            ),
            _buildFeatureItem(
              icon: Icons.card_giftcard, 
              title: "Earn Rewards", 
              subtitle: "Collect points for every successful recycle you make."
            ),
            const SizedBox(height: 20),

            // 5. Contact Section (Dynamic Email)
            _buildSectionTitle("Contact Us"),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => _launchEmail(context),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1C1C1C),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white10),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.email_outlined, color: Colors.lightGreenAccent),
                    SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        "pranitashirsekar22@gmail.com",
                        style: TextStyle(color: Colors.white, fontSize: 15, decoration: TextDecoration.underline),
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 16),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            // 6. Dynamic Support Links (FAQs & Terms)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1C1C1C),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      side: const BorderSide(color: Colors.white10)
                    ),
                    icon: const Icon(Icons.help_outline, color: Colors.lightGreenAccent, size: 20),
                    label: const Text("Browse FAQs"),
                    onPressed: () => _showFAQsBottomSheet(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1C1C1C),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      side: const BorderSide(color: Colors.white10)
                    ),
                    icon: const Icon(Icons.gavel, color: Colors.lightGreenAccent, size: 20),
                    label: const Text("Terms & Cond."),
                    onPressed: () => _showTermsBottomSheet(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 40),

            // 7. Footer
            const Divider(color: Colors.white24),
            const SizedBox(height: 16),
            const Text(
              "© 2026 WasteWise Inc.\nMaking the world cleaner, one tap at a time.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38, fontSize: 12, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  // --- HELPER WIDGETS ---
  
  Widget _buildSectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.lightGreenAccent,
          fontSize: 18,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildFeatureItem({required IconData icon, required String title, required String subtitle}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1C1C1C),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.lightGreenAccent, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.white54, fontSize: 14, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Helper widget for the interactive FAQ Bottom Sheet
  Widget _buildFAQItem(String question, String answer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF2C2C2C),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ExpansionTile(
        iconColor: Colors.lightGreenAccent,
        collapsedIconColor: Colors.white54,
        title: Text(question, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
            child: Text(
              answer,
              style: const TextStyle(color: Colors.white70, height: 1.5),
            ),
          )
        ],
      ),
    );
  }
}