import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class FollowSeller extends StatefulWidget {
  const FollowSeller({super.key});

  @override
  State<FollowSeller> createState() => _FollowSellerState();
}

class _FollowSellerState extends State<FollowSeller> {
  // Social media links
  final Map<String, dynamic> socialLinks = {
    "TikTok": {
      "color": Colors.black,
      "icon": Icons.music_note,
      "url": "https://www.tiktok.com/@yourusername"
    },
    "Instagram": {
      "color": Color(0xFFE1306C),
      "icon": Icons.camera_alt,
      "url": "https://www.instagram.com/yourusername"
    },
    "YouTube": {
      "color": Colors.red,
      "icon": Icons.play_circle_fill,
      "url": "https://www.youtube.com/@yourusername"
    },
    "WhatsApp": {
      "color": Color(0xFF25D366),
      "icon": Icons.chat,
      "url": "https://wa.me/yourwhatsapplink"
    },
  };

  // Function to open links
  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      throw "Could not launch $url";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("Follow Seller"),
        centerTitle: true,
        backgroundColor: Colors.orange,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: socialLinks.entries.map((entry) {
          return GestureDetector(
            onTap: () => _launchURL(entry.value["url"]),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              margin: const EdgeInsets.symmetric(vertical: 10),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 12),
                leading: CircleAvatar(
                  radius: 26,
                  backgroundColor: entry.value["color"],
                  child: Icon(
                    entry.value["icon"],
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                title: Text(
                  entry.key,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
                subtitle: Text("Follow us on ${entry.key}"),
                trailing: const Icon(Icons.arrow_forward_ios, size: 18),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
