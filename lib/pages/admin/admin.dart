import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:finalplugifystoreshub/pages/admin/Voucher/vouche.dart';
// import 'package:finalplugifystoreshub/pages/admin/edit.dart';
// import 'package:finalplugifystoreshub/pages/admin/rders/orders.dart';
import 'package:flutter/material.dart';
import 'package:qwekshop/pages/admin/Analytics/analytics.dart';
import 'package:qwekshop/pages/admin/costumer/Costumers.dart';
import 'package:qwekshop/pages/admin/rders/orders.dart';

import 'Voucher/vouche.dart';
import 'add popular/homepage.dart';
import 'edit.dart';

// ─────────────────────────────────────────────
//  Theme constants
// ─────────────────────────────────────────────
class _C {
  static const Color bg            = Color(0xFF0D1117);
  static const Color surface       = Color(0xFF161B22);
  static const Color surface2      = Color(0xFF21262D);
  static const Color border        = Color(0xFF30363D);
  static const Color green         = Color(0xFF2EA043);
  static const Color greenGlow     = Color(0xFF3FB950);
  static const Color orange        = Color(0xFFF78166);
  static const Color blue          = Color(0xFF58A6FF);
  static const Color purple        = Color(0xFFBC8CFF);
  static const Color yellow        = Color(0xFFE3B341);
  static const Color cyan          = Color(0xFF26C6DA);
  static const Color textPrimary   = Color(0xFFE6EDF3);
  static const Color textSecondary = Color(0xFF8B949E);
  static const Color textMuted     = Color(0xFF484F58);
}

// ─────────────────────────────────────────────
//  Firestore references
// ─────────────────────────────────────────────
final _db = FirebaseFirestore.instance;

CollectionReference get _productsCol => _db.collection('All Products');
CollectionReference get _ordersCol   => _db.collection('Orders');
CollectionReference get _activityCol => _db.collection('Activity Log');

// ═══════════════════════════════════════════════════════════════════
//  ADMIN DASHBOARD
// ═══════════════════════════════════════════════════════════════════
class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with TickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  late Animation<double>   _fadeAnim;

  // ── Streams ────────────────────────────────────────────────────────
  late Stream<QuerySnapshot> _productsStream;
  late Stream<QuerySnapshot> _ordersStream;
  late Stream<QuerySnapshot> _activityStream;
  late Stream<QuerySnapshot> _lowStockStream;

  @override
  void initState() {
    super.initState();

    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim =
        CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();

    // all products – for total count + low-stock count + new-product delta
    _productsStream = _productsCol.snapshots();

    // orders placed today only
    final now          = DateTime.now();
    final todayMidnight = DateTime(now.year, now.month, now.day);
    _ordersStream = _ordersCol
        .where('createdAt',
        isGreaterThanOrEqualTo:
        Timestamp.fromDate(todayMidnight))
        .snapshots();

    // low-stock products for the bell sheet
    _lowStockStream =
        _productsCol.where('stock', isLessThanOrEqualTo: 5).snapshots();

    // latest 20 activity log entries
    _activityStream = _activityCol
        .orderBy('timestamp', descending: true)
        .limit(20)
        .snapshots();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  // ════════════════════════════════════════════════════════════════
  //  BUILD
  // ════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      body: FadeTransition(
        opacity: _fadeAnim,
        child: CustomScrollView(
          slivers: [
            _buildSliverAppBar(),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const SizedBox(height: 20),
                  _sectionTitle('Overview'),
                  const SizedBox(height: 12),
                  _buildStatsSection(),
                  const SizedBox(height: 28),
                  _sectionTitle('Quick Actions'),
                  const SizedBox(height: 12),
                  _buildActionsGrid(),
                  const SizedBox(height: 28),
                  _sectionTitle('Recent Activity'),
                  const SizedBox(height: 12),
                  _buildActivityFeed(),
                  const SizedBox(height: 20),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════
  //  Sliver App Bar
  // ════════════════════════════════════════════════════════════════
  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 130,
      pinned: true,
      backgroundColor: _C.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: _C.border),
      ),
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_C.green, Color(0xFF1A6B2C)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.storefront_rounded,
                  color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Admin Panel',
                    style: TextStyle(
                        color: _C.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.3)),
                Text('ShopHub',
                    style: TextStyle(
                        color: _C.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w400)),
              ],
            ),
          ],
        ),
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0D2116), _C.surface],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                  child: CustomPaint(painter: _GridPainter())),
              Positioned(
                right: -30,
                top: -30,
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _C.green.withOpacity(0.07),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        // ── Live bell: count low-stock products ──────────────────────
        StreamBuilder<QuerySnapshot>(
          stream: _lowStockStream,
          builder: (_, snap) {
            final count = snap.data?.docs.length ?? 0;
            return Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined,
                      color: _C.textSecondary),
                  onPressed: () =>
                      _showLowStockSheet(snap.data?.docs ?? []),
                ),
                if (count > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                          color: _C.orange,
                          shape: BoxShape.circle),
                      child: Text('$count',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold)),
                    ),
                  ),
              ],
            );
          },
        ),
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: CircleAvatar(
            radius: 16,
            backgroundColor: _C.green.withOpacity(0.2),
            child: const Text('A',
                style: TextStyle(
                    color: _C.greenGlow,
                    fontWeight: FontWeight.bold,
                    fontSize: 14)),
          ),
        ),
      ],
    );
  }

  // ════════════════════════════════════════════════════════════════
  //  Stats – live from Firestore
  // ════════════════════════════════════════════════════════════════
  Widget _buildStatsSection() {
    return StreamBuilder<QuerySnapshot>(
      stream: _productsStream,
      builder: (_, productSnap) {
        return StreamBuilder<QuerySnapshot>(
          stream: _ordersStream,
          builder: (_, orderSnap) {
            final productDocs = productSnap.data?.docs ?? [];
            final orderDocs   = orderSnap.data?.docs ?? [];

            // total products
            final totalProducts = productDocs.length;

            // low-stock count (stock <= 5)
            final lowStock = productDocs
                .where((d) => (d['stock'] as num? ?? 0) <= 5)
                .length;

            // orders today
            final ordersToday = orderDocs.length;

            // revenue today: sum of totalAmount field
            double revenueToday = 0;
            for (final d in orderDocs) {
              revenueToday +=
                  (d['totalAmount'] as num? ?? 0).toDouble();
            }

            // new products in last 24 hours
            final yesterday =
            DateTime.now().subtract(const Duration(hours: 24));
            final newProducts = productDocs.where((d) {
              final ts = d['createdAt'];
              if (ts == null) return false;
              return (ts as Timestamp).toDate().isAfter(yesterday);
            }).length;

            final stats = [
              _StatItem(
                'Total Products',
                '$totalProducts',
                Icons.inventory_2_rounded,
                _C.blue,
                newProducts > 0 ? '+$newProducts today' : 'No change',
              ),
              _StatItem(
                'Orders Today',
                '$ordersToday',
                Icons.receipt_long_rounded,
                _C.green,
                ordersToday > 0 ? 'Live' : 'None yet',
              ),
              _StatItem(
                'Revenue (GHS)',
                revenueToday.toStringAsFixed(0),
                Icons.trending_up_rounded,
                _C.yellow,
                revenueToday > 0
                    ? '+GHS ${revenueToday.toStringAsFixed(0)}'
                    : 'GHS 0',
              ),
              _StatItem(
                'Low Stock',
                '$lowStock',
                Icons.warning_amber_rounded,
                _C.orange,
                lowStock > 0 ? 'Needs attention' : 'All good ✓',
              ),
            ];

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.55,
              ),
              itemCount: stats.length,
              itemBuilder: (_, i) => _StatCard(item: stats[i]),
            );
          },
        );
      },
    );
  }

  // ════════════════════════════════════════════════════════════════
  //  Actions Grid
  // ════════════════════════════════════════════════════════════════
  Widget _buildActionsGrid() {
    final actions = [
      _ActionItem(
        icon: Icons.add_box_rounded,
        label: 'Add Product',
        sub: 'Upload new items',
        color: _C.green,
        onTap: () => _navigate(const AddProductPage()),
      ),
      _ActionItem(
        icon: Icons.edit_note_rounded,
        label: 'Edit Product',
        sub: 'Update details',
        color: _C.blue,
        onTap: () => _navigate(EditProductPage()),
      ),
      _ActionItem(
        icon: Icons.receipt_long_rounded,
        label: 'Orders',
        sub: 'View & manage',
        color: _C.purple,
        onTap: () => _navigate(AdminOrders()),
      ),
      _ActionItem(
        icon: Icons.local_offer_rounded,
        label: 'Add Voucher',
        sub: 'Deals & discounts',
        color: _C.yellow,
        onTap: () => _navigate(AdminVoucherPage()),
      ),
      _ActionItem(
        icon: Icons.people_rounded,
        label: 'Customers',
        sub: 'User management',
        color: _C.orange,
        onTap: () => _navigate(Costumers()),
      ),
      _ActionItem(
        icon: Icons.bar_chart_rounded,
        label: 'Analytics',
        sub: 'Sales reports',
        color: _C.cyan,
        onTap: () =>  _navigate(Analytics()),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.88,
      ),
      itemCount: actions.length,
      itemBuilder: (_, i) => _ActionCard(item: actions[i]),
    );
  }

  // ════════════════════════════════════════════════════════════════
  //  Activity Feed – live from Firestore
  // ════════════════════════════════════════════════════════════════
  Widget _buildActivityFeed() {
    return StreamBuilder<QuerySnapshot>(
      stream: _activityStream,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return _activityShimmer();
        }
        if (snap.hasError) {
          return _feedError(snap.error.toString());
        }

        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) return _feedEmpty();

        return Container(
          decoration: BoxDecoration(
            color: _C.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _C.border),
          ),
          child: Column(
            children: List.generate(docs.length, (i) {
              final data    = docs[i].data() as Map<String, dynamic>;
              final type    = data['type']     as String? ?? 'info';
              final title   = data['title']    as String? ?? 'Activity';
              final sub     = data['subtitle'] as String? ?? '';
              final ts      = data['timestamp'] as Timestamp?;
              final timeStr = ts != null ? _timeAgo(ts.toDate()) : '';
              final full    = sub.isNotEmpty ? '$sub – $timeStr' : timeStr;
              final cfg     = _activityConfig(type);
              final isLast  = i == docs.length - 1;

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: cfg.color.withOpacity(0.15),
                            borderRadius:
                            BorderRadius.circular(10),
                          ),
                          child: Icon(cfg.icon,
                              color: cfg.color, size: 18),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(title,
                                  style: const TextStyle(
                                      color: _C.textPrimary,
                                      fontSize: 13,
                                      fontWeight:
                                      FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text(full,
                                  style: const TextStyle(
                                      color: _C.textSecondary,
                                      fontSize: 11)),
                            ],
                          ),
                        ),
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                              color: cfg.color.withOpacity(0.7),
                              shape: BoxShape.circle),
                        ),
                      ],
                    ),
                  ),
                  if (!isLast)
                    Divider(
                        height: 1,
                        color: _C.border,
                        indent: 64,
                        endIndent: 16),
                ],
              );
            }),
          ),
        );
      },
    );
  }

  // ════════════════════════════════════════════════════════════════
  //  Low-stock bottom sheet
  // ════════════════════════════════════════════════════════════════
  void _showLowStockSheet(List<DocumentSnapshot> docs) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _C.surface,
      shape: const RoundedRectangleBorder(
          borderRadius:
          BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
                color: _C.border,
                borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded,
                    color: _C.orange, size: 18),
                const SizedBox(width: 8),
                Text(
                  docs.isEmpty
                      ? 'No low-stock products 🎉'
                      : '${docs.length} Low Stock Product${docs.length > 1 ? 's' : ''}',
                  style: const TextStyle(
                      color: _C.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 15),
                ),
              ],
            ),
          ),
          if (docs.isNotEmpty)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: docs.length,
              separatorBuilder: (_, __) =>
                  Divider(color: _C.border, height: 1),
              itemBuilder: (_, i) {
                final d =
                docs[i].data() as Map<String, dynamic>;
                final name =
                    d['productName'] as String? ?? 'Unknown';
                final stock = d['stock'] as num? ?? 0;
                return Padding(
                  padding:
                  const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                            color:
                            _C.orange.withOpacity(0.1),
                            borderRadius:
                            BorderRadius.circular(8)),
                        child: const Icon(
                            Icons.inventory_2_outlined,
                            color: _C.orange,
                            size: 16),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(name,
                            style: const TextStyle(
                                color: _C.textPrimary,
                                fontSize: 13)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: stock == 0
                              ? Colors.red.withOpacity(0.15)
                              : _C.orange.withOpacity(0.15),
                          borderRadius:
                          BorderRadius.circular(6),
                        ),
                        child: Text(
                          stock == 0
                              ? 'Out of stock'
                              : '$stock left',
                          style: TextStyle(
                              color: stock == 0
                                  ? Colors.redAccent
                                  : _C.orange,
                              fontSize: 11,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                );
              },
            )
          else
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 28),
              child: Text(
                  'All products have healthy stock levels.',
                  style: TextStyle(
                      color: _C.textSecondary, fontSize: 13)),
            ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════
  //  Helpers
  // ════════════════════════════════════════════════════════════════
  void _navigate(Widget page) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => page));

  void _comingSoon(String feature) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          const Icon(Icons.construction_rounded,
              color: Colors.white, size: 16),
          const SizedBox(width: 8),
          Text('$feature coming soon'),
        ]),
        backgroundColor: _C.surface2,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ));

  Widget _sectionTitle(String text) => Row(
    children: [
      Container(
          width: 3,
          height: 16,
          decoration: BoxDecoration(
              color: _C.green,
              borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 8),
      Text(text,
          style: const TextStyle(
              color: _C.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.4)),
    ],
  );

  Widget _activityShimmer() => Container(
    decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border)),
    child: Column(
      children: List.generate(
        4,
            (_) => Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: 16, vertical: 13),
          child: Row(
            children: [
              Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                      color: _C.surface2,
                      borderRadius:
                      BorderRadius.circular(10))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Container(
                        height: 11,
                        width: 140,
                        color: _C.surface2),
                    const SizedBox(height: 6),
                    Container(
                        height: 9,
                        width: 90,
                        color: _C.surface2),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _feedEmpty() => Container(
    padding: const EdgeInsets.symmetric(vertical: 32),
    decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border)),
    child: const Center(
      child: Column(children: [
        Icon(Icons.history_rounded,
            color: _C.textMuted, size: 36),
        SizedBox(height: 8),
        Text('No activity yet',
            style: TextStyle(
                color: _C.textSecondary, fontSize: 13)),
      ]),
    ),
  );

  Widget _feedError(String err) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border)),
    child: Text('Error: $err',
        style: const TextStyle(
            color: _C.orange, fontSize: 12)),
  );

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60)  return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60)  return '${diff.inMinutes} min ago';
    if (diff.inHours   < 24)  return '${diff.inHours} hr ago';
    return '${diff.inDays}d ago';
  }

  _ActivityConfig _activityConfig(String type) {
    switch (type) {
      case 'product_added':    return _ActivityConfig(Icons.add_circle_rounded,      _C.green);
      case 'product_updated':  return _ActivityConfig(Icons.edit_rounded,             _C.blue);
      case 'product_deleted':  return _ActivityConfig(Icons.delete_rounded,           _C.orange);
      case 'order_placed':     return _ActivityConfig(Icons.shopping_bag_rounded,     _C.purple);
      case 'low_stock':        return _ActivityConfig(Icons.warning_amber_rounded,    _C.orange);
      case 'user_registered':  return _ActivityConfig(Icons.person_add_rounded,       _C.yellow);
      case 'promotion':        return _ActivityConfig(Icons.local_offer_rounded,      _C.cyan);
      default:                 return _ActivityConfig(Icons.info_outline_rounded,     _C.textSecondary);
    }
  }
}

// ═══════════════════════════════════════════════════════════════════
//  STAT CARD
// ═══════════════════════════════════════════════════════════════════
class _StatCard extends StatelessWidget {
  final _StatItem item;
  const _StatCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: item.color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(item.icon, color: item.color, size: 16),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _C.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(item.badge,
                    style: const TextStyle(
                        color: _C.greenGlow,
                        fontSize: 9,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.value,
                  style: TextStyle(
                      color: item.color,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      height: 1)),
              const SizedBox(height: 3),
              Text(item.label,
                  style: const TextStyle(
                      color: _C.textSecondary, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  ACTION CARD
// ═══════════════════════════════════════════════════════════════════
class _ActionCard extends StatefulWidget {
  final _ActionItem item;
  const _ActionCard({required this.item});

  @override
  State<_ActionCard> createState() => _ActionCardState();
}

class _ActionCardState extends State<_ActionCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.item.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _pressed
                ? widget.item.color.withOpacity(0.12)
                : _C.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _pressed
                  ? widget.item.color.withOpacity(0.4)
                  : _C.border,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      widget.item.color.withOpacity(0.25),
                      widget.item.color.withOpacity(0.1),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(widget.item.icon,
                    color: widget.item.color, size: 22),
              ),
              const SizedBox(height: 8),
              Text(widget.item.label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: _C.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(widget.item.sub,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: _C.textMuted, fontSize: 9.5)),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  DATA MODELS
// ═══════════════════════════════════════════════════════════════════
class _StatItem {
  final String label, value, badge;
  final IconData icon;
  final Color color;
  const _StatItem(
      this.label, this.value, this.icon, this.color, this.badge);
}

class _ActionItem {
  final IconData icon;
  final String label, sub;
  final Color color;
  final VoidCallback onTap;
  const _ActionItem(
      {required this.icon,
        required this.label,
        required this.sub,
        required this.color,
        required this.onTap});
}

class _ActivityConfig {
  final IconData icon;
  final Color color;
  const _ActivityConfig(this.icon, this.color);
}

// ═══════════════════════════════════════════════════════════════════
//  CUSTOM PAINTER – decorative grid
// ═══════════════════════════════════════════════════════════════════
class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2EA043).withOpacity(0.07)
      ..strokeWidth = 0.5;
    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}