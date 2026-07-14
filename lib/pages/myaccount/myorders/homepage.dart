import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

// NOTE: add these to pubspec.yaml if not already present:
//   image_picker: ^1.0.0
//   firebase_storage: ^11.0.0
// Both work on Android/iOS/Web out of the box with this file — no
// platform-specific code needed since everything below reads/writes
// bytes (Uint8List) instead of dart:io File.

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
//  ORDERS PAGE
// ═══════════════════════════════════════════════════════════════════════
class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage>
    with SingleTickerProviderStateMixin {
  // ── Existing service (unchanged) ─────────────────────────────────────
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── New state ────────────────────────────────────────────────────────
  late TabController _tabCtrl;
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  static const _tabs = ['All', 'Pending', 'Completed', 'Cancelled'];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Filter orders by tab + search ────────────────────────────────────
  List<QueryDocumentSnapshot> _filter(List<QueryDocumentSnapshot> docs) {
    final tab = _tabs[_tabCtrl.index];
    List<QueryDocumentSnapshot> result = docs;

    // Status filter (existing logic preserved)
    if (tab != 'All') {
      result = result
          .where((d) =>
      (d.data() as Map)['status']?.toString().toLowerCase() ==
          tab.toLowerCase())
          .toList();
    }

    // Search filter (new)
    if (_searchQuery.isNotEmpty) {
      result = result.where((d) {
        final o = d.data() as Map<String, dynamic>;
        final name = (o['fullName'] ?? '').toString().toLowerCase();
        final id   = d.id.toLowerCase();
        return name.contains(_searchQuery.toLowerCase()) ||
            id.contains(_searchQuery.toLowerCase());
      }).toList();
    }

    return result;
  }

  // ── Update order status (new) ─────────────────────────────────────────
  Future<void> _updateStatus(String docId, String newStatus) async {
    await _db.collection('orders').doc(docId).update({'status': newStatus});
  }

  final userId = FirebaseAuth.instance.currentUser!.uid;

  // ════════════════════════════════════════════════════════════════════
  //  BUILD
  // ════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _K.bg,
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [_buildSliverHeader()],
        body: StreamBuilder<QuerySnapshot>(
          // ── Existing Firestore stream (unchanged) ──────────────────
          stream: _db

              .collection('orders')
              .where('userId', isEqualTo: userId)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(
                  child: CircularProgressIndicator(color: _K.green));
            }

            final all      = snapshot.data!.docs;
            final filtered = _filter(all);

            // Tab counts (new)
            final counts = {
              for (var t in _tabs)
                t: t == 'All'
                    ? all.length
                    : all
                    .where((d) =>
                (d.data() as Map)['status']
                    ?.toString()
                    .toLowerCase() ==
                    t.toLowerCase())
                    .length,
            };

            if (filtered.isEmpty) return _buildEmpty();

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final doc   = filtered[index];
                final order = doc.data() as Map<String, dynamic>;
                return _buildOrderCard(doc.id, order, counts);
              },
            );
          },
        ),
      ),
    );
  }

  // ── Sliver header: AppBar + search + tabs ────────────────────────────
  SliverAppBar _buildSliverHeader() {
    return SliverAppBar(
      backgroundColor: _K.green,
      pinned: true,
      floating: false,
      expandedHeight: 140,
      elevation: 0,
      iconTheme: const IconThemeData(color: _K.white),
      title: const Text(
        "Orders",
        style: TextStyle(
            color: _K.white,
            fontWeight: FontWeight.bold,
            fontSize: 18),
      ),
      centerTitle: true,
      flexibleSpace: FlexibleSpaceBar(
        background: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 56, 16, 0),
            child: Column(
              children: [
                // Search bar (new)
                Container(
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    style: const TextStyle(color: _K.white, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Search by name or order ID…',
                      hintStyle: const TextStyle(
                          color: Colors.white60, fontSize: 13),
                      prefixIcon: const Icon(Icons.search_rounded,
                          color: Colors.white70, size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? GestureDetector(
                        onTap: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                        child: const Icon(Icons.close_rounded,
                            color: Colors.white70, size: 18),
                      )
                          : null,
                      border: InputBorder.none,
                      contentPadding:
                      const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v.trim()),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottom: TabBar(
        controller: _tabCtrl,
        onTap: (_) => setState(() {}),
        isScrollable: true,
        indicatorColor: _K.white,
        indicatorWeight: 3,
        labelColor: _K.white,
        unselectedLabelColor: Colors.white60,
        labelStyle: const TextStyle(
            fontWeight: FontWeight.bold, fontSize: 13),
        tabs: _tabs
            .map((t) => Tab(text: t))
            .toList(),
      ),
    );
  }

  // ── Order card ────────────────────────────────────────────────────────
  Widget _buildOrderCard(
      String docId, Map<String, dynamic> order, Map counts) {
    final status    = order['status'] ?? 'pending';
    final total     = (order['total'] ?? 0).toDouble();
    final fullName  = order['fullName'] ?? 'Customer';
    final createdAt = order['createdAt'];
    final items     = (order['items'] as List?) ?? [];
    final shortId   = docId.length > 8 ? docId.substring(0, 8).toUpperCase() : docId;

    return Container(
      decoration: BoxDecoration(
        color: _K.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: _K.green.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          // ── Header row ──────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                // Avatar initials
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _K.greenSurface,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      fullName.isNotEmpty
                          ? fullName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: _K.green),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fullName,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: _K.textDark),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Order #$shortId',
                        style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade400,
                            letterSpacing: 0.4),
                      ),
                    ],
                  ),
                ),
                _statusChip(status),
              ],
            ),
          ),

          Divider(height: 1, color: Colors.green.shade50),

          // ── Info row ────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(
              children: [
                _infoTile(
                  Icons.calendar_today_outlined,
                  createdAt == null
                      ? '—'
                      : DateFormat('dd MMM yyyy').format(
                      createdAt.toDate()),
                ),
                const SizedBox(width: 16),
                _infoTile(
                  Icons.access_time_rounded,
                  createdAt == null
                      ? ''
                      : DateFormat('hh:mm a').format(
                      createdAt.toDate()),
                ),
                const Spacer(),
                _infoTile(
                    Icons.shopping_bag_outlined, '${items.length} items'),
              ],
            ),
          ),

          Divider(height: 1, color: Colors.green.shade50),

          // ── Total + actions ─────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Amount',
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey),
                    ),
                    Text(
                      'GHS ${total.toStringAsFixed(2)}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: _K.green),
                    ),
                  ],
                ),
                const Spacer(),

                // View details button (existing logic preserved)
                TextButton.icon(
                  onPressed: () => _showOrderDetails(docId, order),
                  style: TextButton.styleFrom(
                      foregroundColor: _K.green,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8)),
                  icon: const Icon(Icons.receipt_long_rounded, size: 17),
                  label: const Text('Details',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),

                // Status update menu (new)
                if (status == 'pending')
                  PopupMenuButton<String>(
                    icon: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: _K.greenSurface,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.more_vert_rounded,
                          color: _K.green, size: 18),
                    ),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    onSelected: (v) => _updateStatus(docId, v),
                    itemBuilder: (_) => [
                      _menuItem('completed', Icons.check_circle_outline_rounded,
                          Colors.green, 'Mark Completed'),
                      _menuItem('cancelled', Icons.cancel_outlined,
                          Colors.redAccent, 'Cancel Order'),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _menuItem(
      String value, IconData icon, Color color, String label) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Text(label,
              style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 13)),
        ],
      ),
    );
  }

  Widget _infoTile(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: Colors.grey.shade400),
        const SizedBox(width: 4),
        Text(text,
            style:
            TextStyle(fontSize: 12, color: Colors.grey.shade500)),
      ],
    );
  }

  // ── Empty state ────────────────────────────────────────────────────────
  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.receipt_long_outlined,
              size: 72, color: Colors.green.shade200),
          const SizedBox(height: 14),
          Text(
            _searchQuery.isNotEmpty
                ? 'No orders match "$_searchQuery"'
                : 'No orders yet',
            style: const TextStyle(
                fontSize: 15,
                color: Colors.grey,
                fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  // ── Status chip (existing logic, new green theme) ────────────────────
  Widget _statusChip(String status) {
    Color bg;
    Color fg;
    IconData icon;

    switch (status.toLowerCase()) {
      case 'completed':
        bg   = const Color(0xFFE8F5E9);
        fg   = _K.green;
        icon = Icons.check_circle_rounded;
        break;
      case 'cancelled':
        bg   = const Color(0xFFFFEBEE);
        fg   = Colors.redAccent;
        icon = Icons.cancel_rounded;
        break;
      default: // pending
        bg   = const Color(0xFFFFF8E1);
        fg   = Colors.orange;
        icon = Icons.hourglass_top_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(
            status[0].toUpperCase() + status.substring(1),
            style: TextStyle(
                color: fg,
                fontWeight: FontWeight.bold,
                fontSize: 11),
          ),
        ],
      ),
    );
  }

  // ── Order details bottom sheet (existing logic, new style) ──────────
  void _showOrderDetails(String docId, Map<String, dynamic> order) {
    final items     = (order['items'] as List?) ?? [];
    final status    = order['status'] ?? 'pending';
    final total     = (order['total'] ?? 0).toDouble();
    final discount  = (order['discount'] ?? 0).toDouble();
    final delivery  = (order['deliveryFee'] ?? 0).toDouble();
    final payment   = order['paymentMethod'] ?? '—';
    final address   = order['address'] ?? '—';
    final note      = order['note'] ?? '';
    final shortId   = docId.length > 8 ? docId.substring(0, 8).toUpperCase() : docId;

    // Only Mobile Money orders need a payment-proof screenshot (new).
    final isMomoOrder = payment.toString().toLowerCase().contains('momo') ||
        payment.toString().toLowerCase().contains('mobile money');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,           // full height
      backgroundColor: Colors.transparent,
      builder: (_) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          maxChildSize: 0.95,
          minChildSize: 0.4,
          builder: (_, ctrl) => Container(
            decoration: const BoxDecoration(
              color: _K.white,
              borderRadius:
              BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                // Handle
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                // Header
                Padding(
                  padding:
                  const EdgeInsets.fromLTRB(20, 14, 20, 10),
                  child: Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Order Details",
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: _K.textDark),
                          ),
                          Text(
                            'Order #$shortId',
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade400),
                          ),
                        ],
                      ),
                      const Spacer(),
                      _statusChip(status),
                    ],
                  ),
                ),
                Divider(color: Colors.green.shade50),

                // Scrollable content
                Expanded(
                  child: ListView(
                    controller: ctrl,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    children: [
                      // Delivery info (new)
                      _detailSection('Delivery Info', [
                        _detailRow(Icons.person_outline_rounded,
                            'Customer', order['fullName'] ?? '—'),
                        _detailRow(Icons.location_on_outlined,
                            'Address', address),
                        _detailRow(Icons.payment_outlined,
                            'Payment', payment),
                        if (order['momoNumber'] != null)
                          _detailRow(Icons.phone_android_rounded,
                              'MoMo No.', order['momoNumber']),
                        if (note.isNotEmpty)
                          _detailRow(Icons.edit_note_rounded,
                              'Note', note),
                      ]),

                      // Payment screenshot uploader (new — works on
                      // Android, iOS and Web)
                      if (isMomoOrder) ...[
                        const SizedBox(height: 18),
                        _detailSection('Payment Proof', []),
                        const SizedBox(height: 8),
                        _PaymentProofUploader(
                          docId: docId,
                          initialUrl:
                          order['paymentProofUrl'] as String?,
                          initialUploadedAt:
                          order['paymentProofUploadedAt']
                          as Timestamp?,
                        ),
                      ],

                      const SizedBox(height: 18),

                      // Items list (existing logic preserved)
                      _detailSection(
                          'Items (${items.length})', []),
                      ...List.generate(items.length, (i) {
                        final item =
                        items[i] as Map<String, dynamic>;
                        final lineTotal = ((item['price'] ?? 0) *
                            (item['quantity'] ?? 1))
                            .toStringAsFixed(2);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _K.greenSurface,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item['productName'] ?? '',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: _K.textDark),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'GHS ${item['price']} × ${item['quantity']}',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade500),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                'GHS $lineTotal',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: _K.green,
                                    fontSize: 13),
                              ),
                            ],
                          ),
                        );
                      }),

                      const SizedBox(height: 14),

                      // Price summary (new)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _K.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: Colors.green.shade100),
                        ),
                        child: Column(
                          children: [
                            _sheetSummaryRow(
                                'Subtotal',
                                order['subtotal'] != null
                                    ? (order['subtotal'] as num)
                                    .toDouble()
                                    : total),
                            if (discount > 0)
                              _sheetSummaryRow('Discount', discount,
                                  isDiscount: true),
                            _sheetSummaryRow('Delivery', delivery,
                                isFree: true),
                            Divider(color: Colors.green.shade100),
                            _sheetSummaryRow('Total', total,
                                isBold: true),
                          ],
                        ),
                      ),

                      // Status change buttons (new — only for pending)
                      if (status == 'pending') ...[
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  _updateStatus(docId, 'cancelled');
                                  Navigator.pop(context);
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.redAccent,
                                  side: const BorderSide(
                                      color: Colors.redAccent),
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                      BorderRadius.circular(30)),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12),
                                ),
                                icon: const Icon(
                                    Icons.cancel_outlined,
                                    size: 17),
                                label: const Text('Cancel',
                                    style: TextStyle(
                                        fontWeight:
                                        FontWeight.bold)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  _updateStatus(docId, 'completed');
                                  Navigator.pop(context);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _K.green,
                                  foregroundColor: _K.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                      BorderRadius.circular(30)),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12),
                                ),
                                icon: const Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: 17),
                                label: const Text('Complete',
                                    style: TextStyle(
                                        fontWeight:
                                        FontWeight.bold)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailSection(String title, List<Widget> rows) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: _K.textDark)),
        const SizedBox(height: 8),
        ...rows,
      ],
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: _K.green),
          const SizedBox(width: 8),
          Text('$label: ',
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _K.textMid)),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontSize: 13, color: Colors.black54)),
          ),
        ],
      ),
    );
  }

  Widget _sheetSummaryRow(String label, double value,
      {bool isBold = false,
        bool isFree = false,
        bool isDiscount = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: isBold ? 14 : 12,
                  fontWeight:
                  isBold ? FontWeight.bold : FontWeight.normal,
                  color: isBold ? _K.textDark : Colors.grey.shade500)),
          Text(
            isFree
                ? 'FREE'
                : isDiscount
                ? '− GHS ${value.toStringAsFixed(2)}'
                : 'GHS ${value.toStringAsFixed(2)}',
            style: TextStyle(
                fontSize: isBold ? 15 : 12,
                fontWeight:
                isBold ? FontWeight.bold : FontWeight.w500,
                color: isFree
                    ? _K.green
                    : isDiscount
                    ? Colors.redAccent
                    : isBold
                    ? _K.green
                    : _K.textDark),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
//  PAYMENT PROOF UPLOADER (new — self-contained, drops into the sheet)
// ═══════════════════════════════════════════════════════════════════════
//  Lets the buyer pick a screenshot of their MoMo payment and uploads it
//  to Firebase Storage under `payment_proofs/{orderId}_{timestamp}.jpg`,
//  then writes the download URL back onto the order document as
//  `paymentProofUrl` (+ `paymentProofUploadedAt`). Does not touch any
//  existing order fields or logic.
//
//  Cross-platform note: everything here works with Uint8List bytes
//  (via XFile.readAsBytes() and Storage's putData) instead of dart:io
//  File — dart:io.File has no web implementation, so this is what makes
//  the picker/upload/preview work identically on Android, iOS and Web.
// ═══════════════════════════════════════════════════════════════════════
class _PaymentProofUploader extends StatefulWidget {
  final String docId;
  final String? initialUrl;
  final Timestamp? initialUploadedAt;

  const _PaymentProofUploader({
    required this.docId,
    required this.initialUrl,
    this.initialUploadedAt,
  });

  @override
  State<_PaymentProofUploader> createState() => _PaymentProofUploaderState();
}

class _PaymentProofUploaderState extends State<_PaymentProofUploader> {
  static const int _maxBytes = 5 * 1024 * 1024; // 5MB cap

  String? _remoteUrl;
  Uint8List? _localBytes;
  DateTime? _uploadedAt;
  bool _uploading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _remoteUrl  = widget.initialUrl;
    _uploadedAt = widget.initialUploadedAt?.toDate();
  }

  // ── Source picker (Camera / Gallery) — works on Android, iOS & Web ───
  Future<ImageSource?> _askSource() {
    return showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: _K.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 4),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2)),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined,
                  color: _K.green),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined,
                  color: _K.green),
              title: const Text('Take a Photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndUpload() async {
    setState(() => _error = null);

    final source = await _askSource();
    if (source == null) return; // user dismissed the sheet

    final picked = await ImagePicker().pickImage(
      source: source,
      imageQuality: 75,
      maxWidth: 1600,
    );
    if (picked == null) return;

    // Read as bytes — works the same on Android/iOS/Web (unlike
    // dart:io.File, which throws on web).
    final bytes = await picked.readAsBytes();

    if (bytes.lengthInBytes > _maxBytes) {
      setState(() {
        _error = 'That image is too large (max 5MB). Please pick a smaller '
            'screenshot or reduce your camera resolution.';
      });
      return;
    }

    setState(() {
      _localBytes = bytes;
      _uploading  = true;
    });

    try {
      final ref = FirebaseStorage.instance.ref().child(
          'payment_proofs/${widget.docId}_${DateTime.now().millisecondsSinceEpoch}.jpg');

      await ref.putData(
        bytes,
        SettableMetadata(contentType: _contentTypeFor(picked.name)),
      );
      final url = await ref.getDownloadURL();

      await FirebaseFirestore.instance
          .collection('orders')
          .doc(widget.docId)
          .update({
        'paymentProofUrl': url,
        'paymentProofUploadedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      setState(() {
        _remoteUrl  = url;
        _uploadedAt = DateTime.now();
        _uploading  = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _error     = 'Upload failed. Please check your connection and try again.';
      });
    }
  }

  // ── Remove the attached proof (new — completes the CRUD loop) ────────
  Future<void> _removeProof() async {
    setState(() {
      _uploading = true;
      _error     = null;
    });
    try {
      if (_remoteUrl != null) {
        try {
          await FirebaseStorage.instance.refFromURL(_remoteUrl!).delete();
        } catch (_) {
          // Best-effort: ignore if the file is already gone or the URL
          // can't be resolved back to a storage ref.
        }
      }
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(widget.docId)
          .update({
        'paymentProofUrl': FieldValue.delete(),
        'paymentProofUploadedAt': FieldValue.delete(),
      });

      if (!mounted) return;
      setState(() {
        _remoteUrl  = null;
        _localBytes = null;
        _uploadedAt = null;
        _uploading  = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _error     = 'Could not remove the screenshot. Please try again.';
      });
    }
  }

  String _contentTypeFor(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png'))  return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  void _openFullScreen(ImageProvider image) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            InteractiveViewer(
              child: Image(image: image, fit: BoxFit.contain),
            ),
            Positioned(
              top: 4,
              right: 4,
              child: IconButton(
                icon: const Icon(Icons.close_rounded,
                    color: Colors.white, size: 26),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = _remoteUrl != null || _localBytes != null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _K.greenSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _K.green.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                hasImage
                    ? Icons.verified_rounded
                    : Icons.upload_file_rounded,
                color: _K.green,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hasImage
                      ? 'Payment screenshot attached'
                      : 'No screenshot attached yet',
                  style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: _K.textDark),
                ),
              ),
            ],
          ),
          if (hasImage && _uploadedAt != null) ...[
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.only(left: 26),
              child: Text(
                'Uploaded ${DateFormat('dd MMM yyyy, hh:mm a').format(_uploadedAt!)}',
                style: TextStyle(fontSize: 10.5, color: _K.textMid),
              ),
            ),
          ],
          const SizedBox(height: 10),

          if (hasImage)
            GestureDetector(
              onTap: () => _openFullScreen(
                _localBytes != null
                    ? MemoryImage(_localBytes!) as ImageProvider
                    : NetworkImage(_remoteUrl!),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  children: [
                    _localBytes != null
                        ? Image.memory(
                      _localBytes!,
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    )
                        : Image.network(
                      _remoteUrl!,
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      loadingBuilder: (_, child, progress) {
                        if (progress == null) return child;
                        return Container(
                          height: 160,
                          color: _K.white,
                          child: const Center(
                            child: CircularProgressIndicator(
                                color: _K.green, strokeWidth: 2),
                          ),
                        );
                      },
                      errorBuilder: (_, __, ___) => Container(
                        height: 160,
                        color: _K.white,
                        child: const Center(
                          child: Icon(Icons.broken_image_outlined,
                              color: Colors.grey),
                        ),
                      ),
                    ),
                    if (_uploading)
                      Positioned.fill(
                        child: Container(
                          color: Colors.black.withOpacity(0.45),
                          child: const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                      color: _K.white, strokeWidth: 2.5),
                                ),
                                SizedBox(height: 6),
                                Text('Working…',
                                    style: TextStyle(
                                        color: _K.white, fontSize: 11)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Icon(Icons.zoom_in_rounded,
                          color: Colors.white.withOpacity(0.85), size: 18),
                    ),
                  ],
                ),
              ),
            )
          else
            GestureDetector(
              onTap: _uploading ? null : _pickAndUpload,
              child: Container(
                height: 110,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: _K.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _K.green.withOpacity(0.4),
                    style: BorderStyle.solid,
                    width: 1.2,
                  ),
                ),
                child: _uploading
                    ? const Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        color: _K.green, strokeWidth: 2.5),
                  ),
                )
                    : Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_photo_alternate_outlined,
                          color: _K.green, size: 26),
                      const SizedBox(height: 6),
                      Text(
                        'Tap to upload payment screenshot',
                        style: TextStyle(
                            fontSize: 12,
                            color: _K.textMid,
                            fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _uploading ? null : _pickAndUpload,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _K.green,
                    side: BorderSide(color: _K.green.withOpacity(0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: Icon(
                      hasImage
                          ? Icons.refresh_rounded
                          : Icons.photo_library_outlined,
                      size: 16),
                  label: Text(
                    hasImage ? 'Replace Screenshot' : 'Choose Screenshot',
                    style: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              if (hasImage) ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _uploading ? null : _removeProof,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                    side: BorderSide(color: Colors.redAccent.withOpacity(0.5)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Icon(Icons.delete_outline_rounded, size: 17),
                ),
              ],
            ],
          ),

          if (_error != null) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(Icons.error_outline_rounded,
                      size: 14, color: Colors.redAccent),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(_error!,
                      style: const TextStyle(
                          fontSize: 11.5, color: Colors.redAccent)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ── Constant shorthand used inside card ──────────────────────────────
extension _KExtra on _K {
  static const Color greenSurface = Color(0xFFE8F5E9);
  static const Color textMid      = Color(0xFF4E6B52);
}