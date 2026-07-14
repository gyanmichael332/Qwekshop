import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../myaccount/myorders/homepage.dart';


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

// ── Merchant Mobile Money receiving details (new) ───────────────────────
class _MerchantMomo {
  static const String number = '0592916816';
  static const String name   = 'GYAN MICHAEL KWADWO';
}

// ═══════════════════════════════════════════════════════════════════════
//  CHECKOUT PAGE
// ═══════════════════════════════════════════════════════════════════════
class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  // ── Existing controllers & services (unchanged) ──────────────────────
  final TextEditingController addressController    = TextEditingController();
  final TextEditingController momoNumberController = TextEditingController();

  final FirebaseFirestore _db   = FirebaseFirestore.instance;
  final FirebaseAuth      _auth = FirebaseAuth.instance;

  String fullName      = '';
  bool   isLoadingUser = true;

  double subtotal    = 0.0;
  double deliveryFee = 0.0;
  double total       = 0.0;

  // ── New state ────────────────────────────────────────────────────────
  final TextEditingController _promoCtrl  = TextEditingController();
  final TextEditingController _noteCtrl   = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  String  _paymentMethod  = 'MoMo';   // 'MoMo' | 'Cash'
  double  _discount       = 0.0;
  String  _promoMessage   = '';
  bool    _promoValid     = false;
  bool    _isConfirming   = false;

  // Valid promo codes map  (code → discount %)
  static const Map<String, double> _promoCodes = {
    'SAVE10': 0.10,
    'FRESH20': 0.20,
    'WELCOME5': 0.05,
  };

  // ════════════════════════════════════════════════════════════════════
  //  Lifecycle (existing unchanged)
  // ════════════════════════════════════════════════════════════════════
  @override
  void initState() {
    super.initState();
    _loadUserDetails();
  }

  @override
  void dispose() {
    addressController.dispose();
    momoNumberController.dispose();
    _promoCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  // ── Existing method (unchanged) ──────────────────────────────────────
  Future<void> _loadUserDetails() async {
    final user = _auth.currentUser;
    if (user == null) return;
    final userDoc = await _db.collection('users').doc(user.uid).get();
    if (userDoc.exists) {
      final data = userDoc.data()!;
      setState(() {
        fullName = data['fullName'] ?? '';
        momoNumberController.text = data['phoneNumber'] ?? '';
        isLoadingUser = false;
      });
    }
  }

  // ── New: apply promo code ────────────────────────────────────────────
  void _applyPromo() {
    final code = _promoCtrl.text.trim().toUpperCase();
    if (_promoCodes.containsKey(code)) {
      final pct = _promoCodes[code]!;
      setState(() {
        _discount    = subtotal * pct;
        _promoValid  = true;
        _promoMessage =
        '🎉 "${_promoCtrl.text.trim()}" applied — ${(pct * 100).toStringAsFixed(0)}% off!';
      });
    } else {
      setState(() {
        _discount    = 0;
        _promoValid  = false;
        _promoMessage = 'Invalid promo code. Try SAVE10 or FRESH20.';
      });
    }
  }

  // ── New: copy merchant MoMo number to clipboard ──────────────────────
  Future<void> _copyMerchantNumber() async {
    await Clipboard.setData(const ClipboardData(text: _MerchantMomo.number));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: _K.white, size: 18),
            SizedBox(width: 8),
            Text("MoMo number copied to clipboard"),
          ],
        ),
        backgroundColor: _K.green,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ── Existing method (unchanged; note: quantity passed through) ───────
  Future<void> _confirmOrder(
      String userId,
      List<QueryDocumentSnapshot> cartItems,
      String momoNumber,
      ) async {
    final orderRef = _db.collection('orders').doc();
    await orderRef.set({
      'userId'        : userId,
      'fullName'      : fullName,
      'address'       : addressController.text.trim(),
      'paymentMethod' : _paymentMethod == 'MoMo'
          ? 'MTN Mobile Money'
          : 'Cash on Delivery',
      'momoNumber'    : momoNumber,
      'items'         : cartItems.map((e) => e.data()).toList(),
      'subtotal'      : subtotal,
      'discount'      : _discount,
      'deliveryFee'   : deliveryFee,
      'total'         : total,
      'promoCode'     : _promoValid ? _promoCtrl.text.trim() : null,
      'note'          : _noteCtrl.text.trim(),
      'status'        : 'pending',
      'createdAt'     : FieldValue.serverTimestamp(),
    });

    // Clear cart (existing logic)
    for (var doc in cartItems) {
      await doc.reference.delete();
    }
  }

  // ════════════════════════════════════════════════════════════════════
  //  BUILD
  // ════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("Please log in")),
      );
    }

    return Scaffold(
      backgroundColor: _K.bg,
      appBar: AppBar(
        backgroundColor: _K.green,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: _K.white),
        title: const Text(
          "Checkout",
          style: TextStyle(
              color: _K.white,
              fontWeight: FontWeight.bold,
              fontSize: 18),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        // ── Existing Firestore stream (unchanged) ────────────────────
        stream: _db
            .collection('users')
            .doc(user.uid)
            .collection('cart')
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: _K.green));
          }

          final cartItems = snapshot.data!.docs;

          if (cartItems.isEmpty) {
            return _buildEmptyCart();
          }

          // ── Existing price calculation (unchanged) ──────────────────
          subtotal = 0;
          for (var doc in cartItems) {
            final data = doc.data() as Map<String, dynamic>;
            subtotal += (data['price'] ?? 0) * (data['quantity'] ?? 1);
          }
          // New: apply discount
          final discounted = subtotal - _discount;
          total = discounted + deliveryFee;

          return Form(
            key: _formKey,
            child: Column(
              children: [
                // ── Step indicator (new) ──────────────────────────────
                _buildStepIndicator(),

                // ── Scrollable body ───────────────────────────────────
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                    children: [
                      // Cart items
                      _sectionLabel(
                          Icons.shopping_bag_outlined, "Order Items (${cartItems.length})"),
                      const SizedBox(height: 8),
                      _buildCartItems(cartItems),

                      const SizedBox(height: 20),

                      // Delivery info
                      _sectionLabel(
                          Icons.local_shipping_outlined, "Delivery Details"),
                      const SizedBox(height: 10),
                      _buildNameTile(),
                      const SizedBox(height: 10),
                      _buildAddressField(),

                      const SizedBox(height: 20),

                      // Payment method (new)
                      _sectionLabel(
                          Icons.payment_outlined, "Payment Method"),
                      const SizedBox(height: 10),
                      _buildPaymentSelector(),

                      if (_paymentMethod == 'MoMo') ...[
                        const SizedBox(height: 14),
                        _buildMerchantMomoCard(),
                        const SizedBox(height: 10),
                        _buildMoMoField(),
                      ],

                      const SizedBox(height: 20),

                      // Promo code (new)
                      _sectionLabel(
                          Icons.local_offer_outlined, "Promo Code"),
                      const SizedBox(height: 10),
                      _buildPromoField(),

                      const SizedBox(height: 20),

                      // Order note (new)
                      _sectionLabel(
                          Icons.edit_note_rounded, "Order Note (optional)"),
                      const SizedBox(height: 10),
                      _buildNoteField(),

                      const SizedBox(height: 20),

                      // Price summary card (new)
                      _sectionLabel(
                          Icons.receipt_long_outlined, "Price Summary"),
                      const SizedBox(height: 10),
                      _buildPriceSummary(),
                    ],
                  ),
                ),

                // ── Sticky confirm bar (new) ──────────────────────────
                _buildConfirmBar(user.uid, cartItems),
              ],
            ),
          );
        },
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════
  //  Widget builders
  // ════════════════════════════════════════════════════════════════════

  // ── Step indicator ───────────────────────────────────────────────────
  Widget _buildStepIndicator() {
    return Container(
      color: _K.green,
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _step('Cart', 1, done: true),
          _stepLine(),
          _step('Details', 2, active: true),
          _stepLine(),
          _step('Confirm', 3),
        ],
      ),
    );
  }

  Widget _step(String label, int n,
      {bool done = false, bool active = false}) {
    return Column(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done
                ? _K.white
                : active
                ? Colors.white
                : Colors.white30,
          ),
          child: done
              ? const Icon(Icons.check_rounded,
              size: 16, color: _K.green)
              : Center(
            child: Text(
              '$n',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: active ? _K.green : Colors.white54,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: (done || active) ? _K.white : Colors.white54,
            fontWeight:
            active ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _stepLine() {
    return Container(
      width: 48,
      height: 2,
      margin: const EdgeInsets.only(bottom: 18, left: 4, right: 4),
      color: Colors.white30,
    );
  }

  // ── Section label ────────────────────────────────────────────────────
  Widget _sectionLabel(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: _K.green),
        const SizedBox(width: 7),
        Text(
          text,
          style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: _K.textDark),
        ),
      ],
    );
  }

  // ── Cart items list ──────────────────────────────────────────────────
  Widget _buildCartItems(List<QueryDocumentSnapshot> cartItems) {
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
      child: Column(
        children: List.generate(cartItems.length, (index) {
          final item =
          cartItems[index].data() as Map<String, dynamic>;
          final qty   = item['quantity'] ?? 1;
          final price = (item['price'] ?? 0) as num;
          final line  = (price * qty).toStringAsFixed(2);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    // Product image
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        item['image'] ?? '',
                        width: 58,
                        height: 58,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 58,
                          height: 58,
                          color: _K.greenSurface,
                          child: const Icon(Icons.image_rounded,
                              color: _K.green),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Name + price
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item['productName'] ?? '',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: _K.textDark),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            "GHS ${price.toStringAsFixed(2)} each",
                            style: const TextStyle(
                                color: _K.textMid, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    // Qty + line total
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: _K.greenSurface,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'x$qty',
                            style: const TextStyle(
                                color: _K.green,
                                fontWeight: FontWeight.bold,
                                fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "GHS $line",
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: _K.textDark),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (index < cartItems.length - 1)
                Divider(
                    height: 1,
                    color: Colors.green.shade50,
                    indent: 14,
                    endIndent: 14),
            ],
          );
        }),
      ),
    );
  }

  // ── Name tile ────────────────────────────────────────────────────────
  Widget _buildNameTile() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
          const Icon(Icons.person_outline_rounded, color: _K.green),
          const SizedBox(width: 10),
          Text(
            isLoadingUser ? "Loading..." : fullName,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: _K.textDark),
          ),
          const Spacer(),
          Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: _K.greenSurface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Auto-filled',
              style: TextStyle(
                  fontSize: 10,
                  color: _K.green,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  // ── Address field (was declared but not shown — now added) ───────────
  Widget _buildAddressField() {
    return _styledField(
      controller: addressController,
      label: "Delivery Address",
      hint: "e.g. Kumasi, Adum, Near Kejetia",
      icon: Icons.location_on_outlined,
      maxLines: 2,
      validator: (v) =>
      (v == null || v.trim().isEmpty) ? 'Address is required' : null,
    );
  }

  // ── Payment method selector (new) ────────────────────────────────────
  Widget _buildPaymentSelector() {
    return Row(
      children: [
        _payOption('MoMo', Icons.phone_android_rounded,
            'MTN Mobile Money'),
        const SizedBox(width: 12),
        _payOption('Cash', Icons.payments_outlined, 'Cash on Delivery'),
      ],
    );
  }

  Widget _payOption(String value, IconData icon, String label) {
    final sel = _paymentMethod == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _paymentMethod = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          decoration: BoxDecoration(
            color: sel ? _K.greenSurface : _K.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: sel ? _K.green : Colors.grey.shade200,
                width: sel ? 2 : 1),
            boxShadow: sel
                ? [
              BoxShadow(
                  color: _K.green.withOpacity(0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 3))
            ]
                : [],
          ),
          child: Row(
            children: [
              Icon(icon, color: sel ? _K.green : Colors.grey, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: sel ? _K.green : _K.textMid),
                ),
              ),
              if (sel)
                const Icon(Icons.check_circle_rounded,
                    color: _K.green, size: 16),
            ],
          ),
        ),
      ),
    );
  }

  // ── Merchant MoMo payment details card (new) ─────────────────────────
  // Shown only when 'MoMo' is selected. Displays the receiving number and
  // registered name the customer must send payment to, with a one-tap
  // copy action for the number.
  Widget _buildMerchantMomoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_K.greenSurface, _K.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _K.green.withOpacity(0.25)),
        boxShadow: [
          BoxShadow(
              color: _K.green.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _K.green,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.account_balance_wallet_rounded,
                    color: _K.white, size: 18),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  "Send Mobile Money Payment To",
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: _K.textDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: _K.green.withOpacity(0.15), height: 1),
          const SizedBox(height: 14),

          // Number row with copy action
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      "MOMO NUMBER",
                      style: TextStyle(
                          fontSize: 10.5,
                          letterSpacing: 0.6,
                          color: _K.textMid,
                          fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: 4),
                    Text(
                      _MerchantMomo.number,
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.4,
                          color: _K.textDark),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: _copyMerchantNumber,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: _K.green,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.copy_rounded, color: _K.white, size: 14),
                      SizedBox(width: 6),
                      Text(
                        "Copy",
                        style: TextStyle(
                            color: _K.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Registered name row
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                "REGISTERED NAME",
                style: TextStyle(
                    fontSize: 10.5,
                    letterSpacing: 0.6,
                    color: _K.textMid,
                    fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 4),
              Text(
                _MerchantMomo.name,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _K.textDark),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Helper note
          Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.orange.shade100),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded,
                    color: Colors.orange.shade700, size: 15),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Send the exact total below, then enter the phone "
                        "number you paid from in the field beneath this card.",
                    style: TextStyle(
                        fontSize: 11,
                        height: 1.3,
                        color: Colors.orange.shade800),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── MoMo number field (existing logic, new style) ────────────────────
  Widget _buildMoMoField() {
    return _styledField(
      controller: momoNumberController,
      label: "MoMo / Phone Number",
      hint: "0592916816",
      icon: Icons.payment_outlined,
      keyboardType: TextInputType.phone,
      validator: (v) =>
      (v == null || v.trim().isEmpty) ? 'Phone number is required' : null,
    );
  }

  // ── Promo code (new) ─────────────────────────────────────────────────
  Widget _buildPromoField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                height: 52,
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
                child: TextField(
                  controller: _promoCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    hintText: 'Enter promo code',
                    hintStyle: TextStyle(
                        color: Colors.grey.shade400, fontSize: 13),
                    prefixIcon: const Icon(Icons.local_offer_outlined,
                        color: _K.green, size: 20),
                    border: InputBorder.none,
                    contentPadding:
                    const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton(
              onPressed: _applyPromo,
              style: ElevatedButton.styleFrom(
                backgroundColor: _K.green,
                foregroundColor: _K.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                    horizontal: 18, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text("Apply",
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        if (_promoMessage.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                _promoValid
                    ? Icons.check_circle_outline_rounded
                    : Icons.error_outline_rounded,
                size: 15,
                color: _promoValid ? _K.green : Colors.redAccent,
              ),
              const SizedBox(width: 6),
              Text(
                _promoMessage,
                style: TextStyle(
                    fontSize: 12,
                    color: _promoValid ? _K.green : Colors.redAccent,
                    fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ],
      ],
    );
  }

  // ── Order note (new) ─────────────────────────────────────────────────
  Widget _buildNoteField() {
    return _styledField(
      controller: _noteCtrl,
      label: "Note for seller",
      hint: "e.g. Please call before delivery",
      icon: Icons.edit_note_rounded,
      maxLines: 2,
      validator: null,
    );
  }

  // ── Price summary (enhanced) ─────────────────────────────────────────
  Widget _buildPriceSummary() {
    final discounted = subtotal - _discount;
    final finalTotal = discounted + deliveryFee;

    return Container(
      padding: const EdgeInsets.all(16),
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
      child: Column(
        children: [
          _summaryRow("Subtotal", subtotal),
          if (_discount > 0)
            _summaryRow("Promo Discount", _discount,
                isDiscount: true),
          _summaryRow("Delivery Fee", deliveryFee, isFree: true),
          const SizedBox(height: 8),
          Divider(color: Colors.green.shade100),
          const SizedBox(height: 4),
          _summaryRow("Total", finalTotal, isBold: true),
        ],
      ),
    );
  }

  // ── Sticky confirm bar ───────────────────────────────────────────────
  Widget _buildConfirmBar(
      String uid, List<QueryDocumentSnapshot> cartItems) {
    final discounted = subtotal - _discount;
    final finalTotal = discounted + deliveryFee;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      decoration: BoxDecoration(
        color: _K.white,
        borderRadius:
        const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, -4))
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton(
          // ── Existing confirm logic (preserved) ──────────────────────
          onPressed: _isConfirming
              ? null
              : () async {
            if (!(_formKey.currentState?.validate() ?? false)) {
              return;
            }
            if (_paymentMethod == 'MoMo' &&
                momoNumberController.text.trim().isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text("Please enter your MoMo number")),
              );
              return;
            }

            setState(() => _isConfirming = true);

            await _confirmOrder(
              uid,
              cartItems,
              momoNumberController.text.trim(),
            );

            if (mounted) {
              Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OrdersPage(),
                  ));
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: _K.green,
            foregroundColor: _K.white,
            elevation: 2,
            shadowColor: _K.green.withOpacity(0.35),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30)),
          ),
          child: _isConfirming
              ? const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
                color: _K.white, strokeWidth: 2.5),
          )
              : Text(
            "Confirm Order  •  GHS ${finalTotal.toStringAsFixed(2)}",
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ),
      ),
    );
  }

  // ── Empty cart ────────────────────────────────────────────────────────
  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.shopping_bag_outlined,
              size: 72, color: Colors.green.shade200),
          const SizedBox(height: 14),
          const Text(
            "Your cart is empty",
            style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
                fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: _K.green),
            child: const Text("Go back and add items"),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════
  //  Shared helpers (existing _summaryRow — extended)
  // ════════════════════════════════════════════════════════════════════
  Widget _summaryRow(
      String label,
      double value, {
        bool isBold     = false,
        bool isFree     = false,
        bool isDiscount = false,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isBold ? 15 : 13,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: isBold ? _K.textDark : _K.textMid,
            ),
          ),
          Text(
            isFree
                ? "FREE"
                : isDiscount
                ? "− GHS ${value.toStringAsFixed(2)}"
                : "GHS ${value.toStringAsFixed(2)}",
            style: TextStyle(
              fontSize: isBold ? 16 : 13,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              color: isFree
                  ? _K.green
                  : isDiscount
                  ? Colors.redAccent
                  : isBold
                  ? _K.green
                  : _K.textDark,
            ),
          ),
        ],
      ),
    );
  }

  // ── Reusable styled text field ─────────────────────────────────────
  Widget _styledField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines             = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Container(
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
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: _K.textMid, fontSize: 13),
          hintText: hint,
          hintStyle:
          TextStyle(color: Colors.grey.shade400, fontSize: 13),
          prefixIcon: Icon(icon, color: _K.green, size: 20),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _K.green, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
            const BorderSide(color: Colors.redAccent, width: 1.2),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
            const BorderSide(color: Colors.redAccent, width: 1.5),
          ),
          filled: true,
          fillColor: _K.white,
          contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
      ),
    );
  }
}