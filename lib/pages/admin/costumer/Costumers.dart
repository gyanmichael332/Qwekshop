import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
// NOTE: add `url_launcher: ^6.2.0` (or latest) to pubspec.yaml if not already present.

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
  static const Color textPrimary   = Color(0xFFE6EDF3);
  static const Color textSecondary = Color(0xFF8B949E);
  static const Color textMuted     = Color(0xFF484F58);
}

final _db = FirebaseFirestore.instance;
CollectionReference get _usersCol => _db.collection('users');

// ═══════════════════════════════════════════════════════════════════
//  CUSTOMERS PAGE
// ═══════════════════════════════════════════════════════════════════
class Costumers extends StatefulWidget {
  const Costumers({super.key});

  @override
  State<Costumers> createState() => _CostumersState();
}

class _CostumersState extends State<Costumers>
    with TickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  late Animation<double>   _fadeAnim;

  late Stream<QuerySnapshot> _usersStream;

  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String _roleFilter = 'All';

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();

    _usersStream = _usersCol.snapshots();
    _searchCtrl.addListener(() {
      setState(() => _query = _searchCtrl.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _searchCtrl.dispose();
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
                  _buildSearchBar(),
                  const SizedBox(height: 14),
                  StreamBuilder<QuerySnapshot>(
                    stream: _usersStream,
                    builder: (_, snap) {
                      final docs = snap.data?.docs ?? [];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildStatsSection(docs),
                          const SizedBox(height: 24),
                          _buildRoleFilters(docs),
                          const SizedBox(height: 14),
                          _sectionTitle('All Customers'),
                          const SizedBox(height: 12),
                          _buildCustomerList(snap),
                        ],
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
                  colors: [_C.blue, Color(0xFF1E4C8A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.people_alt_rounded,
                  color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Customers',
                    style: TextStyle(
                        color: _C.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.3)),
                Text('User management',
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
              colors: [Color(0xFF0D1A2B), _C.surface],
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
                    color: _C.blue.withOpacity(0.07),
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
  //  Search bar
  // ════════════════════════════════════════════════════════════════
  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _C.border),
      ),
      child: TextField(
        controller: _searchCtrl,
        style: const TextStyle(color: _C.textPrimary, fontSize: 13),
        decoration: InputDecoration(
          hintText: 'Search by name, email or phone',
          hintStyle: const TextStyle(color: _C.textMuted, fontSize: 13),
          prefixIcon: const Icon(Icons.search_rounded,
              color: _C.textSecondary, size: 20),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
            icon: const Icon(Icons.close_rounded,
                color: _C.textSecondary, size: 18),
            onPressed: () => _searchCtrl.clear(),
          ),
          border: InputBorder.none,
          contentPadding:
          const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════
  //  Stats
  // ════════════════════════════════════════════════════════════════
  Widget _buildStatsSection(List<QueryDocumentSnapshot> docs) {
    final total = docs.length;

    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    final newThisWeek = docs.where((d) {
      final data = d.data() as Map<String, dynamic>;
      final ts = data['createdAt'];
      if (ts is! Timestamp) return false;
      return ts.toDate().isAfter(weekAgo);
    }).length;

    final admins = docs.where((d) {
      final data = d.data() as Map<String, dynamic>;
      final role = (data['role'] as String? ?? '').toLowerCase();
      return role == 'admin';
    }).length;

    final stats = [
      _StatItem('Total Customers', '$total', Icons.groups_rounded, _C.blue,
          total > 0 ? 'All time' : 'No data'),
      _StatItem('New This Week', '$newThisWeek', Icons.person_add_alt_1_rounded,
          _C.green, newThisWeek > 0 ? '+$newThisWeek' : 'No change'),
      _StatItem('Admins', '$admins', Icons.admin_panel_settings_rounded,
          _C.purple, admins > 0 ? 'Staff' : 'None'),
      _StatItem('Regular Users', '${total - admins}', Icons.person_rounded,
          _C.yellow, 'Customers'),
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
  //  Role filter chips
  // ════════════════════════════════════════════════════════════════
  Widget _buildRoleFilters(List<QueryDocumentSnapshot> docs) {
    final roles = <String>{'All'};
    for (final d in docs) {
      final data = d.data() as Map<String, dynamic>;
      final role = data['role'] as String?;
      if (role != null && role.trim().isNotEmpty) {
        roles.add(role[0].toUpperCase() + role.substring(1));
      }
    }

    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: roles.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final role = roles.elementAt(i);
          final selected = _roleFilter == role;
          return GestureDetector(
            onTap: () => setState(() => _roleFilter = role),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: selected ? _C.blue.withOpacity(0.15) : _C.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: selected ? _C.blue : _C.border, width: 1),
              ),
              child: Text(role,
                  style: TextStyle(
                      color: selected ? _C.blue : _C.textSecondary,
                      fontSize: 12,
                      fontWeight:
                      selected ? FontWeight.bold : FontWeight.w500)),
            ),
          );
        },
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════
  //  Customer list
  // ════════════════════════════════════════════════════════════════
  Widget _buildCustomerList(AsyncSnapshot<QuerySnapshot> snap) {
    if (snap.connectionState == ConnectionState.waiting) {
      return _listShimmer();
    }
    if (snap.hasError) {
      return _feedError(snap.error.toString());
    }

    var docs = snap.data?.docs ?? [];

    // role filter
    if (_roleFilter != 'All') {
      docs = docs.where((d) {
        final data = d.data() as Map<String, dynamic>;
        final role = (data['role'] as String? ?? '');
        return role.toLowerCase() == _roleFilter.toLowerCase();
      }).toList();
    }

    // search filter
    if (_query.isNotEmpty) {
      docs = docs.where((d) {
        final data = d.data() as Map<String, dynamic>;
        final name  = (data['fullName'] as String? ?? data['firstName'] as String? ?? '').toLowerCase();
        final email = (data['email'] as String? ?? '').toLowerCase();
        final phone = (data['phone'] as String? ?? '').toLowerCase();
        return name.contains(_query) ||
            email.contains(_query) ||
            phone.contains(_query);
      }).toList();
    }

    // newest first when createdAt exists
    docs.sort((a, b) {
      final da = (a.data() as Map<String, dynamic>)['createdAt'];
      final db = (b.data() as Map<String, dynamic>)['createdAt'];
      if (da is Timestamp && db is Timestamp) {
        return db.compareTo(da);
      }
      return 0;
    });

    if (docs.isEmpty) return _feedEmpty();

    return Container(
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border),
      ),
      child: Column(
        children: List.generate(docs.length, (i) {
          final doc  = docs[i];
          final data = doc.data() as Map<String, dynamic>;
          final isLast = i == docs.length - 1;
          return Column(
            children: [
              _CustomerTile(
                docId: doc.id,
                data: data,
                onTap: () => _showCustomerSheet(doc.id, data),
              ),
              if (!isLast)
                Divider(height: 1, color: _C.border, indent: 64, endIndent: 16),
            ],
          );
        }),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════
  //  Customer detail sheet
  // ════════════════════════════════════════════════════════════════
  void _showCustomerSheet(String docId, Map<String, dynamic> data) {
    final name  = data['fullName'] as String? ?? data['firstName'] as String? ?? 'Unknown';
    final email = data['email'] as String? ?? '';
    final phone = data['phone'] as String? ?? '';
    final role  = data['role'] as String? ?? 'customer';
    final photo = data['photoUrl'] as String?;
    final ts    = data['createdAt'];
    final joined = ts is Timestamp ? _formatDate(ts.toDate()) : 'Unknown';

    showModalBottomSheet(
      context: context,
      backgroundColor: _C.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                  color: _C.border, borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: _C.blue.withOpacity(0.15),
                    backgroundImage:
                    (photo != null && photo.isNotEmpty) ? NetworkImage(photo) : null,
                    child: (photo == null || photo.isEmpty)
                        ? Text(_initials(name),
                        style: const TextStyle(
                            color: _C.blue,
                            fontSize: 22,
                            fontWeight: FontWeight.bold))
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Text(name,
                      style: const TextStyle(
                          color: _C.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: _C.purple.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(role.toUpperCase(),
                        style: const TextStyle(
                            color: _C.purple,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5)),
                  ),
                  const SizedBox(height: 20),
                  _detailRow(Icons.email_outlined, 'Email',
                      email.isEmpty ? 'Not provided' : email),
                  _detailRow(Icons.phone_outlined, 'Phone',
                      phone.isEmpty ? 'Not provided' : phone),
                  _detailRow(Icons.calendar_today_outlined, 'Joined', joined),
                  _detailRow(Icons.badge_outlined, 'User ID', docId),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (phone.isNotEmpty)
                        Expanded(
                          child: _sheetActionButton(
                            icon: Icons.call_rounded,
                            label: 'Call',
                            color: _C.green,
                            onTap: () => _launch('tel:$phone'),
                          ),
                        ),
                      if (phone.isNotEmpty && email.isNotEmpty)
                        const SizedBox(width: 10),
                      if (email.isNotEmpty)
                        Expanded(
                          child: _sheetActionButton(
                            icon: Icons.mail_outline_rounded,
                            label: 'Email',
                            color: _C.blue,
                            onTap: () => _launch('mailto:$email'),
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
  }

  Widget _detailRow(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Icon(icon, color: _C.textSecondary, size: 16),
        const SizedBox(width: 10),
        Text('$label: ',
            style: const TextStyle(
                color: _C.textSecondary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600)),
        Expanded(
          child: Text(value,
              style: const TextStyle(color: _C.textPrimary, fontSize: 12.5),
              overflow: TextOverflow.ellipsis),
        ),
      ],
    ),
  );

  Widget _sheetActionButton(
      {required IconData icon,
        required String label,
        required Color color,
        required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    color: color, fontSize: 13, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Future<void> _launch(String uri) async {
    final url = Uri.parse(uri);
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Could not open link'),
        backgroundColor: _C.surface2,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ));
    }
  }

  // ════════════════════════════════════════════════════════════════
  //  Helpers
  // ════════════════════════════════════════════════════════════════
  Widget _sectionTitle(String text) => Row(
    children: [
      Container(
          width: 3,
          height: 16,
          decoration: BoxDecoration(
              color: _C.blue, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 8),
      Text(text,
          style: const TextStyle(
              color: _C.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.4)),
    ],
  );

  Widget _listShimmer() => Container(
    decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border)),
    child: Column(
      children: List.generate(
        4,
            (_) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              const CircleAvatar(radius: 18, backgroundColor: _C.surface2),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(height: 11, width: 140, color: _C.surface2),
                    const SizedBox(height: 6),
                    Container(height: 9, width: 90, color: _C.surface2),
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
        Icon(Icons.people_outline_rounded, color: _C.textMuted, size: 36),
        SizedBox(height: 8),
        Text('No customers found',
            style: TextStyle(color: _C.textSecondary, fontSize: 13)),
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
        style: const TextStyle(color: _C.orange, fontSize: 12)),
  );

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }
}

// ═══════════════════════════════════════════════════════════════════
//  CUSTOMER TILE
// ═══════════════════════════════════════════════════════════════════
class _CustomerTile extends StatelessWidget {
  final String docId;
  final Map<String, dynamic> data;
  final VoidCallback onTap;

  const _CustomerTile({
    required this.docId,
    required this.data,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final name  = data['fullName'] as String? ?? data['firstName'] as String? ?? 'Unknown';
    final email = data['email'] as String? ?? '';
    final phone = data['phone'] as String? ?? '';
    final role  = (data['role'] as String? ?? 'customer');
    final photo = data['photoUrl'] as String?;
    final sub   = email.isNotEmpty ? email : (phone.isNotEmpty ? phone : 'No contact info');

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: _C.blue.withOpacity(0.15),
              backgroundImage:
              (photo != null && photo.isNotEmpty) ? NetworkImage(photo) : null,
              child: (photo == null || photo.isEmpty)
                  ? Text(_initials(name),
                  style: const TextStyle(
                      color: _C.blue,
                      fontSize: 12,
                      fontWeight: FontWeight.bold))
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          color: _C.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(sub,
                      style: const TextStyle(
                          color: _C.textSecondary, fontSize: 11),
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: role.toLowerCase() == 'admin'
                    ? _C.purple.withOpacity(0.15)
                    : _C.green.withOpacity(0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(role,
                  style: TextStyle(
                      color: role.toLowerCase() == 'admin' ? _C.purple : _C.greenGlow,
                      fontSize: 10,
                      fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right_rounded,
                color: _C.textMuted, size: 18),
          ],
        ),
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
      ..color = const Color(0xFF58A6FF).withOpacity(0.07)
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