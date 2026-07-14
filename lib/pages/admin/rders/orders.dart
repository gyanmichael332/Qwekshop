import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';

// ───────────────────────── THEME ─────────────────────────
class _C {
  static const Color bg = Color(0xFF080C10);
  static const Color surface = Color(0xFF0F1419);
  static const Color card = Color(0xFF141C24);
  static const Color border = Color(0xFF1E2A35);
  static const Color accent = Color(0xFF00D4FF);
  static const Color green = Color(0xFF00C57A);
  static const Color yellow = Color(0xFFFFB800);
  static const Color red = Color(0xFFFF4757);
  static const Color blue = Color(0xFF4D9FFF);
  static const Color purple = Color(0xFFAB7DF8);
  static const Color textPrimary = Color(0xFFEDF2F7);
  static const Color textSecondary = Color(0xFF637085);
  static const Color textMuted = Color(0xFF3D4F61);
}

// ───────────────────────── STATUS CONFIG ─────────────────────────
class _StatusConfig {
  final Color color;
  final Color bg;
  final IconData icon;
  final String label;

  const _StatusConfig({
    required this.color,
    required this.bg,
    required this.icon,
    required this.label,
  });
}

_StatusConfig _statusConfig(String status) {
  switch (status.toLowerCase()) {
    case 'processing':
      return _StatusConfig(
        color: _C.blue,
        bg: Color(0xFF0D1E35),
        icon: Icons.hourglass_top_rounded,
        label: 'Processing',
      );
    case 'shipped':
      return _StatusConfig(
        color: _C.purple,
        bg: Color(0xFF1A1030),
        icon: Icons.local_shipping_rounded,
        label: 'Shipped',
      );
    case 'delivered':
      return _StatusConfig(
        color: _C.green,
        bg: Color(0xFF051A12),
        icon: Icons.check_circle_rounded,
        label: 'Delivered',
      );
    case 'cancelled':
      return _StatusConfig(
        color: _C.red,
        bg: Color(0xFF200C0C),
        icon: Icons.cancel_rounded,
        label: 'Cancelled',
      );
    default:
      return _StatusConfig(
        color: _C.yellow,
        bg: Color(0xFF1E1800),
        icon: Icons.schedule_rounded,
        label: 'Pending',
      );
  }
}

// ───────────────────────── PAGE ─────────────────────────
class AdminOrders extends StatelessWidget {
  const AdminOrders({super.key});

  @override
  Widget build(BuildContext context) {
    final orders = FirebaseFirestore.instance
        .collection('orders')
        .orderBy('createdAt', descending: true);

    return Scaffold(
      backgroundColor: _C.bg,
      appBar: _buildAppBar(context),
      body: StreamBuilder<QuerySnapshot>(
        stream: orders.snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: _C.accent,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Loading orders...',
                    style: TextStyle(
                      color: _C.textSecondary,
                      fontSize: 13,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            );
          }

          if (!snap.hasData || snap.data!.docs.isEmpty) {
            return _buildEmptyState();
          }

          final docs = snap.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final doc = docs[i];
              final data = doc.data() as Map<String, dynamic>;

              final name = data['fullName'] ?? 'Unknown';
              final total = (data['total'] ?? 0).toDouble();
              final status = data['status'] ?? 'pending';
              final cfg = _statusConfig(status);

              return _OrderCard(
                id: doc.id,
                name: name,
                total: total,
                status: status,
                cfg: cfg,
                onTap: () => _showDetails(context, doc.id, data),
              );
            },
          );
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: _C.surface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
        color: _C.textSecondary,
        onPressed: () => Navigator.maybePop(context),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Orders',
            style: TextStyle(
              color: _C.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
            ),
          ),
          Text(
            'Manage & track all orders',
            style: TextStyle(
              color: _C.textSecondary,
              fontSize: 11,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: _C.border),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: _C.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _C.border),
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: _C.textMuted,
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No Orders Yet',
            style: TextStyle(
              color: _C.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Orders will appear here once placed',
            style: TextStyle(color: _C.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  // ───────────────────────── DETAILS ─────────────────────────
  void _showDetails(BuildContext context, String id, Map<String, dynamic> data) {
    final items = data['items'] as List? ?? [];
    final status = data['status'] ?? 'pending';
    final cfg = _statusConfig(status);

    // NEW: pull the customer-uploaded payment screenshot reference, if any.
    // This can be a Storage path, a gs:// URI, or a direct https URL —
    // _PaymentScreenshot resolves it via Firebase Storage as needed.
    final screenshotRef = (data['paymentProofUrl'] ?? '').toString();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, controller) => Container(
          decoration: BoxDecoration(
            color: _C.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: _C.border),
          ),
          child: Column(
            children: [
              // Handle
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 8),
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _C.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Order Details',
                            style: const TextStyle(
                              color: _C.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '#${id.substring(0, 8).toUpperCase()}',
                            style: TextStyle(
                              color: _C.textSecondary,
                              fontSize: 12,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                    ),
                    _StatusBadge(cfg: cfg),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              Divider(color: _C.border, height: 1),

              // Scrollable content
              Expanded(
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.all(20),
                  children: [
                    // Customer Info
                    _SectionLabel(label: 'Customer'),
                    const SizedBox(height: 10),
                    _InfoGrid(items: [
                      _InfoItem(icon: Icons.person_outline_rounded, label: 'Name', value: data['fullName']),
                      _InfoItem(icon: Icons.phone_outlined, label: 'Phone', value: data['momoNumber']),
                      _InfoItem(icon: Icons.location_on_outlined, label: 'Address', value: data['address']),
                      _InfoItem(icon: Icons.payment_outlined, label: 'Payment', value: data['paymentMethod']),
                    ]),

                    // NEW: Payment Screenshot section
                    const SizedBox(height: 24),
                    _SectionLabel(label: 'Payment Screenshot'),
                    const SizedBox(height: 10),
                    _PaymentScreenshot(value: screenshotRef),

                    const SizedBox(height: 24),
                    _SectionLabel(label: 'Items Ordered'),
                    const SizedBox(height: 10),

                    ...items.map((e) {
                      final item = e as Map<String, dynamic>;
                      return _ItemRow(
                        name: item['productName'] ?? '',
                        qty: item['quantity'],
                        price: item['price'],
                      );
                    }),

                    const SizedBox(height: 24),
                    _SectionLabel(label: 'Summary'),
                    const SizedBox(height: 10),

                    _SummaryCard(
                      subtotal: data['subtotal'],
                      discount: data['discount'],
                      delivery: data['deliveryFee'],
                      total: data['total'],
                    ),

                    if ((data['note'] ?? '').toString().isNotEmpty) ...[
                      const SizedBox(height: 24),
                      _SectionLabel(label: 'Note'),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _C.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _C.border),
                        ),
                        child: Text(
                          data['note'].toString(),
                          style: const TextStyle(
                            color: _C.textSecondary,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 28),
                    _SectionLabel(label: 'Update Status'),
                    const SizedBox(height: 12),

                    _ActionButton(
                      label: 'Mark as Processing',
                      icon: Icons.hourglass_top_rounded,
                      color: _C.blue,
                      onTap: () => _updateStatus(id, 'processing'),
                    ),
                    const SizedBox(height: 8),
                    _ActionButton(
                      label: 'Mark as Shipped',
                      icon: Icons.local_shipping_rounded,
                      color: _C.purple,
                      onTap: () => _updateStatus(id, 'shipped'),
                    ),
                    const SizedBox(height: 8),
                    _ActionButton(
                      label: 'Mark as Delivered',
                      icon: Icons.check_circle_rounded,
                      color: _C.green,
                      onTap: () => _updateStatus(id, 'delivered'),
                    ),
                    const SizedBox(height: 8),
                    _ActionButton(
                      label: 'Cancel Order',
                      icon: Icons.cancel_rounded,
                      color: _C.red,
                      onTap: () => _updateStatus(id, 'cancelled'),
                      outlined: true,
                    ),

                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────────── UPDATE STATUS ─────────────────────────
  Future<void> _updateStatus(String id, String status) async {
    await FirebaseFirestore.instance
        .collection('orders')
        .doc(id)
        .update({'status': status});
  }
}

// ───────────────────────── ORDER CARD ─────────────────────────
class _OrderCard extends StatelessWidget {
  final String id, name, status;
  final double total;
  final _StatusConfig cfg;
  final VoidCallback onTap;

  const _OrderCard({
    required this.id,
    required this.name,
    required this.total,
    required this.status,
    required this.cfg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: _C.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _C.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Status icon bubble
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: cfg.bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cfg.color.withOpacity(0.25)),
                ),
                child: Icon(cfg.icon, color: cfg.color, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: _C.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          '#${id.substring(0, 8).toUpperCase()}',
                          style: TextStyle(
                            color: _C.textMuted,
                            fontSize: 11,
                            fontFamily: 'monospace',
                          ),
                        ),
                        const SizedBox(width: 8),
                        _StatusBadge(cfg: cfg, small: true),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'GHS ${total.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: _C.green,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Icon(Icons.chevron_right_rounded, color: _C.textMuted, size: 18),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── STATUS BADGE ─────────────────────────
class _StatusBadge extends StatelessWidget {
  final _StatusConfig cfg;
  final bool small;
  const _StatusBadge({required this.cfg, this.small = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 8 : 12,
        vertical: small ? 3 : 6,
      ),
      decoration: BoxDecoration(
        color: cfg.bg,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: cfg.color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: small ? 5 : 6,
            height: small ? 5 : 6,
            decoration: BoxDecoration(
              color: cfg.color,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: small ? 4 : 6),
          Text(
            cfg.label,
            style: TextStyle(
              color: cfg.color,
              fontSize: small ? 10 : 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── SECTION LABEL ─────────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: const TextStyle(
        color: _C.textSecondary,
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
      ),
    );
  }
}

// ───────────────────────── INFO GRID ─────────────────────────
class _InfoItem {
  final IconData icon;
  final String label;
  final dynamic value;
  const _InfoItem({required this.icon, required this.label, required this.value});
}

class _InfoGrid extends StatelessWidget {
  final List<_InfoItem> items;
  const _InfoGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _C.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.border),
      ),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Icon(item.icon, color: _C.textSecondary, size: 16),
                    const SizedBox(width: 10),
                    Text(
                      item.label,
                      style: const TextStyle(
                        color: _C.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const Spacer(),
                    Flexible(
                      child: Text(
                        (item.value ?? '-').toString(),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          color: _C.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (i < items.length - 1)
                Divider(color: _C.border, height: 1, indent: 40),
            ],
          );
        }).toList(),
      ),
    );
  }
}

// ───────────────────────── ITEM ROW ─────────────────────────
class _ItemRow extends StatelessWidget {
  final String name;
  final dynamic qty, price;
  const _ItemRow({required this.name, required this.qty, required this.price});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _C.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _C.border),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: _C.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _C.border),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              color: _C.textMuted,
              size: 15,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(
                color: _C.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            'x$qty',
            style: TextStyle(
              color: _C.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'GHS $price',
            style: const TextStyle(
              color: _C.green,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── SUMMARY CARD ─────────────────────────
class _SummaryCard extends StatelessWidget {
  final dynamic subtotal, discount, delivery, total;
  const _SummaryCard({
    required this.subtotal,
    required this.discount,
    required this.delivery,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _C.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.border),
      ),
      child: Column(
        children: [
          _summaryRow('Subtotal', subtotal, icon: Icons.receipt_outlined),
          Divider(color: _C.border, height: 1, indent: 14),
          _summaryRow('Discount', discount, color: _C.green, icon: Icons.local_offer_outlined),
          Divider(color: _C.border, height: 1, indent: 14),
          _summaryRow('Delivery Fee', delivery, icon: Icons.delivery_dining_outlined),
          Divider(color: _C.border),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                const Text(
                  'Total',
                  style: TextStyle(
                    color: _C.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  'GHS $total',
                  style: const TextStyle(
                    color: _C.green,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, dynamic value, {Color? color, IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: _C.textMuted, size: 15),
            const SizedBox(width: 8),
          ],
          Text(
            label,
            style: const TextStyle(color: _C.textSecondary, fontSize: 13),
          ),
          const Spacer(),
          Text(
            value?.toString() ?? '-',
            style: TextStyle(
              color: color ?? _C.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── ACTION BUTTON ─────────────────────────
class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool outlined;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
        decoration: BoxDecoration(
          color: outlined ? Colors.transparent : color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: outlined ? color.withOpacity(0.5) : color.withOpacity(0.25),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.1,
              ),
            ),
            const Spacer(),
            Icon(Icons.arrow_forward_ios_rounded, color: color.withOpacity(0.5), size: 13),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── PAYMENT SCREENSHOT (NEW) ─────────────────────────
// Pulls the customer-uploaded payment/Mobile Money screenshot from
// Firebase Storage. Works whether the Firestore field holds:
//   • a storage path, e.g. "screenshots/orderId.jpg"  → resolved via getDownloadURL()
//   • a gs:// URI, e.g. "gs://my-bucket/screenshots/x.jpg" → resolved via refFromURL()
//   • an already-public https download URL → used as-is
// Handles: empty value, resolving, loading, and error fallback.
// Tap to open a full-screen pinch-to-zoom viewer.
class _PaymentScreenshot extends StatelessWidget {
  final String value;
  const _PaymentScreenshot({required this.value});

  // Resolves whatever is stored in Firestore into a usable download URL
  // by going through Firebase Storage when it isn't already a direct URL.
  Future<String> _resolveUrl() async {
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    if (value.startsWith('gs://')) {
      return FirebaseStorage.instance.refFromURL(value).getDownloadURL();
    }
    // Treat as a storage path relative to the default bucket.
    return FirebaseStorage.instance.ref(value).getDownloadURL();
  }

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) {
      return _placeholder(
        icon: Icons.image_not_supported_outlined,
        message: 'No screenshot uploaded',
      );
    }

    return FutureBuilder<String>(
      future: _resolveUrl(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return _placeholder(
            icon: null,
            message: 'Loading screenshot...',
            showSpinner: true,
          );
        }

        if (snap.hasError || !snap.hasData) {
          return _placeholder(
            icon: Icons.broken_image_outlined,
            message: 'Couldn\'t load screenshot',
          );
        }

        final resolvedUrl = snap.data!;

        return GestureDetector(
          onTap: () => _openFullScreen(context, resolvedUrl),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: _C.border),
                borderRadius: BorderRadius.circular(14),
              ),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      resolvedUrl,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return Container(
                          color: _C.card,
                          child: Center(
                            child: SizedBox(
                              width: 26,
                              height: 26,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: _C.accent,
                                value: progress.expectedTotalBytes != null
                                    ? progress.cumulativeBytesLoaded /
                                    (progress.expectedTotalBytes ?? 1)
                                    : null,
                              ),
                            ),
                          ),
                        );
                      },
                      errorBuilder: (context, error, stack) => Container(
                        color: _C.card,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.broken_image_outlined, color: _C.textMuted, size: 26),
                            const SizedBox(height: 6),
                            Text(
                              'Couldn\'t load image',
                              style: TextStyle(color: _C.textSecondary, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Zoom hint overlay
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.55),
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(color: Colors.white.withOpacity(0.12)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.zoom_in_rounded, color: Colors.white, size: 13),
                            const SizedBox(width: 4),
                            const Text(
                              'View',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _placeholder({
    required IconData? icon,
    required String message,
    bool showSpinner = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28),
      decoration: BoxDecoration(
        color: _C.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.border),
      ),
      child: Column(
        children: [
          if (showSpinner)
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.2, color: _C.accent),
            )
          else if (icon != null)
            Icon(icon, color: _C.textMuted, size: 26),
          const SizedBox(height: 8),
          Text(
            message,
            style: TextStyle(color: _C.textSecondary, fontSize: 12.5),
          ),
        ],
      ),
    );
  }

  void _openFullScreen(BuildContext context, String resolvedUrl) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black.withOpacity(0.95),
        pageBuilder: (_, __, ___) => _ScreenshotViewer(url: resolvedUrl),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }
}

// Full-screen pinch-to-zoom viewer for the payment screenshot.
class _ScreenshotViewer extends StatelessWidget {
  final String url;
  const _ScreenshotViewer({required this.url});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 5,
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stack) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.broken_image_outlined, color: _C.textMuted, size: 40),
                      const SizedBox(height: 10),
                      Text(
                        'Couldn\'t load image',
                        style: TextStyle(color: _C.textSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}