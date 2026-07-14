import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'checkout/checkout.dart';
import 'carts.dart'; // CartService file

class Carts extends StatelessWidget {
  const Carts({super.key});

  // ─── Theme constants ────────────────────────────────────────────────────────
  static const _bg = Color(0xFFF7F5F2);
  static const _surface = Color(0xFFFFFFFF);
  static const _accent = Color(0xFF1A1A2E);
  static const _accentLight = Color(0xFF16213E);
  static const _gold = Color(0xFFC9A84C);
  static const _success = Color(0xFF2D6A4F);
  static const _danger = Color(0xFFB5292A);
  static const _textPrimary = Color(0xFF1A1A2E);
  static const _textSecondary = Color(0xFF6B6B7B);
  static const _divider = Color(0xFFEAE8E4);

  static const double _freeShippingThreshold = 100.0;
  static const double _shippingFee = 10.0;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final cartService = CartService();

    if (user == null) {
      return _buildUnauthenticatedView(context);
    }

    return Scaffold(
      backgroundColor: _bg,
      appBar: _buildAppBar(context, cartService, user.uid),
      body: StreamBuilder<QuerySnapshot>(
        stream: cartService.getCartStream(user.uid),
        builder: (context, snapshot) {
          // ── Loading state ──
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildSkeletonLoader();
          }

          // ── Error state ──
          if (snapshot.hasError) {
            return _buildErrorView(context);
          }

          // ── Empty state ──
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _buildEmptyCartView(context);
          }

          final docs = snapshot.data!.docs;

          // ── Compute totals ──
          double subtotal = 0.0;
          for (var doc in docs) {
            final data = doc.data() as Map<String, dynamic>;
            subtotal += (data['price'] ?? 0) * (data['quantity'] ?? 1);
          }

          final bool freeShipping = subtotal >= _freeShippingThreshold;
          final double deliveryFee = freeShipping ? 0.0 : _shippingFee;
          final double total = subtotal + deliveryFee;
          final double progressToFreeShipping =
          (subtotal / _freeShippingThreshold).clamp(0.0, 1.0);

          return Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),

                    // ── Free Shipping Progress Banner ──
                    _buildShippingBanner(
                        subtotal, freeShipping, progressToFreeShipping),

                    const SizedBox(height: 8),

                    // ── Items Section ──
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      child: Row(
                        children: [
                          Text(
                            "${docs.length} ITEM${docs.length > 1 ? 'S' : ''} IN YOUR BAG",
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _textSecondary,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ── Cart Items ──
                    ...docs.asMap().entries.map((entry) {
                      final doc = entry.value;
                      final data = doc.data() as Map<String, dynamic>;
                      return _buildCartItem(
                          context, doc, data, cartService, user.uid);
                    }),

                    const SizedBox(height: 12),

                    // ── Order Summary ──
                    _buildOrderSummary(
                        docs.length, subtotal, deliveryFee, total, freeShipping),

                    const SizedBox(height: 12),

                    // ── Promo Code ──
                    _buildPromoCodeSection(context),

                    const SizedBox(height: 8),
                  ],
                ),
              ),

              // ── Sticky Checkout Bar ──
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: _buildCheckoutBar(context, docs.length, total),
              ),
            ],
          );
        },
      ),
    );
  }

  // ─── App Bar ────────────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(
      BuildContext context, CartService cartService, String uid) {
    return AppBar(
      backgroundColor: _bg,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded,
            size: 18, color: _textPrimary),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text(
        "My Bag",
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: _textPrimary,
          letterSpacing: -0.5,
        ),
      ),
      centerTitle: true,
      actions: [
        // Clear cart button
        StreamBuilder<QuerySnapshot>(
          stream: cartService.getCartStream(uid),
          builder: (context, snapshot) {
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const SizedBox.shrink();
            }
            return TextButton(
              onPressed: () =>
                  _showClearCartDialog(context, cartService, uid),
              child: const Text(
                "Clear",
                style: TextStyle(
                  color: _danger,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  // ─── Shipping Progress Banner ────────────────────────────────────────────────
  Widget _buildShippingBanner(
      double subtotal, bool freeShipping, double progress) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: freeShipping
            ? _success.withOpacity(0.08)
            : _accent.withOpacity(0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: freeShipping
              ? _success.withOpacity(0.2)
              : _divider,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                freeShipping
                    ? Icons.local_shipping_rounded
                    : Icons.local_shipping_outlined,
                size: 16,
                color: freeShipping ? _success : _textSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: freeShipping
                    ? const Text(
                  "🎉 You've unlocked FREE shipping!",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _success,
                  ),
                )
                    : RichText(
                  text: TextSpan(
                    style: const TextStyle(
                        fontSize: 13, color: _textPrimary),
                    children: [
                      const TextSpan(text: "Add "),
                      TextSpan(
                        text:
                        "\GHS${(_freeShippingThreshold - subtotal).toStringAsFixed(2)}",
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _textPrimary),
                      ),
                      const TextSpan(
                          text: " more for FREE shipping"),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: _divider,
              valueColor: AlwaysStoppedAnimation<Color>(
                freeShipping ? _success : _gold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Cart Item Card ──────────────────────────────────────────────────────────
  Widget _buildCartItem(
      BuildContext context,
      QueryDocumentSnapshot doc,
      Map<String, dynamic> data,
      CartService cartService,
      String uid,
      ) {
    final int quantity = (data['quantity'] ?? 1) as int;
    final double price = (data['price'] ?? 0).toDouble();
    final double itemTotal = price * quantity;

    return Dismissible(
      key: Key(doc.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        decoration: BoxDecoration(
          color: _danger.withOpacity(0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.delete_outline_rounded, color: _danger, size: 22),
            SizedBox(height: 4),
            Text(
              "Remove",
              style: TextStyle(
                  fontSize: 11, color: _danger, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
      confirmDismiss: (_) async {
        return await _showRemoveItemDialog(context);
      },
      onDismissed: (_) {
        cartService.removeFromCart(uid, doc.id);
        HapticFeedback.mediumImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "${data['productName'] ?? 'Item'} removed",
              style: const TextStyle(fontSize: 13),
            ),
            backgroundColor: _accent,
            behavior: SnackBarBehavior.floating,
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 2),
            action: SnackBarAction(
              label: "Undo",
              textColor: _gold,
              onPressed: () {
                // Re-add item logic (optional — requires CartService support)
              },
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Product Image ──
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: (data['image'] != null &&
                  data['image'].toString().isNotEmpty)
                  ? Image.network(
                data['image'],
                width: 80,
                height: 90,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _imagePlaceholder(),
              )
                  : _imagePlaceholder(),
            ),

            const SizedBox(width: 12),

            // ── Product Details ──
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data['productName'] ?? 'Unknown Product',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _textPrimary,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  if (data['variant'] != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      data['variant'],
                      style: const TextStyle(
                          fontSize: 12, color: _textSecondary),
                    ),
                  ],

                  const SizedBox(height: 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // ── Price ──
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "GHS${itemTotal.toStringAsFixed(2)}",
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _textPrimary,
                            ),
                          ),
                          if (quantity > 1)
                            Text(
                              "GHS${price.toStringAsFixed(2)} each",
                              style: const TextStyle(
                                  fontSize: 11, color: _textSecondary),
                            ),
                        ],
                      ),

                      // ── Quantity Controls ──
                      _buildQuantityControl(
                          context, doc.id, quantity, cartService, uid),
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

  // ─── Quantity Control ────────────────────────────────────────────────────────
  Widget _buildQuantityControl(
      BuildContext context,
      String docId,
      int quantity,
      CartService cartService,
      String uid,
      ) {
    return Container(
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Decrease / Remove ──
          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              if (quantity <= 1) {
                _showRemoveItemDialog(context).then((confirmed) {
                  if (confirmed == true) {
                    cartService.removeFromCart(uid, docId);
                  }
                });
              } else {
                cartService.updateQuantity(uid, docId, quantity - 1);
              }
            },
            child: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              child: Icon(
                quantity <= 1
                    ? Icons.delete_outline_rounded
                    : Icons.remove_rounded,
                size: 15,
                color: quantity <= 1 ? _danger : _textPrimary,
              ),
            ),
          ),

          // ── Count ──
          Container(
            width: 28,
            alignment: Alignment.center,
            child: Text(
              "$quantity",
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _textPrimary,
              ),
            ),
          ),

          // ── Increase ──
          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              cartService.updateQuantity(uid, docId, quantity + 1);
            },
            child: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _accent,
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(9),
                  bottomRight: Radius.circular(9),
                ),
              ),
              child: const Icon(Icons.add_rounded,
                  size: 15, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Order Summary ───────────────────────────────────────────────────────────
  Widget _buildOrderSummary(int itemCount, double subtotal, double deliveryFee,
      double total, bool freeShipping) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "ORDER SUMMARY",
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _textSecondary,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 16),

          _summaryLine("Subtotal ($itemCount item${itemCount > 1 ? 's' : ''})",
              "GHS${subtotal.toStringAsFixed(2)}"),
          const SizedBox(height: 10),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Shipping",
                  style: TextStyle(
                      fontSize: 14,
                      color: _textSecondary,
                      fontWeight: FontWeight.w500)),
              freeShipping
                  ? Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _success,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  "FREE",
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5),
                ),
              )
                  : Text(
                "GHS${deliveryFee.toStringAsFixed(2)}",
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _textPrimary),
              ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(color: _divider, height: 1),
          const SizedBox(height: 14),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Total",
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _textPrimary),
              ),
              Text(
                "\GHS${total.toStringAsFixed(2)}",
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _textPrimary),
              ),
            ],
          ),

          if (freeShipping) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.savings_outlined,
                    size: 14, color: _success),
                const SizedBox(width: 5),
                Text(
                  "You saved \GHS${_shippingFee.toStringAsFixed(2)} on shipping!",
                  style: const TextStyle(
                      fontSize: 12,
                      color: _success,
                      fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ─── Promo Code Section ──────────────────────────────────────────────────────
  Widget _buildPromoCodeSection(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _divider),
      ),
      child: Row(
        children: [
          const Icon(Icons.local_offer_outlined,
              size: 18, color: _textSecondary),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              "",
              style: TextStyle(
                  fontSize: 14,
                  color: _textSecondary,
                  fontWeight: FontWeight.w500),
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              color: _textSecondary, size: 20),
        ],
      ),
    );
  }

  // ─── Checkout Bar ────────────────────────────────────────────────────────────
  Widget _buildCheckoutBar(
      BuildContext context, int itemCount, double total) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      decoration: BoxDecoration(
        color: _surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _accent,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () {
              HapticFeedback.lightImpact();
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => CheckoutPage()),
              );
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    "$itemCount",
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
                const Text(
                  "Proceed to Checkout",
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2),
                ),
                Text(
                  "\GHS${total.toStringAsFixed(2)}",
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Empty Cart View ─────────────────────────────────────────────────────────
  Widget _buildEmptyCartView(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: _accent.withOpacity(0.06),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.shopping_bag_outlined,
                  size: 44, color: _accent),
            ),
            const SizedBox(height: 24),
            const Text(
              "Your bag is empty",
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: _textPrimary),
            ),
            const SizedBox(height: 10),
            const Text(
              "Looks like you haven't added anything yet.\nLet's change that!",
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 14,
                  color: _textSecondary,
                  height: 1.5),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: 180,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accent,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  "Start Shopping",
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Error View ──────────────────────────────────────────────────────────────
  Widget _buildErrorView(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.cloud_off_rounded, size: 48, color: _textSecondary),
          const SizedBox(height: 16),
          const Text(
            "Couldn't load your cart",
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _textPrimary),
          ),
          const SizedBox(height: 8),
          const Text(
            "Check your connection and try again.",
            style: TextStyle(fontSize: 13, color: _textSecondary),
          ),
          const SizedBox(height: 20),
          TextButton(
            onPressed: () {},
            child: const Text("Retry",
                style: TextStyle(color: _accent, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  // ─── Unauthenticated View ─────────────────────────────────────────────────────
  Widget _buildUnauthenticatedView(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: _accent.withOpacity(0.06),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.lock_outline_rounded,
                    size: 40, color: _accent),
              ),
              const SizedBox(height: 24),
              const Text(
                "Sign in to view your bag",
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _textPrimary),
              ),
              const SizedBox(height: 10),
              const Text(
                "Your cart items will be saved\nonce you sign in.",
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 14, color: _textSecondary, height: 1.5),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: 160,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    "Sign In",
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Skeleton Loader ─────────────────────────────────────────────────────────
  Widget _buildSkeletonLoader() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: List.generate(
          3,
              (_) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            height: 110,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  margin: const EdgeInsets.all(12),
                  width: 80,
                  decoration: BoxDecoration(
                    color: _bg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                            height: 14,
                            width: 140,
                            decoration: BoxDecoration(
                                color: _bg,
                                borderRadius:
                                BorderRadius.circular(4))),
                        const SizedBox(height: 8),
                        Container(
                            height: 12,
                            width: 80,
                            decoration: BoxDecoration(
                                color: _bg,
                                borderRadius:
                                BorderRadius.circular(4))),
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
  }

  // ─── Dialogs ─────────────────────────────────────────────────────────────────
  Future<bool?> _showRemoveItemDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          "Remove item?",
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        content: const Text(
          "This item will be removed from your bag.",
          style: TextStyle(fontSize: 14, color: _textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel",
                style: TextStyle(color: _textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Remove",
                style:
                TextStyle(color: _danger, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _showClearCartDialog(
      BuildContext context, CartService cartService, String uid) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          "Clear your bag?",
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        content: const Text(
          "All items will be removed from your bag. This cannot be undone.",
          style: TextStyle(fontSize: 14, color: _textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel",
                style: TextStyle(color: _textSecondary)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              cartService.clearCart(uid);
            },
            child: const Text("Clear All",
                style:
                TextStyle(color: _danger, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────────
  Widget _summaryLine(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 14,
                color: _textSecondary,
                fontWeight: FontWeight.w500)),
        Text(value,
            style: const TextStyle(
                fontSize: 14,
                color: _textPrimary,
                fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      width: 80,
      height: 90,
      color: _bg,
      child: const Icon(Icons.image_not_supported_outlined,
          color: _textSecondary, size: 28),
    );
  }
}