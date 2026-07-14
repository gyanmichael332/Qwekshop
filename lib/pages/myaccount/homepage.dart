import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';


// ─────────────────────────────────────────────
//  Theme constants
// ─────────────────────────────────────────────
class _K {
  static const Color green        = Color(0xFF1B8A4A);
  static const Color greenDark    = Color(0xFF145F34);
  static const Color greenLight   = Color(0xFF4CAF50);
  static const Color greenSurface = Color(0xFFE8F5E9);
  static const Color white        = Colors.white;
  static const Color bg           = Color(0xFFF4FAF5);
  static const Color textDark     = Color(0xFF1A2F1E);
  static const Color textMid      = Color(0xFF4E6B52);
}

// ═══════════════════════════════════════════════════════════════════════
//  ACCOUNTS PAGE
// ═══════════════════════════════════════════════════════════════════════
class Accounts extends StatefulWidget {
  const Accounts({super.key});

  @override
  State<Accounts> createState() => _AccountsState();
}

class _AccountsState extends State<Accounts> {
  // ── Existing (unchanged) ─────────────────────────────────────────────
  final User? currentUser = FirebaseAuth.instance.currentUser;

  // ── Build ────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(

      backgroundColor: _K.bg,
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser?.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: _K.green));
          }

          final userData =
              snapshot.data!.data() as Map<String, dynamic>? ?? {};

          return CustomScrollView(
            slivers: [
              _buildSliverHeader(userData),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20),

                      // Stats row (new)
                      _buildStatsRow(userData),

                      const SizedBox(height: 24),

                      // Account Settings section
                      _sectionLabel("Account Settings"),
                      const SizedBox(height: 10),
                      _buildSettingsCard([
                        _settingsTile(
                          icon: Icons.person_outline_rounded,
                          title: "Edit Profile",
                          subtitle: "Update your name, photo & info",
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => Container()),
                          ),
                        ),
                        _divider(),
                        _settingsTile(
                          icon: Icons.location_on_outlined,
                          title: "Delivery Address",
                          subtitle: "Manage your saved addresses",
                          onTap: () {},
                        ),
                        _divider(),
                        _settingsTile(
                          icon: Icons.notifications_none_rounded,
                          title: "Notifications",
                          subtitle: "Push & email preferences",
                          onTap: () {},
                        ),
                      ]),

                      const SizedBox(height: 20),

                      _sectionLabel("Support"),
                      const SizedBox(height: 10),
                      _buildSettingsCard([
                        _settingsTile(
                          icon: Icons.help_outline_rounded,
                          title: "Help & FAQ",
                          subtitle: "Common questions & answers",
                          onTap: () {},
                        ),
                        _divider(),
                        _settingsTile(
                          icon: Icons.chat_bubble_outline_rounded,
                          title: "Contact Us",
                          subtitle: "Chat, call or email us",
                          onTap: () {},
                        ),
                        _divider(),
                        _settingsTile(
                          icon: Icons.star_outline_rounded,
                          title: "Rate the App",
                          subtitle: "Love the app? Leave a review",
                          onTap: () {},
                        ),
                      ]),

                      const SizedBox(height: 20),

                      _sectionLabel("Legal"),
                      const SizedBox(height: 10),
                      _buildSettingsCard([
                        _settingsTile(
                          icon: Icons.privacy_tip_outlined,
                          title: "Privacy Policy",
                          onTap: () {},
                        ),
                        _divider(),
                        _settingsTile(
                          icon: Icons.description_outlined,
                          title: "Terms & Conditions",
                          onTap: () {},
                        ),
                      ]),

                      const SizedBox(height: 24),

                      // Logout (existing logic preserved)
                      _buildLogoutButton(context),

                      const SizedBox(height: 10),

                      // App version (new)
                      Center(
                        child: Text(
                          "Version 1.0.0",
                          style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade400),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ── Collapsible profile header ───────────────────────────────────────
  SliverAppBar _buildSliverHeader(Map<String, dynamic> userData) {
    final name   = userData['fullName'] ?? 'User Name';
    final email  = userData['email'] ?? 'No email';
    final photo  = userData['profileImage'] ?? '';
    final phone  = userData['phoneNumber'] ?? '';

    return SliverAppBar(
      expandedHeight: 240,
      pinned: true,
      backgroundColor: _K.green,
      elevation: 0,
      iconTheme: const IconThemeData(color: _K.white),
      title: const Text(
        "My Account",
        style: TextStyle(
            color: _K.white,
            fontWeight: FontWeight.bold,
            fontSize: 17),
      ),
      centerTitle: true,
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_K.greenDark, _K.greenLight],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 40),
                // Avatar
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 46,
                      backgroundColor: Colors.white24,
                      backgroundImage: photo.isNotEmpty
                          ? NetworkImage(photo)
                          : null,
                      child: photo.isEmpty
                          ? Text(
                        name.isNotEmpty
                            ? name[0].toUpperCase()
                            : 'U',
                        style: const TextStyle(
                            color: _K.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold),
                      )
                          : null,
                    ),
                    // Edit badge (new)
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => Container()),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: _K.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.edit_rounded,
                              size: 14, color: _K.green),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  name,
                  style: const TextStyle(
                      color: _K.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 3),
                Text(
                  email,
                  style: const TextStyle(
                      color: Colors.white70, fontSize: 13),
                ),
                if (phone.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    phone,
                    style: const TextStyle(
                        color: Colors.white60, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Stats row (new) ──────────────────────────────────────────────────
  Widget _buildStatsRow(Map<String, dynamic> userData) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('userId', isEqualTo: currentUser?.uid)
          .snapshots(),
      builder: (context, snap) {
        final orders    = snap.data?.docs ?? [];
        final total     = orders.length;
        final completed = orders
            .where((d) =>
        (d.data() as Map)['status'] == 'completed')
            .length;
        final pending   = orders
            .where((d) =>
        (d.data() as Map)['status'] == 'pending')
            .length;

        return Row(
          children: [
            _statCard('Total Orders', '$total',
                Icons.receipt_long_outlined, _K.green),
            const SizedBox(width: 10),
            _statCard('Completed', '$completed',
                Icons.check_circle_outline_rounded, Colors.teal),
            const SizedBox(width: 10),
            _statCard('Pending', '$pending',
                Icons.hourglass_top_rounded, Colors.orange),
          ],
        );
      },
    );
  }

  Widget _statCard(
      String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: _K.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
                color: _K.green.withOpacity(0.07),
                blurRadius: 8,
                offset: const Offset(0, 3))
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: color),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                  fontSize: 10,
                  color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // ── Section label ─────────────────────────────────────────────────────
  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: _K.textDark,
          letterSpacing: 0.2),
    );
  }

  // ── Settings card container ───────────────────────────────────────────
  Widget _buildSettingsCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: _K.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: _K.green.withOpacity(0.07),
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: Column(children: children),
    );
  }

  // ── Settings tile (existing logic rebuilt) ───────────────────────────
  Widget _settingsTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
    Color? iconColor,
    Color? titleColor,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: (iconColor ?? _K.green).withOpacity(0.10),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon,
            color: iconColor ?? _K.green, size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: titleColor ?? _K.textDark),
      ),
      subtitle: subtitle != null
          ? Text(subtitle,
          style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade400))
          : null,
      trailing: Icon(Icons.arrow_forward_ios_rounded,
          size: 13, color: Colors.grey.shade300),
    );
  }

  Widget _divider() =>
      Divider(height: 1, indent: 56, color: Colors.green.shade50);

  // ── Logout button (existing logic preserved) ────────────────────────
  Widget _buildLogoutButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        onPressed: () async {
          final confirm = await showDialog<bool>(
            context: context,
            builder: (_) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18)),
              title: const Text("Log Out",
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _K.textDark)),
              content: const Text(
                  "Are you sure you want to log out?",
                  style: TextStyle(color: Colors.grey)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: TextButton.styleFrom(
                      foregroundColor: _K.green),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    foregroundColor: _K.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text("Log Out"),
                ),
              ],
            ),
          );
          if (confirm == true) {
            await FirebaseAuth.instance.signOut(); // existing logic
          }
        },
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.redAccent,
          side: const BorderSide(color: Colors.redAccent),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
        ),
        icon: const Icon(Icons.logout_rounded, size: 18),
        label: const Text(
          "Log Out",
          style: TextStyle(
              fontWeight: FontWeight.bold, fontSize: 15),
        ),
      ),
    );
  }

  // ── Existing _statusChip (kept for backwards compat) ─────────────────
  Widget _statusChip(String status) {
    Color color;
    switch (status.toLowerCase()) {
      case 'delivered':
        color = Colors.green;
        break;
      case 'pending':
        color = Colors.orange;
        break;
      case 'cancelled':
        color = Colors.red;
        break;
      default:
        color = Colors.grey;
    }
    return Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12)),
      child: Text(status,
          style: TextStyle(color: color, fontSize: 12)),
    );
  }
}