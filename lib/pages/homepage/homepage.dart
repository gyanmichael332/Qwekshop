import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../cart/carts.dart';
import '../cart/homepage.dart';
import '../categories/homepage.dart';
import '../myaccount/homepage.dart';
import '../myaccount/myorders/homepage.dart';
import 'hometab.dart';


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
}

// ═══════════════════════════════════════════════════════════════════════
//  HOMEPAGE  (main shell)
// ═══════════════════════════════════════════════════════════════════════
class Homepage extends StatefulWidget {
  const Homepage({super.key});

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage>
    with SingleTickerProviderStateMixin {
  // ── Existing (unchanged) ─────────────────────────────────────────────
  final CartService _cartService = CartService();
  int _currentIndex = 0;

  // ── New: tab animation ────────────────────────────────────────────────
  late AnimationController _fadeCtrl;
  late Animation<double>   _fadeAnim;

  // ── Nav config ────────────────────────────────────────────────────────
  static const _navItems = [
    _NavItem(Icons.home_rounded,         Icons.home_outlined,         'Home'),
    _NavItem(Icons.grid_view_rounded,    Icons.grid_view_outlined,    'Categories'),
    _NavItem(Icons.shopping_bag_rounded, Icons.shopping_bag_outlined, 'Cart'),
    _NavItem(Icons.receipt_long_rounded, Icons.receipt_long_outlined, 'Orders'),
    _NavItem(Icons.person_rounded,       Icons.person_outline_rounded,'Account'),
  ];

  // Pages (existing, unchanged)
  static const _pages = [
    Hometab(),
    Categories(),
    Carts(),
    OrdersPage(),
    Accounts(),
  ];

  // ════════════════════════════════════════════════════════════════════
  //  Lifecycle
  // ════════════════════════════════════════════════════════════════════
  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 180));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeIn);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  void _onTabTap(int index) {
    if (index == _currentIndex) return;
    HapticFeedback.selectionClick();   // subtle tap feedback
    _fadeCtrl.forward(from: 0);
    setState(() => _currentIndex = index);
  }

  // ════════════════════════════════════════════════════════════════════
  //  BUILD
  // ════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid;

    // Hide AppBar on pages that have their own SliverAppBar
    final bool showAppBar = _currentIndex == 0;

    return Scaffold(
      

      backgroundColor: _K.bg,
      extendBody: true,
      appBar: showAppBar ? _buildAppBar(userId) : null,
      body: FadeTransition(
        opacity: _fadeAnim,
        child: _pages[_currentIndex],
      ),
      bottomNavigationBar: _buildBottomNav(userId),
    );
  }

  // ── AppBar (shown only on Home tab) ──────────────────────────────────
  PreferredSizeWidget _buildAppBar(String? userId) {
    return AppBar(
      backgroundColor: _K.green,
      elevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      title: Row(
        children: [
          // Logo mark (new)
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.storefront_rounded,
                color: _K.white, size: 18),
          ),
          const SizedBox(width: 10),
          const Text(
            "QWEKGET",
            style: TextStyle(
              color: _K.white,
              fontWeight: FontWeight.bold,
              fontSize: 17,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
      actions: [
        // Search shortcut (new)
        IconButton(
          icon: const Icon(Icons.search_rounded,
              color: _K.white, size: 22),
          onPressed: () {},
        ),
        // Cart badge (existing logic preserved)
        if (userId != null)
          StreamBuilder<QuerySnapshot>(
            stream: _cartService.getCartStream(userId),
            builder: (context, snapshot) {
              final count = snapshot.data?.docs.length ?? 0;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    icon: const Icon(Icons.shopping_bag_outlined,
                        color: _K.white, size: 22),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const Carts()),
                    ),
                  ),
                  if (count > 0)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: _K.green, width: 1.5),
                        ),
                        constraints: const BoxConstraints(
                            minWidth: 16, minHeight: 16),
                        child: Text(
                          '$count',
                          style: const TextStyle(
                              color: _K.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        const SizedBox(width: 4),
      ],
    );
  }

  // ── Bottom nav bar ────────────────────────────────────────────────────
  Widget _buildBottomNav(String? userId) {
    return Container(
      decoration: BoxDecoration(
        color: _K.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: _K.green.withOpacity(0.10),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(_navItems.length, (index) {
              return _buildNavItem(index, userId);
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, String? userId) {
    final selected = _currentIndex == index;
    final item     = _navItems[index];
    final isCart   = index == 2;

    return GestureDetector(
      onTap: () => _onTabTap(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: EdgeInsets.symmetric(
            horizontal: selected ? 16 : 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? _K.greenSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Cart badge overlay (existing logic, new style)
            isCart && userId != null
                ? StreamBuilder<QuerySnapshot>(
              stream: _cartService.getCartStream(userId),
              builder: (_, snap) {
                final cnt = snap.data?.docs.length ?? 0;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      selected
                          ? item.activeIcon
                          : item.inactiveIcon,
                      color: selected
                          ? _K.green
                          : Colors.grey.shade400,
                      size: selected ? 26 : 23,
                    ),
                    if (cnt > 0)
                      Positioned(
                        right: -5,
                        top: -5,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.redAccent,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: _K.white, width: 1.2),
                          ),
                          constraints: const BoxConstraints(
                              minWidth: 14, minHeight: 14),
                          child: Text(
                            '$cnt',
                            style: const TextStyle(
                                color: _K.white,
                                fontSize: 8,
                                fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                );
              },
            )
                : Icon(
              selected ? item.activeIcon : item.inactiveIcon,
              color:
              selected ? _K.green : Colors.grey.shade400,
              size: selected ? 26 : 23,
            ),

            // Label (only shown when selected)
            if (selected) ...[
              const SizedBox(width: 6),
              Text(
                item.label,
                style: const TextStyle(
                  color: _K.green,
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Nav item data class ───────────────────────────────────────────────
class _NavItem {
  final IconData activeIcon;
  final IconData inactiveIcon;
  final String   label;
  const _NavItem(this.activeIcon, this.inactiveIcon, this.label);
}