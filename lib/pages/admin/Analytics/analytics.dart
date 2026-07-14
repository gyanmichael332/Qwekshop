import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
// NOTE: add `fl_chart: ^0.68.0` (or latest) to pubspec.yaml if not already present.

// ─────────────────────────────────────────────
//  Theme constants (mirrors AdminDashboard's _C)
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
  static const Color red           = Color(0xFFFF6B6B);
  static const Color textPrimary   = Color(0xFFE6EDF3);
  static const Color textSecondary = Color(0xFF8B949E);
  static const Color textMuted     = Color(0xFF484F58);
}

final _db = FirebaseFirestore.instance;
CollectionReference get _productsCol => _db.collection('All Products');
CollectionReference get _ordersCol   => _db.collection('Orders');
CollectionReference get _usersCol    => _db.collection('users');

enum _Range { today, week, month, all }

// ═══════════════════════════════════════════════════════════════════
//  ANALYTICS PAGE
// ═══════════════════════════════════════════════════════════════════
class Analytics extends StatefulWidget {
  const Analytics({super.key});

  @override
  State<Analytics> createState() => _AnalyticsState();
}

class _AnalyticsState extends State<Analytics>
    with TickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  late Animation<double>   _fadeAnim;

  late Stream<QuerySnapshot> _ordersStream;
  late Stream<QuerySnapshot> _productsStream;
  late Stream<QuerySnapshot> _usersStream;

  _Range _range = _Range.week;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();

    _ordersStream   = _ordersCol.snapshots();
    _productsStream = _productsCol.snapshots();
    _usersStream    = _usersCol.snapshots();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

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
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _buildRangeSelector(),
                  const SizedBox(height: 18),
                  StreamBuilder<QuerySnapshot>(
                    stream: _ordersStream,
                    builder: (_, orderSnap) {
                      return StreamBuilder<QuerySnapshot>(
                        stream: _productsStream,
                        builder: (_, productSnap) {
                          return StreamBuilder<QuerySnapshot>(
                            stream: _usersStream,
                            builder: (_, userSnap) {
                              if (orderSnap.connectionState ==
                                  ConnectionState.waiting ||
                                  productSnap.connectionState ==
                                      ConnectionState.waiting ||
                                  userSnap.connectionState ==
                                      ConnectionState.waiting) {
                                return _loadingState();
                              }
                              if (orderSnap.hasError ||
                                  productSnap.hasError ||
                                  userSnap.hasError) {
                                return _errorState(
                                    (orderSnap.error ?? productSnap.error ?? userSnap.error)
                                        .toString());
                              }

                              final orders = orderSnap.data?.docs ?? [];
                              final products = productSnap.data?.docs ?? [];
                              final users = userSnap.data?.docs ?? [];
                              final data = _AnalyticsData.compute(
                                  orders: orders,
                                  products: products,
                                  users: users,
                                  range: _range);

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _sectionTitle('Overview'),
                                  const SizedBox(height: 12),
                                  _buildOverviewGrid(data),
                                  const SizedBox(height: 26),
                                  _sectionTitle('Revenue Trend'),
                                  const SizedBox(height: 12),
                                  _buildRevenueTrendCard(data),
                                  const SizedBox(height: 26),
                                  _sectionTitle('Order Status'),
                                  const SizedBox(height: 12),
                                  _buildOrderStatusCard(data),
                                  const SizedBox(height: 26),
                                  _sectionTitle('Top Products'),
                                  const SizedBox(height: 12),
                                  _buildTopProductsCard(data),
                                  const SizedBox(height: 26),
                                  _sectionTitle('Inventory Health'),
                                  const SizedBox(height: 12),
                                  _buildInventoryCard(data),
                                  const SizedBox(height: 26),
                                  _sectionTitle('Customers'),
                                  const SizedBox(height: 12),
                                  _buildCustomersCard(data),
                                ],
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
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
      expandedHeight: 120,
      pinned: true,
      backgroundColor: _C.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded,
            color: _C.textSecondary, size: 18),
        onPressed: () => Navigator.pop(context),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: _C.border),
      ),
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.fromLTRB(52, 0, 16, 16),
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_C.cyan, Color(0xFF0E6B78)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.bar_chart_rounded,
                  color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Analytics',
                    style: TextStyle(
                        color: _C.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.3)),
                Text('Sales & performance reports',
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
              colors: [Color(0xFF08272A), _C.surface],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _GridPainter())),
              Positioned(
                right: -30,
                top: -30,
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _C.cyan.withOpacity(0.07),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════
  //  Range selector
  // ════════════════════════════════════════════════════════════════
  Widget _buildRangeSelector() {
    final options = {
      _Range.today: 'Today',
      _Range.week:  '7 Days',
      _Range.month: '30 Days',
      _Range.all:   'All Time',
    };

    return Row(
      children: options.entries.map((e) {
        final selected = _range == e.key;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _range = e.key),
            child: Container(
              margin: EdgeInsets.only(
                  right: e.key == _Range.all ? 0 : 8),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: selected ? _C.cyan.withOpacity(0.15) : _C.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: selected ? _C.cyan : _C.border),
              ),
              child: Text(e.value,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: selected ? _C.cyan : _C.textSecondary,
                      fontSize: 11.5,
                      fontWeight:
                      selected ? FontWeight.bold : FontWeight.w500)),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ════════════════════════════════════════════════════════════════
  //  Overview stat grid
  // ════════════════════════════════════════════════════════════════
  Widget _buildOverviewGrid(_AnalyticsData data) {
    final stats = [
      _StatItem(
        'Total Revenue',
        'GHS ${_fmt(data.periodRevenue)}',
        Icons.payments_rounded,
        _C.green,
        data.periodOrders > 0 ? '${data.periodOrders} orders' : 'No orders',
      ),
      _StatItem(
        'Avg Order Value',
        'GHS ${_fmt(data.avgOrderValue)}',
        Icons.receipt_rounded,
        _C.blue,
        'Per order',
      ),
      _StatItem(
        'Total Customers',
        '${data.totalUsers}',
        Icons.groups_rounded,
        _C.purple,
        data.newUsersInPeriod > 0
            ? '+${data.newUsersInPeriod} new'
            : 'No change',
      ),
      _StatItem(
        'Total Products',
        '${data.totalProducts}',
        Icons.inventory_2_rounded,
        _C.yellow,
        data.outOfStock > 0 ? '${data.outOfStock} out of stock' : 'All stocked',
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.55,
      ),
      itemCount: stats.length,
      itemBuilder: (_, i) => _StatCard(item: stats[i]),
    );
  }

  // ════════════════════════════════════════════════════════════════
  //  Revenue trend line chart
  // ════════════════════════════════════════════════════════════════
  Widget _buildRevenueTrendCard(_AnalyticsData data) {
    final points = data.trend;

    if (points.every((p) => p.revenue == 0)) {
      return _emptyCard('No revenue recorded for this period yet.');
    }

    final maxY = points.map((p) => p.revenue).fold<double>(0, (a, b) => a > b ? a : b);
    final safeMaxY = maxY == 0 ? 10.0 : maxY * 1.25;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 20, 16, 12),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 14),
            child: Text('GHS ${_fmt(data.periodRevenue)} total',
                style: const TextStyle(
                    color: _C.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
          ),
          SizedBox(
            height: 170,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: safeMaxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: safeMaxY / 4,
                  getDrawingHorizontalLine: (_) =>
                      FlLine(color: _C.border, strokeWidth: 0.6),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      interval: (points.length / 6).clamp(1, points.length).toDouble(),
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= points.length) return const SizedBox();
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(points[i].label,
                              style: const TextStyle(
                                  color: _C.textMuted, fontSize: 9)),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => _C.surface2,
                    getTooltipItems: (spots) => spots.map((s) {
                      final i = s.x.toInt();
                      final label = (i >= 0 && i < points.length) ? points[i].label : '';
                      return LineTooltipItem(
                        'GHS ${_fmt(s.y)}\n$label',
                        const TextStyle(
                            color: _C.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.bold),
                      );
                    }).toList(),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: List.generate(points.length,
                            (i) => FlSpot(i.toDouble(), points[i].revenue)),
                    isCurved: true,
                    curveSmoothness: 0.25,
                    color: _C.cyan,
                    barWidth: 2.5,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          _C.cyan.withOpacity(0.25),
                          _C.cyan.withOpacity(0.0),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════
  //  Order status pie chart
  // ════════════════════════════════════════════════════════════════
  Widget _buildOrderStatusCard(_AnalyticsData data) {
    if (data.statusCounts.isEmpty) {
      return _emptyCard('No orders placed yet.');
    }

    final entries = data.statusCounts.entries.toList();
    final total = entries.fold<int>(0, (a, e) => a + e.value);
    final palette = [_C.green, _C.blue, _C.yellow, _C.orange, _C.purple, _C.red, _C.cyan];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            height: 120,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 32,
                sections: List.generate(entries.length, (i) {
                  final pct = total == 0 ? 0.0 : entries[i].value / total * 100;
                  return PieChartSectionData(
                    value: entries[i].value.toDouble(),
                    color: palette[i % palette.length],
                    radius: 22,
                    title: pct >= 8 ? '${pct.toStringAsFixed(0)}%' : '',
                    titleStyle: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(entries.length, (i) {
                final e = entries[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: palette[i % palette.length],
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_titleCase(e.key),
                            style: const TextStyle(
                                color: _C.textPrimary, fontSize: 12)),
                      ),
                      Text('${e.value}',
                          style: const TextStyle(
                              color: _C.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════
  //  Top products leaderboard
  // ════════════════════════════════════════════════════════════════
  Widget _buildTopProductsCard(_AnalyticsData data) {
    if (data.topProducts.isEmpty) {
      return _emptyCard('Not enough order data to rank products yet.');
    }

    final maxRevenue = data.topProducts.first.revenue;

    return Container(
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border),
      ),
      child: Column(
        children: List.generate(data.topProducts.length, (i) {
          final p = data.topProducts[i];
          final ratio = maxRevenue == 0 ? 0.0 : p.revenue / maxRevenue;
          final isLast = i == data.topProducts.length - 1;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i < 3
                            ? _C.yellow.withOpacity(0.15)
                            : _C.surface2,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text('${i + 1}',
                          style: TextStyle(
                              color: i < 3 ? _C.yellow : _C.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name,
                              style: const TextStyle(
                                  color: _C.textPrimary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: ratio.clamp(0.0, 1.0),
                              minHeight: 5,
                              backgroundColor: _C.surface2,
                              valueColor: const AlwaysStoppedAnimation(_C.cyan),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('GHS ${_fmt(p.revenue)}',
                            style: const TextStyle(
                                color: _C.textPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.bold)),
                        Text('${p.quantity} sold',
                            style: const TextStyle(
                                color: _C.textMuted, fontSize: 10)),
                      ],
                    ),
                  ],
                ),
              ),
              if (!isLast)
                Divider(height: 1, color: _C.border, indent: 52, endIndent: 16),
            ],
          );
        }),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════
  //  Inventory health
  // ════════════════════════════════════════════════════════════════
  Widget _buildInventoryCard(_AnalyticsData data) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _miniStat('In Stock', '${data.totalProducts - data.outOfStock - data.lowStock}',
                    _C.green),
              ),
              Container(width: 1, height: 32, color: _C.border),
              Expanded(
                child: _miniStat('Low Stock', '${data.lowStock}', _C.orange),
              ),
              Container(width: 1, height: 32, color: _C.border),
              Expanded(
                child: _miniStat('Out of Stock', '${data.outOfStock}', _C.red),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value, Color color) => Column(
    children: [
      Text(value,
          style: TextStyle(
              color: color, fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      Text(label,
          style: const TextStyle(color: _C.textSecondary, fontSize: 10.5)),
    ],
  );

  // ════════════════════════════════════════════════════════════════
  //  Customers summary
  // ════════════════════════════════════════════════════════════════
  Widget _buildCustomersCard(_AnalyticsData data) {
    final admins = data.totalUsers == 0 ? 0 : data.adminCount;
    final regular = data.totalUsers - admins;
    final adminRatio = data.totalUsers == 0 ? 0.0 : admins / data.totalUsers;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${data.totalUsers} total users',
                  style: const TextStyle(
                      color: _C.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold)),
              Text('${data.newUsersInPeriod} new in period',
                  style: const TextStyle(
                      color: _C.textSecondary, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: adminRatio,
              minHeight: 8,
              backgroundColor: _C.green.withOpacity(0.25),
              valueColor: const AlwaysStoppedAnimation(_C.purple),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _legendDot(_C.purple, 'Admins ($admins)'),
              const SizedBox(width: 16),
              _legendDot(_C.green, 'Customers ($regular)'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) => Row(
    children: [
      Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text(label,
          style: const TextStyle(color: _C.textSecondary, fontSize: 11.5)),
    ],
  );

  // ════════════════════════════════════════════════════════════════
  //  Helpers
  // ════════════════════════════════════════════════════════════════
  Widget _sectionTitle(String text) => Row(
    children: [
      Container(
          width: 3,
          height: 16,
          decoration: BoxDecoration(
              color: _C.cyan, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 8),
      Text(text,
          style: const TextStyle(
              color: _C.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.4)),
    ],
  );

  Widget _emptyCard(String msg) => Container(
    padding: const EdgeInsets.symmetric(vertical: 28),
    width: double.infinity,
    decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border)),
    child: Column(
      children: [
        const Icon(Icons.insights_outlined, color: _C.textMuted, size: 32),
        const SizedBox(height: 8),
        Text(msg,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _C.textSecondary, fontSize: 12.5)),
      ],
    ),
  );

  Widget _loadingState() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 60),
    child: Column(
      children: const [
        SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(
              strokeWidth: 2.5, color: _C.cyan),
        ),
        SizedBox(height: 12),
        Text('Crunching the numbers…',
            style: TextStyle(color: _C.textSecondary, fontSize: 12.5)),
      ],
    ),
  );

  Widget _errorState(String err) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border)),
    child: Text('Error loading analytics: $err',
        style: const TextStyle(color: _C.orange, fontSize: 12)),
  );

  String _fmt(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}K';
    return v.toStringAsFixed(0);
  }

  String _titleCase(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

// ═══════════════════════════════════════════════════════════════════
//  ANALYTICS DATA MODEL + COMPUTATION
// ═══════════════════════════════════════════════════════════════════
class _TrendPoint {
  final String label;
  final double revenue;
  _TrendPoint(this.label, this.revenue);
}

class _ProductRank {
  final String name;
  final double revenue;
  final int quantity;
  _ProductRank(this.name, this.revenue, this.quantity);
}

class _AnalyticsData {
  final double periodRevenue;
  final int periodOrders;
  final double avgOrderValue;
  final int totalUsers;
  final int newUsersInPeriod;
  final int adminCount;
  final int totalProducts;
  final int lowStock;
  final int outOfStock;
  final Map<String, int> statusCounts;
  final List<_TrendPoint> trend;
  final List<_ProductRank> topProducts;

  _AnalyticsData({
    required this.periodRevenue,
    required this.periodOrders,
    required this.avgOrderValue,
    required this.totalUsers,
    required this.newUsersInPeriod,
    required this.adminCount,
    required this.totalProducts,
    required this.lowStock,
    required this.outOfStock,
    required this.statusCounts,
    required this.trend,
    required this.topProducts,
  });

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  factory _AnalyticsData.compute({
    required List<QueryDocumentSnapshot> orders,
    required List<QueryDocumentSnapshot> products,
    required List<QueryDocumentSnapshot> users,
    required _Range range,
  }) {
    final now = DateTime.now();
    late DateTime start;
    int trendDays;
    switch (range) {
      case _Range.today:
        start = DateTime(now.year, now.month, now.day);
        trendDays = 1;
        break;
      case _Range.week:
        start = DateTime(now.year, now.month, now.day)
            .subtract(const Duration(days: 6));
        trendDays = 7;
        break;
      case _Range.month:
        start = DateTime(now.year, now.month, now.day)
            .subtract(const Duration(days: 29));
        trendDays = 30;
        break;
      case _Range.all:
        start = DateTime(2000);
        trendDays = 30; // still show a 30-day trend window for readability
        break;
    }

    // ── Orders within range ─────────────────────────────────────────
    double periodRevenue = 0;
    int periodOrders = 0;
    final statusCounts = <String, int>{};
    final productAgg = <String, _ProductRank>{};

    // trend buckets keyed by yyyy-mm-dd
    final trendStart =
    range == _Range.all ? now.subtract(const Duration(days: 29)) : start;
    final bucketDays = range == _Range.today ? 1 : trendDays;
    final buckets = <String, double>{};
    final bucketLabels = <String, String>{};
    for (int i = 0; i < bucketDays; i++) {
      final d = trendStart.add(Duration(days: i));
      final key = _dayKey(d);
      buckets[key] = 0;
      bucketLabels[key] = bucketDays <= 1
          ? '${d.hour}:00'
          : '${d.day} ${_months[d.month - 1]}';
    }

    for (final doc in orders) {
      final data = doc.data() as Map<String, dynamic>;
      final ts = data['createdAt'];
      final createdAt = ts is Timestamp ? ts.toDate() : null;
      final amount = _asDouble(data['totalAmount']);
      final status = ((data['status'] as String?) ?? 'pending').toLowerCase();
      final cancelled = status == 'cancelled' || status == 'canceled';

      // status distribution always reflects the selected range
      final inRange = range == _Range.all ||
          (createdAt != null && !createdAt.isBefore(start));
      if (inRange) {
        statusCounts[status] = (statusCounts[status] ?? 0) + 1;
      }

      if (inRange && !cancelled) {
        periodRevenue += amount;
        periodOrders += 1;

        // product breakdown
        final items = data['items'];
        if (items is List && items.isNotEmpty) {
          for (final raw in items) {
            if (raw is! Map) continue;
            final name = (raw['name'] ?? raw['productName'] ?? 'Unknown')
                .toString();
            final qty = _asInt(raw['quantity'] ?? raw['qty'] ?? 1);
            final price = _asDouble(raw['price'] ?? raw['amount']);
            final lineRevenue = price > 0 ? price * qty : amount;
            final existing = productAgg[name];
            if (existing == null) {
              productAgg[name] = _ProductRank(name, lineRevenue, qty);
            } else {
              productAgg[name] = _ProductRank(
                  name, existing.revenue + lineRevenue, existing.quantity + qty);
            }
          }
        } else {
          final singleName = (data['productName'] ?? data['service'] ?? 'Order')
              .toString();
          final qty = _asInt(data['quantity'] ?? 1);
          final existing = productAgg[singleName];
          if (existing == null) {
            productAgg[singleName] = _ProductRank(singleName, amount, qty);
          } else {
            productAgg[singleName] = _ProductRank(singleName,
                existing.revenue + amount, existing.quantity + qty);
          }
        }
      }

      // populate trend buckets (always over the trend window, independent of "today"/"all" period revenue rule)
      if (createdAt != null && !cancelled) {
        final key = _dayKey(createdAt);
        if (buckets.containsKey(key)) {
          buckets[key] = (buckets[key] ?? 0) + amount;
        }
      }
    }

    final trend = buckets.entries
        .map((e) => _TrendPoint(bucketLabels[e.key] ?? '', e.value))
        .toList();

    final topProducts = productAgg.values.toList()
      ..sort((a, b) => b.revenue.compareTo(a.revenue));

    // ── Products / inventory ────────────────────────────────────────
    int lowStock = 0;
    int outOfStock = 0;
    for (final doc in products) {
      final data = doc.data() as Map<String, dynamic>;
      final stock = _asInt(data['stock']);
      if (stock <= 0) {
        outOfStock++;
      } else if (stock <= 5) {
        lowStock++;
      }
    }

    // ── Users ───────────────────────────────────────────────────────
    int newUsersInPeriod = 0;
    int adminCount = 0;
    for (final doc in users) {
      final data = doc.data() as Map<String, dynamic>;
      final role = ((data['role'] as String?) ?? '').toLowerCase();
      if (role == 'admin') adminCount++;

      final ts = data['createdAt'];
      if (ts is Timestamp) {
        final createdAt = ts.toDate();
        final inRange = range == _Range.all || !createdAt.isBefore(start);
        if (inRange) newUsersInPeriod++;
      }
    }

    return _AnalyticsData(
      periodRevenue: periodRevenue,
      periodOrders: periodOrders,
      avgOrderValue: periodOrders == 0 ? 0 : periodRevenue / periodOrders,
      totalUsers: users.length,
      newUsersInPeriod: newUsersInPeriod,
      adminCount: adminCount,
      totalProducts: products.length,
      lowStock: lowStock,
      outOfStock: outOfStock,
      statusCounts: statusCounts,
      trend: trend,
      topProducts: topProducts.take(5).toList(),
    );
  }

  static String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static double _asDouble(dynamic v) {
    if (v is num) return v.toDouble();
    return 0;
  }

  static int _asInt(dynamic v) {
    if (v is num) return v.toInt();
    return 0;
  }
}

// ═══════════════════════════════════════════════════════════════════
//  STAT CARD (mirrors AdminDashboard's _StatCard)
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
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: _C.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(item.badge,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: _C.greenGlow,
                          fontSize: 9,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.value,
                  style: TextStyle(
                      color: item.color,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      height: 1)),
              const SizedBox(height: 3),
              Text(item.label,
                  style: const TextStyle(color: _C.textSecondary, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatItem {
  final String label, value, badge;
  final IconData icon;
  final Color color;
  const _StatItem(this.label, this.value, this.icon, this.color, this.badge);
}

// ═══════════════════════════════════════════════════════════════════
//  CUSTOM PAINTER – decorative grid (mirrors AdminDashboard's _GridPainter)
// ═══════════════════════════════════════════════════════════════════
class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF26C6DA).withOpacity(0.07)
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