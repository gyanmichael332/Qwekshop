import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../add to cart/add to cart.dart';

// ─────────────────────────────────────────────
//  Theme constants
// ─────────────────────────────────────────────
class _K {
  static const Color green        = Color(0xFF1B8A4A);
  static const Color greenDark    = Color(0xFF145F34);
  static const Color greenLight   = Color(0xFF4CAF50);
  static const Color greenSurface = Color(0xFFE8F5E9);
  static const Color greenBorder  = Color(0xFFB2DFDB);
  static const Color white        = Colors.white;
  static const Color textDark     = Color(0xFF1A2F1E);
  static const Color textMid      = Color(0xFF4E6B52);
  static const Color textLight    = Color(0xFF8FAF93);
  static const Color bg           = Color(0xFFF4FAF5);
}

// ═══════════════════════════════════════════════════════════════════════
//  CATEGORIES SCREEN
// ═══════════════════════════════════════════════════════════════════════
class Categories extends StatefulWidget {
  const Categories({super.key});

  @override
  State<Categories> createState() => _CategoriesState();
}

class _CategoriesState extends State<Categories> {
  // ── Existing state (unchanged) ─────────────────────────────────────
  int selectedCategoryIndex = 0;
  List<String> categories = [];
  Map<String, List<Map<String, dynamic>>> subcategoriesMap = {};

  // ── New state ───────────────────────────────────────────────────────
  bool _isLoading = true;
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchCategories(); // existing
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Existing logic (unchanged) ──────────────────────────────────────
  Future<void> fetchCategories() async {
    var snapshot =
    await FirebaseFirestore.instance.collection('All Products').get();

    Map<String, List<Map<String, dynamic>>> tempMap = {};
    for (var doc in snapshot.docs) {
      String category    = doc['category'];
      String subcategory = doc['subcategory'];
      String image       = (doc['images'] != null && doc['images'].isNotEmpty)
          ? doc['images'][0]
          : '';

      if (!tempMap.containsKey(category)) {
        tempMap[category] = [];
      }
      if (!tempMap[category]!.any((s) => s['name'] == subcategory)) {
        tempMap[category]!.add({'name': subcategory, 'image': image});
      }
    }

    if (mounted) {
      setState(() {
        categories       = tempMap.keys.toList();
        subcategoriesMap = tempMap;
        _isLoading       = false;
      });
    }
  }

  // ── New helper ──────────────────────────────────────────────────────
  List<dynamic> _filteredSubs() {
    final subs = categories.isNotEmpty
        ? subcategoriesMap[categories[selectedCategoryIndex]] ?? []
        : [];
    if (_searchQuery.isEmpty) return subs;
    return subs
        .where((s) =>
        s['name'].toString().toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
  }

  // ── Build ────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _K.bg,
      // New: top search bar inside a custom header
      body: Column(
        children: [
          // ── Header ──────────────────────────────────────────────────
          Container(
            color: _K.green,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 10,
              left: 16,
              right: 16,
              bottom: 14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Shop by Category",
                  style: TextStyle(
                      color: _K.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.3),
                ),
                const SizedBox(height: 10),
                // Search bar (new)
                Container(
                  height: 42,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: _K.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: InputDecoration(
                      icon: const Icon(Icons.search_rounded,
                          color: _K.green, size: 20),
                      hintText: 'Search subcategories...',
                      hintStyle: TextStyle(
                          color: Colors.grey.shade400, fontSize: 13),
                      border: InputBorder.none,
                      suffixIcon: _searchQuery.isNotEmpty
                          ? GestureDetector(
                        onTap: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                        child: const Icon(Icons.close_rounded,
                            color: Colors.grey, size: 16),
                      )
                          : null,
                    ),
                    onChanged: (v) =>
                        setState(() => _searchQuery = v.trim()),
                  ),
                ),
              ],
            ),
          ),

          // ── Body: sidebar + grid ─────────────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(
                child: CircularProgressIndicator(color: _K.green))
                : Row(
              children: [
                _buildCategoryRail(),
                _buildSubcategoryPanel(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Left category rail ───────────────────────────────────────────────
  Widget _buildCategoryRail() {
    return Container(
      width: 100,
      color: _K.greenSurface,
      child: ListView.builder(
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final selected = index == selectedCategoryIndex;
          return GestureDetector(
            onTap: () => setState(() {
              selectedCategoryIndex = index;
              _searchQuery = '';
              _searchCtrl.clear();
            }),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
              decoration: BoxDecoration(
                color: selected ? _K.white : Colors.transparent,
                border: Border(
                  left: BorderSide(
                    color: selected ? _K.green : Colors.transparent,
                    width: 3,
                  ),
                  bottom: BorderSide(color: Colors.green.shade100),
                ),
              ),
              child: Text(
                categories[index],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight:
                  selected ? FontWeight.bold : FontWeight.w500,
                  color: selected ? _K.green : _K.textMid,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Right subcategory grid ───────────────────────────────────────────
  Widget _buildSubcategoryPanel() {
    final subs    = _filteredSubs();
    final catName = categories.isNotEmpty
        ? categories[selectedCategoryIndex]
        : '';

    return Expanded(
      child: Container(
        color: _K.white,
        child: subs.isEmpty
            ? Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.search_off_rounded,
                  size: 52, color: Colors.green.shade200),
              const SizedBox(height: 10),
              Text(
                _searchQuery.isNotEmpty
                    ? 'No results for "$_searchQuery"'
                    : 'No subcategories found',
                style: TextStyle(
                    color: Colors.grey.shade400, fontSize: 13),
              ),
            ],
          ),
        )
            : ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
          children: [
            // Category title + item count (new)
            Row(
              children: [
                Text(
                  catName,
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: _K.textDark),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _K.greenSurface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${subs.length} types',
                    style: const TextStyle(
                        fontSize: 11,
                        color: _K.green,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: subs.length,
              gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 0.8,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemBuilder: (context, subIndex) {
                final sub = subs[subIndex];
                return GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProductsListScreen(
                        category:    catName,
                        subcategory: sub['name'],
                      ),
                    ),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: _K.greenSurface,
                            borderRadius: BorderRadius.circular(14),
                            border:
                            Border.all(color: _K.greenBorder),
                            boxShadow: [
                              BoxShadow(
                                color:
                                _K.green.withOpacity(0.08),
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              ),
                            ],
                            image: sub['image'] != ''
                                ? DecorationImage(
                              image:
                              NetworkImage(sub['image']),
                              fit: BoxFit.cover,
                            )
                                : null,
                          ),
                          child: sub['image'] == ''
                              ? const Icon(Icons.category_rounded,
                              size: 36, color: _K.green)
                              : null,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        sub['name'],
                        style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: _K.textDark),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
//  PRODUCTS LIST SCREEN
// ═══════════════════════════════════════════════════════════════════════
class ProductsListScreen extends StatefulWidget {
  final String category;
  final String subcategory;

  const ProductsListScreen({
    super.key,
    required this.category,
    required this.subcategory,
  });

  @override
  State<ProductsListScreen> createState() => _ProductsListScreenState();
}

class _ProductsListScreenState extends State<ProductsListScreen> {
  // ── New state ────────────────────────────────────────────────────────
  final Set<String> _wishlist = {};
  String _sortBy = 'Default';
  final List<String> _sortOptions = [
    'Default',
    'Price: Low to High',
    'Price: High to Low',
    'Name A–Z',
  ];

  // ── Helper ───────────────────────────────────────────────────────────
  List<QueryDocumentSnapshot> _sorted(List<QueryDocumentSnapshot> docs) {
    final list = List<QueryDocumentSnapshot>.from(docs);
    switch (_sortBy) {
      case 'Price: Low to High':
        list.sort((a, b) {
          final pa = _price(a.data() as Map);
          final pb = _price(b.data() as Map);
          return pa.compareTo(pb);
        });
        break;
      case 'Price: High to Low':
        list.sort((a, b) {
          final pa = _price(a.data() as Map);
          final pb = _price(b.data() as Map);
          return pb.compareTo(pa);
        });
        break;
      case 'Name A–Z':
        list.sort((a, b) {
          final na = (a.data() as Map)['productName']?.toString() ?? '';
          final nb = (b.data() as Map)['productName']?.toString() ?? '';
          return na.compareTo(nb);
        });
        break;
    }
    return list;
  }

  double _price(Map p) {
    final v = p['price'];
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  String _fmtPrice(dynamic v) {
    if (v is num) return v.toStringAsFixed(2);
    return double.tryParse(v.toString())?.toStringAsFixed(2) ?? '0.00';
  }

  // ── Build ────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _K.bg,
      appBar: AppBar(
        backgroundColor: _K.green,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.subcategory,
              style: const TextStyle(
                  color: _K.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold),
            ),
            Text(
              widget.category,
              style: const TextStyle(
                  color: Colors.white70, fontSize: 11),
            ),
          ],
        ),
        iconTheme: const IconThemeData(color: _K.white),
        actions: [
          // Sort button (new)
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort_rounded, color: _K.white),
            onSelected: (v) => setState(() => _sortBy = v),
            itemBuilder: (_) => _sortOptions
                .map((o) => PopupMenuItem(
              value: o,
              child: Row(
                children: [
                  Icon(
                    _sortBy == o
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: _K.green,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(o,
                      style: TextStyle(
                          color: _sortBy == o
                              ? _K.green
                              : _K.textDark,
                          fontWeight: _sortBy == o
                              ? FontWeight.bold
                              : FontWeight.normal)),
                ],
              ),
            ))
                .toList(),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: StreamBuilder(
        // ── Existing Firestore query (unchanged) ──────────────────────
        stream: FirebaseFirestore.instance
            .collection('All Products')
            .where('category', isEqualTo: widget.category)
            .where('subcategory', isEqualTo: widget.subcategory)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: _K.green));
          }

          final raw      = snapshot.data!.docs;
          final products = _sorted(raw);   // new: sorting applied

          if (products.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.inbox_rounded,
                      size: 64, color: Colors.green.shade200),
                  const SizedBox(height: 12),
                  const Text(
                    "No products found",
                    style: TextStyle(fontSize: 15, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              // Result count + active sort chip (new)
              Container(
                color: _K.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Text(
                      '${products.length} product${products.length == 1 ? '' : 's'}',
                      style: const TextStyle(
                          fontSize: 13,
                          color: _K.textMid,
                          fontWeight: FontWeight.w500),
                    ),
                    const Spacer(),
                    if (_sortBy != 'Default')
                      Chip(
                        label: Text(
                          _sortBy,
                          style: const TextStyle(
                              fontSize: 11,
                              color: _K.green,
                              fontWeight: FontWeight.w600),
                        ),
                        backgroundColor: _K.greenSurface,
                        deleteIcon: const Icon(Icons.close_rounded,
                            size: 14, color: _K.green),
                        onDeleted: () => setState(() => _sortBy = 'Default'),
                        visualDensity: VisualDensity.compact,
                        side: BorderSide.none,
                      ),
                  ],
                ),
              ),
              // Grid
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 0.68,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final doc     = products[index];
                    final product = doc.data() as Map<String, dynamic>;
                    final id      = doc.id;
                    final price   = _fmtPrice(product['price']);
                    final liked   = _wishlist.contains(id);

                    return GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProductDetailsScreen(
                            product: {'id': id, ...product},
                          ),
                        ),
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: _K.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: _K.green.withOpacity(0.08),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Image + wishlist
                            Stack(
                              children: [
                                ClipRRect(
                                  borderRadius:
                                  const BorderRadius.vertical(
                                      top: Radius.circular(16)),
                                  child: product['images'] != null &&
                                      (product['images'] as List)
                                          .isNotEmpty
                                      ? Image.network(
                                    product['images'][0],
                                    height: 148,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  )
                                      : Container(
                                    height: 148,
                                    color: _K.greenSurface,
                                    child: const Center(
                                      child: Icon(Icons.image_rounded,
                                          size: 50,
                                          color: _K.green),
                                    ),
                                  ),
                                ),
                                // Wishlist button (new)
                                Positioned(
                                  top: 7,
                                  right: 7,
                                  child: GestureDetector(
                                    onTap: () => setState(() => liked
                                        ? _wishlist.remove(id)
                                        : _wishlist.add(id)),
                                    child: Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: const BoxDecoration(
                                        color: _K.white,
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
                                        color: liked
                                            ? Colors.redAccent
                                            : Colors.grey,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            // Info
                            Padding(
                              padding:
                              const EdgeInsets.fromLTRB(10, 8, 10, 0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product['productName'] ?? '',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: _K.textDark),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "GHS $price",
                                    style: const TextStyle(
                                        fontSize: 13,
                                        color: _K.green,
                                        fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 7),
                                  // Buttons row (new layout)
                                  Row(
                                    children: [
                                      // Cart icon
                                      GestureDetector(
                                        onTap: () {
                                          final uid = FirebaseAuth
                                              .instance
                                              .currentUser
                                              ?.uid;
                                          if (uid == null) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(const SnackBar(
                                                content: Text(
                                                    "Please log in first")));
                                            return;
                                          }
                                          addToCart(context, uid,
                                              {'id': id, ...product});
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.all(7),
                                          decoration: BoxDecoration(
                                            color: _K.greenSurface,
                                            borderRadius:
                                            BorderRadius.circular(8),
                                          ),
                                          child: const Icon(
                                            Icons.shopping_bag_outlined,
                                            color: _K.green,
                                            size: 17,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 7),
                                      // View button
                                      Expanded(
                                        child: SizedBox(
                                          height: 32,
                                          child: ElevatedButton(
                                            onPressed: () => Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    ProductDetailsScreen(
                                                      product: {
                                                        'id': id,
                                                        ...product
                                                      },
                                                    ),
                                              ),
                                            ),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: _K.green,
                                              foregroundColor: _K.white,
                                              elevation: 0,
                                              padding: EdgeInsets.zero,
                                              shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                  BorderRadius.circular(
                                                      8)),
                                            ),
                                            child: const Text(
                                              "View",
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight:
                                                  FontWeight.w600),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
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
              ),
            ],
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
//  PRODUCT DETAILS SCREEN
// ═══════════════════════════════════════════════════════════════════════
class ProductDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> product;

  const ProductDetailsScreen({super.key, required this.product});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  // ── Existing state (unchanged) ───────────────────────────────────────
  int _currentPage = 0;
  final PageController _pageController = PageController();

  // ── New state ────────────────────────────────────────────────────────
  int   _quantity   = 1;
  bool  _isWishlisted = false;
  bool  _descExpanded = false;

  // ── Helpers ──────────────────────────────────────────────────────────
  String _fmtPrice(dynamic v) {
    if (v is num) return v.toStringAsFixed(2);
    return double.tryParse(v.toString())?.toStringAsFixed(2) ?? '0.00';
  }

  // ── Build ────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final List images      = widget.product['images'] ?? [];
    final String name      = widget.product['productName'] ?? '';
    final String price     = _fmtPrice(widget.product['price']);
    final String desc      = widget.product['description'] ?? 'No description available.';
    final Map? specs       = widget.product['specifications'] is Map
        ? widget.product['specifications'] as Map
        : null;

    return Scaffold(
      backgroundColor: _K.bg,
      body: CustomScrollView(
        slivers: [
          // ── Collapsible image hero app bar ───────────────────────────
          SliverAppBar(
            expandedHeight: 310,
            pinned: true,
            backgroundColor: _K.green,
            iconTheme: const IconThemeData(color: _K.white),
            actions: [
              // Wishlist (new)
              IconButton(
                icon: Icon(
                  _isWishlisted
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: _isWishlisted ? Colors.redAccent : _K.white,
                ),
                onPressed: () =>
                    setState(() => _isWishlisted = !_isWishlisted),
              ),
              const SizedBox(width: 4),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: images.isNotEmpty
                  ? Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  PageView.builder(
                    controller: _pageController,
                    itemCount: images.length,
                    onPageChanged: (i) =>
                        setState(() => _currentPage = i),
                    itemBuilder: (_, i) => Image.network(
                      images[i],
                      fit: BoxFit.cover,
                      width: double.infinity,
                    ),
                  ),
                  // Dot indicators
                  Positioned(
                    bottom: 14,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        images.length,
                            (i) => AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(
                              horizontal: 3),
                          width: _currentPage == i ? 20 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.rectangle,
                            color: _currentPage == i
                                ? _K.white
                                : Colors.white54,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Image counter badge (new)
                  Positioned(
                    bottom: 14,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black45,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${_currentPage + 1}/${images.length}',
                        style: const TextStyle(
                            color: _K.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                ],
              )
                  : Container(
                color: _K.greenSurface,
                child: const Center(
                  child: Icon(Icons.image_rounded,
                      size: 90, color: _K.green),
                ),
              ),
            ),
          ),

          // ── Content ──────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name + price row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: _K.textDark,
                              height: 1.25),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            "GHS $price",
                            style: const TextStyle(
                                fontSize: 20,
                                color: _K.green,
                                fontWeight: FontWeight.bold),
                          ),
                          if (_quantity > 1)
                            Text(
                              'Total: GHS ${_fmtPrice(
                                (widget.product['price'] is num
                                    ? widget.product['price'] as num
                                    : double.tryParse(
                                    widget.product['price']
                                        .toString()) ??
                                    0) *
                                    _quantity,
                              )}',
                              style: const TextStyle(
                                  fontSize: 11, color: _K.textMid),
                            ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  // Category chip (new)
                  if ((widget.product['category'] ?? '').toString().isNotEmpty)
                    Chip(
                      label: Text(
                        '${widget.product['category']}  •  ${widget.product['subcategory'] ?? ''}',
                        style: const TextStyle(
                            fontSize: 11,
                            color: _K.green,
                            fontWeight: FontWeight.w600),
                      ),
                      backgroundColor: _K.greenSurface,
                      side: BorderSide.none,
                      visualDensity: VisualDensity.compact,
                    ),

                  const SizedBox(height: 20),

                  // ── Quantity selector (new) ────────────────────────
                  _buildQuantitySelector(),

                  const SizedBox(height: 22),

                  // ── Contact buttons (existing logic, new style) ───
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: _K.green),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30)),
                            padding:
                            const EdgeInsets.symmetric(vertical: 13),
                            foregroundColor: _K.green,
                          ),
                          icon: const Icon(Icons.chat_rounded, size: 18),
                          label: const Text('WhatsApp',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          onPressed: () {/* WhatsApp logic */},
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                                color: Color(0xFF37474F)),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30)),
                            padding:
                            const EdgeInsets.symmetric(vertical: 13),
                            foregroundColor: const Color(0xFF37474F),
                          ),
                          icon: const Icon(Icons.call_rounded, size: 18),
                          label: const Text('Call Us',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          onPressed: () {/* Call logic */},
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),
                  const Divider(color: Color(0xFFE0E0E0)),
                  const SizedBox(height: 16),

                  // ── Description (existing logic, expandable) ──────
                  _buildDescriptionSection(desc),

                  const SizedBox(height: 24),

                  // ── Specifications (existing logic, new style) ────
                  if (specs != null && specs.isNotEmpty)
                    _buildSpecsSection(specs),

                  const SizedBox(height: 32),

                  // ── Add to Cart (existing logic, new style) ───────
                  _buildAddToCartButton(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Quantity selector ───────────────────────────────────────────────
  Widget _buildQuantitySelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
      child: Row(
        children: [
          const Text(
            'Quantity',
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _K.textDark),
          ),
          const Spacer(),
          // Minus
          _qtyButton(
            icon: Icons.remove_rounded,
            onTap: () {
              if (_quantity > 1) setState(() => _quantity--);
            },
            enabled: _quantity > 1,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Text(
              '$_quantity',
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: _K.textDark),
            ),
          ),
          // Plus
          _qtyButton(
            icon: Icons.add_rounded,
            onTap: () => setState(() => _quantity++),
            enabled: true,
          ),
        ],
      ),
    );
  }

  Widget _qtyButton(
      {required IconData icon,
        required VoidCallback onTap,
        required bool enabled}) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: enabled ? _K.greenSurface : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon,
            size: 18, color: enabled ? _K.green : Colors.grey.shade300),
      ),
    );
  }

  // ── Description section ─────────────────────────────────────────────
  Widget _buildDescriptionSection(String desc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Description',
          style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: _K.textDark),
        ),
        const SizedBox(height: 8),
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 300),
          crossFadeState: _descExpanded
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          firstChild: Text(
            desc,
            style: const TextStyle(
                fontSize: 14, color: Colors.black54, height: 1.6),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          secondChild: Text(
            desc,
            style: const TextStyle(
                fontSize: 14, color: Colors.black54, height: 1.6),
          ),
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: () => setState(() => _descExpanded = !_descExpanded),
          child: Text(
            _descExpanded ? 'Show less' : 'Read more',
            style: const TextStyle(
                color: _K.green,
                fontSize: 13,
                fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  // ── Specifications table ─────────────────────────────────────────────
  Widget _buildSpecsSection(Map specs) {
    final entries = specs.entries.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Specifications',
          style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: _K.textDark),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: _K.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                  color: _K.green.withOpacity(0.07),
                  blurRadius: 8,
                  offset: const Offset(0, 3))
            ],
          ),
          child: Column(
            children: List.generate(entries.length, (i) {
              final e = entries[i];
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_circle_outline_rounded,
                            color: _K.green, size: 18),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: Text(
                            e.key,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: _K.textDark),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            e.value is List
                                ? (e.value as List).join(', ')
                                : e.value.toString(),
                            style: const TextStyle(
                                fontSize: 13, color: Colors.black54),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (i < entries.length - 1)
                    Divider(
                        height: 1,
                        color: Colors.green.shade50,
                        indent: 16,
                        endIndent: 16),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }

  // ── Add to cart button ───────────────────────────────────────────────
  Widget _buildAddToCartButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton.icon(
        // ── Existing logic (unchanged) ────────────────────────────────
        onPressed: () {
          final uid = FirebaseAuth.instance.currentUser?.uid;
          if (uid == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Please log in first")),
            );
            return;
          }
          // Pass quantity in the product map (new)
          addToCart(context, uid, {
            'id': widget.product['id'],
            'quantity': _quantity,
            ...widget.product,
          });
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: _K.green,
          foregroundColor: _K.white,
          elevation: 2,
          shadowColor: _K.green.withOpacity(0.4),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30)),
        ),
        icon: const Icon(Icons.shopping_bag_outlined, size: 20),
        label: Text(
          _quantity > 1
              ? "Add $_quantity to Cart"
              : "Add to Cart",
          style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}