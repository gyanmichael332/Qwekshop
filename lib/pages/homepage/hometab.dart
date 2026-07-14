import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../categories/homepage.dart';

// ─────────────────────────────────────────────
//  Theme constants – green & white palette
// ─────────────────────────────────────────────
class _K {
  static const Color green       = Color(0xFF1B8A4A);   // primary
  static const Color greenDark   = Color(0xFF145F34);   // pressed / AppBar
  static const Color greenLight  = Color(0xFF4CAF50);   // accent
  static const Color greenSurface= Color(0xFFE8F5E9);   // background tints
  static const Color white       = Colors.white;
  static const Color textDark    = Color(0xFF1A2F1E);
  static const Color textMid     = Color(0xFF4E6B52);
  static const Color textLight   = Color(0xFF8FAF93);
}

class Hometab extends StatefulWidget {
  const Hometab({super.key});

  @override
  State<Hometab> createState() => _HometabState();
}

class _HometabState extends State<Hometab> {

  // ── Existing state (unchanged) ───────────────────────────────────────
  String searchQuery = "";
  final TextEditingController searchController = TextEditingController();
  String? firstName;
  String? profileImage;

  // ── New state ────────────────────────────────────────────────────────
  int _currentBanner = 0;
  late final PageController _bannerCtrl;
  Timer? _bannerTimer;
  Timer? _flashTimer;

  final Set<String> _wishlist   = {};
  int  _cartCount               = 0;
  String _selectedCategory      = "All";
  Duration _flashRemaining      = const Duration(hours: 5, minutes: 42, seconds: 10);

  // ── Static data ──────────────────────────────────────────────────────
  static const _categories = ["All","Shoes","Clothes","Electronics","Bags","Beauty"];

  static const _banners = [
    {
      'title'   : 'Flash Sale Today!',
      'subtitle': 'Up to 70% off selected items',
      'cta'     : 'Shop Now',
      'top'     : Color(0xFF1B8A4A),
      'bot'     : Color(0xFF4CAF50),
      'icon'    : Icons.flash_on_rounded,
    },
    {
      'title'   : 'New Arrivals',
      'subtitle': 'Fresh styles just landed',
      'cta'     : 'Explore',
      'top'     : Color(0xFF145F34),
      'bot'     : Color(0xFF388E3C),
      'icon'    : Icons.new_releases_rounded,
    },
    {
      'title'   : 'Free Delivery',
      'subtitle': 'On all orders above GHS 200',
      'cta'     : 'Order Now',
      'top'     : Color(0xFF2E7D32),
      'bot'     : Color(0xFF66BB6A),
      'icon'    : Icons.local_shipping_rounded,
    },
  ];

  // ════════════════════════════════════════════════════════════════════
  //  Lifecycle
  // ════════════════════════════════════════════════════════════════════
  @override
  void initState() {
    super.initState();
    _loadUserData();    // existing
    _loadCartCount();   // new

    _bannerCtrl = PageController();

    // Auto-rotate banner every 4 s
    _bannerTimer = Timer.periodic(const Duration(seconds: 90), (_) {
      if (!_bannerCtrl.hasClients) return;
      final next = (_currentBanner + 1) % _banners.length;
      _bannerCtrl.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
      if (mounted) setState(() => _currentBanner = next);
    });

    // Flash-sale countdown
    _flashTimer = Timer.periodic(const Duration(seconds: 100), (_) {
      if (_flashRemaining.inSeconds > 0 && mounted) {
        setState(() => _flashRemaining -= const Duration(seconds: 100));
      }
    });
  }

  @override
  void dispose() {
    _bannerCtrl.dispose();
    _bannerTimer?.cancel();
    _flashTimer?.cancel();
    searchController.dispose();
    super.dispose();
  }

  // ════════════════════════════════════════════════════════════════════
  //  Existing methods (logic untouched)
  // ════════════════════════════════════════════════════════════════════
  Future<void> _loadUserData() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      if (doc.exists && mounted) {
        setState(() {
          firstName    = doc['fullName'] ?? 'User';
          profileImage = doc['profileImage'];
        });
      }
    }
  }

  String _getGreeting() {
    final h = DateTime.now().hour;
    if (h < 12) return "Good Morning";
    if (h < 17) return "Good Afternoon";
    return "Good Evening";
  }

  Stream<QuerySnapshot> _searchProducts() {
    if (searchQuery.isEmpty) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('All Products')
        .where('productName', isGreaterThanOrEqualTo: searchQuery)
        .where('productName', isLessThanOrEqualTo: "$searchQuery\uf8ff")
        .snapshots();
  }

  // ════════════════════════════════════════════════════════════════════
  //  New helper methods
  // ════════════════════════════════════════════════════════════════════

  /// Listen to cart collection for real-time badge count
  void _loadCartCount() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('cart')
        .snapshots()
        .listen((snap) {
      if (mounted) setState(() => _cartCount = snap.docs.length);
    });
  }

  void _toggleWishlist(String productId) =>
      setState(() => _wishlist.contains(productId)
          ? _wishlist.remove(productId)
          : _wishlist.add(productId));

  String _fmtPrice(dynamic price) {
    if (price is num) return price.toStringAsFixed(2);
    return double.tryParse(price.toString())?.toStringAsFixed(2) ?? '0.00';
  }

  String _fmtDuration(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return "${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}";
  }

  Stream<QuerySnapshot> _filteredProducts() {
    final ref = FirebaseFirestore.instance.collection('All Products');
    if (_selectedCategory == "All") {
      return ref.where('popular', isEqualTo: true).snapshots();
    }
    return ref.where('category', isEqualTo: _selectedCategory).snapshots();
  }

  // ════════════════════════════════════════════════════════════════════
  //  BUILD
  // ════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FAF5),
      body: NestedScrollView(
        headerSliverBuilder: (ctx, _) => [_buildSliverAppBar()],
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSearchBar(),
              const SizedBox(height: 16),
              if (searchQuery.isNotEmpty) ...[
                _buildSearchResults(),
              ] else ...[
                _buildBannerCarousel(),
                const SizedBox(height: 20),
                _buildCategoryChips(),
                const SizedBox(height: 20),
                _buildSectionHeader(),
                const SizedBox(height: 12),
                _buildProductGrid(),
                const SizedBox(height: 28),
                _buildNewArrivals(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ────────────────────────────────────────────
  //  App bar
  // ────────────────────────────────────────────
  SliverAppBar _buildSliverAppBar() {
    return SliverAppBar(
      backgroundColor: _K.green,
      expandedHeight: 72,
      floating: true,
      snap: true,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                // Avatar
                CircleAvatar(
                  radius: 22,
                  backgroundColor: _K.greenLight,
                  backgroundImage: (profileImage != null && profileImage!.isNotEmpty)
                      ? NetworkImage(profileImage!)
                      : null,
                  child: (profileImage == null || profileImage!.isEmpty)
                      ? Text(
                    (firstName ?? 'U')[0].toUpperCase(),
                    style: const TextStyle(
                        color: _K.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16),
                  )
                      : null,
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _getGreeting(),
                      style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white70,
                          fontWeight: FontWeight.w400),
                    ),
                    Text(
                      firstName ?? 'Loading...',
                      style: const TextStyle(
                          fontSize: 16,
                          color: _K.white,
                          fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const Spacer(),
                // Notification bell
                IconButton(
                  icon: const Icon(Icons.notifications_none_rounded,
                      color: _K.white, size: 24),
                  onPressed: () {},
                ),
                // Cart with badge
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.shopping_bag_outlined,
                          color: _K.white, size: 24),
                      onPressed: () {/* navigate to cart */},
                    ),
                    if (_cartCount > 0)
                      Positioned(
                        right: 4,
                        top: 4,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.redAccent,
                            shape: BoxShape.circle,
                            border: Border.all(color: _K.green, width: 1.5),
                          ),
                          constraints:
                          const BoxConstraints(minWidth: 16, minHeight: 16),
                          child: Text(
                            '$_cartCount',
                            style: const TextStyle(
                                color: _K.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ────────────────────────────────────────────
  //  Search bar (existing logic preserved)
  // ────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: _K.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: _K.green.withOpacity(0.10),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: TextField(
        controller: searchController,
        decoration: InputDecoration(
          icon: const Icon(Icons.search_rounded, color: _K.green),
          hintText: 'Search for products...',
          hintStyle:
          TextStyle(color: Colors.grey.shade400, fontSize: 14),
          border: InputBorder.none,
          suffixIcon: searchQuery.isNotEmpty
              ? IconButton(
            icon: Icon(Icons.close_rounded,
                color: Colors.grey.shade400, size: 18),
            onPressed: () {
              searchController.clear();
              setState(() => searchQuery = "");
            },
          )
              : null,
        ),
        onChanged: (v) => setState(() => searchQuery = v.trim()),
      ),
    );
  }

  // ────────────────────────────────────────────
  //  Auto-sliding banner carousel (new)
  // ────────────────────────────────────────────
  Widget _buildBannerCarousel() {
    return Column(
      children: [
        SizedBox(
          height: 158,
          child: PageView.builder(
            controller: _bannerCtrl,
            onPageChanged: (i) => setState(() => _currentBanner = i),
            itemCount: _banners.length,
            itemBuilder: (_, idx) {
              final b = _banners[idx];
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [b['top'] as Color, b['bot'] as Color],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 12, 18),
                  child: Row(
                    children: [
                      // Text + CTA
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              b['title'] as String,
                              style: const TextStyle(
                                  color: _K.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.2),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              b['subtitle'] as String,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 12.5),
                            ),
                            const SizedBox(height: 14),
                            ElevatedButton(
                              onPressed: () {},
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _K.white,
                                foregroundColor: _K.green,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 18, vertical: 8),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20)),
                              ),
                              child: Text(
                                b['cta'] as String,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 12.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Decorative icon
                      Icon(
                        b['icon'] as IconData,
                        size: 80,
                        color: Colors.white.withOpacity(0.18),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        // Dot indicators
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_banners.length, (i) {
            final active = _currentBanner == i;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: active ? 22 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: active ? _K.green : Colors.green.shade200,
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ],
    );
  }

  // ────────────────────────────────────────────
  //  Category chips (new)
  // ────────────────────────────────────────────
  Widget _buildCategoryChips() {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final cat = _categories[i];
          final sel = _selectedCategory == cat;
          return GestureDetector(
            onTap: () => setState(() => _selectedCategory = cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: sel ? _K.green : _K.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: sel ? _K.green : Colors.green.shade200),
                boxShadow: sel
                    ? [
                  BoxShadow(
                      color: _K.green.withOpacity(0.28),
                      blurRadius: 8,
                      offset: const Offset(0, 3))
                ]
                    : [],
              ),
              child: Text(
                cat,
                style: TextStyle(
                  color: sel ? _K.white : _K.green,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ────────────────────────────────────────────
  //  Section header with flash countdown (new)
  // ────────────────────────────────────────────
  Widget _buildSectionHeader() {
    return Row(
      children: [
        const Icon(Icons.local_fire_department_rounded,
            color: Colors.orange, size: 20),
        const SizedBox(width: 5),
        Text(
          _selectedCategory == "All" ? "Flash Deals" : _selectedCategory,
          style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: _K.textDark),
        ),
        const Spacer(),
        if (_selectedCategory == "All")
          Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.orange.shade200),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.timer_outlined,
                    size: 13, color: Colors.orange),
                const SizedBox(width: 4),
                Text(
                  _fmtDuration(_flashRemaining),
                  style: const TextStyle(
                      color: Colors.orange,
                      fontSize: 12,
                      fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ────────────────────────────────────────────
  //  Product grid (existing logic, new styling)
  // ────────────────────────────────────────────
  Widget _buildProductGrid() {
    return StreamBuilder<QuerySnapshot>(
      stream: _filteredProducts(),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return _loadingGrid();
        }
        if (!snap.hasData || snap.data!.docs.isEmpty) {
          return _emptyState("No products found");
        }
        final docs = snap.data!.docs;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate:
          const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisExtent: 248,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: docs.length,
          itemBuilder: (ctx, i) {
            final doc     = docs[i];
            final product = doc.data() as Map<String, dynamic>;
            final id      = doc.id;
            final price   = _fmtPrice(product['price']);
            final liked   = _wishlist.contains(id);

            return GestureDetector(
              onTap: () => _pushDetails(ctx, id, product),
              child: Container(
                decoration: BoxDecoration(
                  color: _K.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: _K.green.withOpacity(0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 4)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Image with overlays
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(16)),
                          child: _productImage(product, 128),
                        ),
                        // Wishlist heart
                        Positioned(
                          top: 7,
                          right: 7,
                          child: GestureDetector(
                            onTap: () => _toggleWishlist(id),
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: _K.white.withOpacity(0.90),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.black12,
                                      blurRadius: 4)
                                ],
                              ),
                              child: Icon(
                                liked
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                size: 15,
                                color: liked ? Colors.redAccent : Colors.grey,
                              ),
                            ),
                          ),
                        ),
                        // HOT badge
                        if (product['popular'] == true)
                          Positioned(
                            top: 7,
                            left: 7,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.orange,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'HOT',
                                style: TextStyle(
                                    color: _K.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5),
                              ),
                            ),
                          ),
                      ],
                    ),
                    // Info
                    Padding(
                      padding: const EdgeInsets.fromLTRB(9, 8, 9, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product['productName'] ?? '',
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: _K.textDark),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            "GHS $price",
                            style: const TextStyle(
                                fontSize: 13,
                                color: _K.green,
                                fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 7),
                          SizedBox(
                            width: double.infinity,
                            height: 34,
                            child: ElevatedButton(
                              onPressed: () => _pushDetails(ctx, id, product),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _K.green,
                                foregroundColor: _K.white,
                                elevation: 0,
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                              child: const Text(
                                "View Details",
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ────────────────────────────────────────────
  //  New Arrivals horizontal list (new)
  // ────────────────────────────────────────────
  Widget _buildNewArrivals() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              "New Arrivals",
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: _K.textDark),
            ),
            const Spacer(),
            TextButton(
              onPressed: () {},
              style: TextButton.styleFrom(foregroundColor: _K.green),
              child: const Text("See all",
                  style: TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 13)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        StreamBuilder<QuerySnapshot>(
          // Falls back gracefully if createdAt field doesn't exist yet
          stream: FirebaseFirestore.instance
              .collection('All Products')
              .limit(10)
              .snapshots(),
          builder: (ctx, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(
                  child:
                  CircularProgressIndicator(color: _K.green, strokeWidth: 2));
            }
            if (!snap.hasData || snap.data!.docs.isEmpty) {
              return const SizedBox.shrink();
            }
            final docs = snap.data!.docs;
            return SizedBox(
              height: 188,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: docs.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (ctx, i) {
                  final doc     = docs[i];
                  final product = doc.data() as Map<String, dynamic>;
                  final price   = _fmtPrice(product['price']);
                  return GestureDetector(
                    onTap: () => _pushDetails(ctx, doc.id, product),
                    child: Container(
                      width: 140,
                      decoration: BoxDecoration(
                        color: _K.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                              color: _K.green.withOpacity(0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 3)),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(14)),
                            child: _productImage(product, 104,
                                width: 140),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 7, 8, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product['productName'] ?? '',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: _K.textDark),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  "GHS $price",
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: _K.green,
                                      fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 5),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: _K.greenSurface,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    "NEW",
                                    style: TextStyle(
                                        fontSize: 9,
                                        color: _K.green,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  // ────────────────────────────────────────────
  //  Search results (existing logic, new styling)
  // ────────────────────────────────────────────
  Widget _buildSearchResults() {
    return StreamBuilder<QuerySnapshot>(
      stream: _searchProducts(),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: _K.green));
        }
        if (!snap.hasData || snap.data!.docs.isEmpty) {
          return _emptyState('No products found for "$searchQuery"');
        }
        final docs = snap.data!.docs;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${docs.length} result${docs.length == 1 ? '' : 's'} for "$searchQuery"',
              style: TextStyle(
                  color: Colors.grey.shade500, fontSize: 13),
            ),
            const SizedBox(height: 10),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: docs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (ctx, i) {
                final doc     = docs[i];
                final product = doc.data() as Map<String, dynamic>;
                final price   = _fmtPrice(product['price']);
                return GestureDetector(
                  onTap: () => _pushDetails(ctx, doc.id, product),
                  child: Container(
                    decoration: BoxDecoration(
                      color: _K.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                            color: _K.green.withOpacity(0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 3)),
                      ],
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.horizontal(
                              left: Radius.circular(14)),
                          child: _productImage(product, 95, width: 95),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product['productName'] ?? '',
                                  style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: _K.textDark),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 3),
                                if ((product['category'] ?? '').toString().isNotEmpty)
                                  Text(
                                    product['category'],
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade400),
                                  ),
                                const SizedBox(height: 5),
                                Text(
                                  "GHS $price",
                                  style: const TextStyle(
                                      fontSize: 14,
                                      color: _K.green,
                                      fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: Icon(Icons.arrow_forward_ios_rounded,
                              size: 14, color: _K.greenLight),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  // ════════════════════════════════════════════════════════════════════
  //  Shared helpers
  // ════════════════════════════════════════════════════════════════════

  void _pushDetails(
      BuildContext ctx, String id, Map<String, dynamic> product) {
    Navigator.push(
      ctx,
      MaterialPageRoute(
        builder: (_) =>
            ProductDetailsScreen(product: {'id': id, ...product}),
      ),
    );
  }

  Widget _productImage(Map<String, dynamic> product, double height,
      {double? width}) {
    final images = product['images'];
    if (images != null && (images as List).isNotEmpty) {
      return Image.network(
        images[0],
        height: height,
        width: width ?? double.infinity,
        fit: BoxFit.cover,
      );
    }
    return Container(
      height: height,
      width: width ?? double.infinity,
      color: _K.greenSurface,
      child: const Icon(Icons.image_rounded, color: _K.green, size: 36),
    );
  }

  Widget _loadingGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate:
      const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisExtent: 248,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: 4,
      itemBuilder: (_, __) => Container(
        decoration: BoxDecoration(
          color: _K.greenSurface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
            child: CircularProgressIndicator(
                color: _K.green, strokeWidth: 2)),
      ),
    );
  }

  Widget _emptyState(String msg) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 36),
        child: Column(
          children: [
            Icon(Icons.search_off_rounded,
                size: 64, color: Colors.green.shade200),
            const SizedBox(height: 12),
            Text(msg,
                style: TextStyle(
                    color: Colors.grey.shade400, fontSize: 14)),
          ],
        ),
      ),
    );
  }
}