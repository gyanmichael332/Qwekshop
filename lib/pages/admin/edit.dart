import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

// ───────────────────────── THEME ─────────────────────────
class _C {
  static const Color bg = Color(0xFF080C12);
  static const Color surface = Color(0xFF0F1420);
  static const Color surfaceElevated = Color(0xFF161D2E);
  static const Color border = Color(0xFF1E2A3A);
  static const Color borderBright = Color(0xFF2A3A50);

  static const Color green = Color(0xFF00D68F);
  static const Color greenDim = Color(0xFF0D3D2B);
  static const Color blue = Color(0xFF4D9EFF);
  static const Color blueDim = Color(0xFF0A1E3D);
  static const Color red = Color(0xFFFF5470);
  static const Color redDim = Color(0xFF3D0A14);
  static const Color yellow = Color(0xFFFFCC00);
  static const Color yellowDim = Color(0xFF3A2E00);

  static const Color textPrimary = Color(0xFFEAF0FB);
  static const Color textSecondary = Color(0xFF6B7FA3);
  static const Color textMuted = Color(0xFF3A4A65);

  static const String mono = 'monospace';
}

// ───────────────────────── PAGE ─────────────────────────
class EditProductPage extends StatefulWidget {
  const EditProductPage({super.key});

  @override
  State<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends State<EditProductPage> {
  String? productId;
  String? subcategory;

  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _stockCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  final _whatsappCtrl = TextEditingController();
  final _callCtrl = TextEditingController();

  bool isPopular = false;
  bool isSaving = false;

  List<String> images = [];

  final Map<String, TextEditingController> specs = {
    'weight': TextEditingController(),
    'quantity': TextEditingController(),
    'flavor': TextEditingController(),
    'ingredients': TextEditingController(),
    'expiryDate': TextEditingController(),
    'usage': TextEditingController(),
    'gender': TextEditingController(),
    'ageRange': TextEditingController(),
    'volume': TextEditingController(),
    'size': TextEditingController(),
  };

  // ── Spec metadata (icon + display label) ──
  static const Map<String, (IconData, String)> _specMeta = {
    'weight': (Icons.monitor_weight_outlined, 'Weight'),
    'quantity': (Icons.numbers_rounded, 'Quantity'),
    'flavor': (Icons.local_cafe_outlined, 'Flavor'),
    'ingredients': (Icons.science_outlined, 'Ingredients'),
    'expiryDate': (Icons.event_outlined, 'Expiry Date'),
    'usage': (Icons.info_outline_rounded, 'Usage'),
    'gender': (Icons.people_outline_rounded, 'Gender'),
    'ageRange': (Icons.child_care_outlined, 'Age Range'),
    'volume': (Icons.water_drop_outlined, 'Volume'),
    'size': (Icons.straighten_rounded, 'Size'),
  };

  // ───── LOAD ─────
  void _loadProduct(String id, Map<String, dynamic> data) {
    productId = id;
    subcategory = data['subcategory'];

    _nameCtrl.text = data['productName'] ?? '';
    _brandCtrl.text = data['brand'] ?? '';
    _priceCtrl.text = data['price'].toString();
    _stockCtrl.text = data['stock'].toString();
    _descriptionCtrl.text = data['description'] ?? '';
    _whatsappCtrl.text = data['whatsapp'].toString();
    _callCtrl.text = data['callNumber'].toString();
    isPopular = data['popular'] ?? false;
    images = List<String>.from(data['images'] ?? []);

    final specData = Map<String, dynamic>.from(data['specifications'] ?? {});
    for (final e in specs.entries) {
      e.value.text = specData[e.key]?.toString() ?? '';
    }

    setState(() {});
  }

  // ───── DELETE ─────
  Future<void> _deleteProduct(String id) async {
    await FirebaseFirestore.instance
        .collection('All Products')
        .doc(id)
        .delete();
  }

  // ───── UPDATE ─────
  Future<void> _updateProduct() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => isSaving = true);
    try {
      await FirebaseFirestore.instance
          .collection('All Products')
          .doc(productId)
          .update({
        'productName': _nameCtrl.text.trim(),
        'brand': _brandCtrl.text.trim(),
        'price': double.parse(_priceCtrl.text),
        'stock': int.parse(_stockCtrl.text),
        'description': _descriptionCtrl.text.trim(),
        'popular': isPopular,
        'whatsapp': int.parse(_whatsappCtrl.text),
        'callNumber': int.parse(_callCtrl.text),
        'specifications': _buildSpecifications(),
        'updatedAt': Timestamp.now(),
      });

      _showToast('Product updated successfully', isError: false);
      setState(() => productId = null);
    } catch (e) {
      _showToast('Error: $e', isError: true);
    } finally {
      setState(() => isSaving = false);
    }
  }

  Map<String, dynamic> _buildSpecifications() {
    final Map<String, dynamic> data = {};
    for (final e in specs.entries) {
      if (e.value.text.trim().isNotEmpty) {
        data[e.key] = e.value.text.trim();
      }
    }
    return data;
  }

  void _showToast(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        backgroundColor: isError ? _C.redDim : _C.greenDim,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
              color: isError
                  ? _C.red.withOpacity(0.4)
                  : _C.green.withOpacity(0.4)),
        ),
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
              color: isError ? _C.red : _C.green,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                msg,
                style: TextStyle(
                  color: isError ? _C.red : _C.green,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── BUILD ─────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: productId == null ? _productList() : _editForm(),
          ),
        ],
      ),
    );
  }

  // ── Header ──
  Widget _buildHeader() {
    final isEditing = productId != null;
    return Container(
      decoration: const BoxDecoration(
        color: _C.surface,
        border: Border(bottom: BorderSide(color: _C.border)),
      ),
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 16,
        left: 20,
        right: 20,
        bottom: 16,
      ),
      child: Row(
        children: [
          if (isEditing)
            GestureDetector(
              onTap: () => setState(() => productId = null),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _C.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _C.border),
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: _C.textSecondary, size: 16),
              ),
            )
          else
            GestureDetector(
              onTap: () => Navigator.of(context).maybePop(),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _C.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _C.border),
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: _C.textSecondary, size: 16),
              ),
            ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEditing ? 'EDITING PRODUCT' : 'PRODUCT MANAGEMENT',
                style: const TextStyle(
                  color: _C.textMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                isEditing ? 'Edit Product' : 'All Products',
                style: const TextStyle(
                  color: _C.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          const Spacer(),
          if (!isEditing)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _C.blueDim,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _C.blue.withOpacity(0.3)),
              ),
              child: Row(
                children: const [
                  Icon(Icons.inventory_2_outlined, color: _C.blue, size: 12),
                  SizedBox(width: 6),
                  Text(
                    'LIVE',
                    style: TextStyle(
                      color: _C.blue,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ─────────────────────── PRODUCT LIST ───────────────────────
  Widget _productList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('All Products')
          .orderBy('productName')
          .snapshots(),
      builder: (_, snap) {
        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation(_C.blue),
              strokeWidth: 2,
            ),
          );
        }

        if (snap.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: _C.surfaceElevated,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _C.border),
                  ),
                  child: const Icon(Icons.inventory_2_outlined,
                      color: _C.textMuted, size: 32),
                ),
                const SizedBox(height: 16),
                const Text(
                  'No products yet',
                  style: TextStyle(
                      color: _C.textSecondary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          itemCount: snap.data!.docs.length,
          itemBuilder: (_, i) {
            final doc = snap.data!.docs[i];
            final data = doc.data() as Map<String, dynamic>;
            final imgs = List<String>.from(data['images'] ?? []);
            final price = (data['price'] ?? 0).toDouble();
            final stock = data['stock'] ?? 0;
            final isPopularProduct = data['popular'] ?? false;

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Dismissible(
                key: ValueKey(doc.id),
                direction: DismissDirection.endToStart,
                confirmDismiss: (_) async {
                  return await showDialog<bool>(
                    context: context,
                    builder: (_) => _DeleteDialog(),
                  );
                },
                onDismissed: (_) async {
                  await _deleteProduct(doc.id);
                  _showToast('Product deleted', isError: false);
                },
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(
                    color: _C.redDim,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _C.red.withOpacity(0.4)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.delete_outline_rounded,
                          color: _C.red, size: 22),
                      SizedBox(height: 4),
                      Text(
                        'DELETE',
                        style: TextStyle(
                          color: _C.red,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                child: GestureDetector(
                  onTap: () => _loadProduct(doc.id, data),
                  child: Container(
                    decoration: BoxDecoration(
                      color: _C.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _C.border),
                    ),
                    child: Row(
                      children: [
                        // Product image
                        ClipRRect(
                          borderRadius: const BorderRadius.horizontal(
                              left: Radius.circular(14)),
                          child: imgs.isNotEmpty
                              ? Image.network(
                            imgs.first,
                            width: 72,
                            height: 72,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _imagePlaceholder(),
                          )
                              : _imagePlaceholder(),
                        ),
                        const SizedBox(width: 14),
                        // Info
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        data['productName'] ?? 'Unnamed',
                                        style: const TextStyle(
                                          color: _C.textPrimary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (isPopularProduct)
                                      Container(
                                        margin: const EdgeInsets.only(
                                            left: 6, right: 12),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 7, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: _C.yellowDim,
                                          borderRadius:
                                          BorderRadius.circular(20),
                                          border: Border.all(
                                              color: _C.yellow.withOpacity(
                                                  0.3)),
                                        ),
                                        child: const Row(
                                          children: [
                                            Icon(Icons.star_rounded,
                                                color: _C.yellow, size: 10),
                                            SizedBox(width: 3),
                                            Text(
                                              'POPULAR',
                                              style: TextStyle(
                                                color: _C.yellow,
                                                fontSize: 8,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 0.8,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Text(
                                      'GHS ${price.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        color: _C.green,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                        fontFamily: _C.mono,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      width: 3,
                                      height: 3,
                                      decoration: const BoxDecoration(
                                        color: _C.textMuted,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      'Stock: $stock',
                                      style: TextStyle(
                                        color: stock == 0
                                            ? _C.red
                                            : _C.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Edit icon
                        Padding(
                          padding: const EdgeInsets.only(right: 14),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: _C.surfaceElevated,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(color: _C.border),
                            ),
                            child: const Icon(
                              Icons.edit_outlined,
                              color: _C.textSecondary,
                              size: 15,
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
      },
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      width: 72,
      height: 72,
      color: _C.surfaceElevated,
      child: const Icon(Icons.image_not_supported_outlined,
          color: _C.textMuted, size: 24),
    );
  }

  // ─────────────────────── EDIT FORM ───────────────────────
  Widget _editForm() {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          // ── Product image strip ──
          if (images.isNotEmpty) ...[
            SizedBox(
              height: 90,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: images.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    images[i],
                    width: 90,
                    height: 90,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: _C.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _C.border),
                      ),
                      child: const Icon(Icons.broken_image_outlined,
                          color: _C.textMuted),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],

          // ── Basic Info ──
          _sectionCard(
            icon: Icons.inventory_2_outlined,
            label: 'PRODUCT INFO',
            title: 'Basic Information',
            children: [
              _field('Product Name', _nameCtrl,
                  icon: Icons.label_outline_rounded),
              _field('Brand', _brandCtrl,
                  icon: Icons.business_outlined),
              Row(
                children: [
                  Expanded(
                    child: _field('Price (GHS)', _priceCtrl,
                        icon: Icons.sell_outlined,
                        type: TextInputType.number),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _field('Stock', _stockCtrl,
                        icon: Icons.warehouse_outlined,
                        type: TextInputType.number),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ── Contact ──
          _sectionCard(
            icon: Icons.contact_phone_outlined,
            label: 'CONTACT',
            title: 'Contact Details',
            children: [
              _field('WhatsApp Number', _whatsappCtrl,
                  icon: Icons.chat_outlined,
                  type: TextInputType.number),
              _field('Call Number', _callCtrl,
                  icon: Icons.phone_outlined,
                  type: TextInputType.number),
            ],
          ),

          const SizedBox(height: 16),

          // ── Popular toggle ──
          Container(
            decoration: BoxDecoration(
              color: _C.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isPopular
                    ? _C.yellow.withOpacity(0.4)
                    : _C.border,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isPopular ? _C.yellowDim : _C.surfaceElevated,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isPopular
                            ? _C.yellow.withOpacity(0.3)
                            : _C.border,
                      ),
                    ),
                    child: Icon(
                      Icons.star_rounded,
                      color: isPopular ? _C.yellow : _C.textMuted,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Popular Product',
                          style: TextStyle(
                            color: _C.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isPopular
                              ? 'Featured in popular section'
                              : 'Tap to mark as popular',
                          style: const TextStyle(
                              color: _C.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: isPopular,
                    onChanged: (v) => setState(() => isPopular = v),
                    activeColor: _C.yellow,
                    activeTrackColor: _C.yellowDim,
                    inactiveThumbColor: _C.textMuted,
                    inactiveTrackColor: _C.surfaceElevated,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // ── Description ──
          _sectionCard(
            icon: Icons.description_outlined,
            label: 'DETAILS',
            title: 'Description',
            children: [
              _field('Product Description', _descriptionCtrl,
                  icon: Icons.notes_rounded, maxLines: 4),
            ],
          ),

          const SizedBox(height: 16),

          // ── Specifications ──
          _sectionCard(
            icon: Icons.tune_rounded,
            label: 'SPECIFICATIONS',
            title: 'Product Specs',
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 0,
                children: specs.entries.map((e) {
                  final meta = _specMeta[e.key];
                  return SizedBox(
                    width: (MediaQuery.of(context).size.width - 80) / 2,
                    child: _field(
                      meta?.$2 ?? e.key,
                      e.value,
                      icon: meta?.$1 ?? Icons.circle_outlined,
                    ),
                  );
                }).toList(),
              ),
            ],
          ),

          const SizedBox(height: 28),

          // ── Save button ──
          GestureDetector(
            onTap: isSaving ? null : _updateProduct,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 54,
              decoration: BoxDecoration(
                color: isSaving ? _C.blueDim : _C.blue,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSaving
                      ? _C.blue.withOpacity(0.3)
                      : Colors.transparent,
                ),
                boxShadow: isSaving
                    ? []
                    : [
                  BoxShadow(
                    color: _C.blue.withOpacity(0.3),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isSaving)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor:
                        AlwaysStoppedAnimation(_C.blue),
                      ),
                    )
                  else
                    const Icon(Icons.save_outlined,
                        color: Colors.white, size: 18),
                  const SizedBox(width: 10),
                  Text(
                    isSaving ? 'Updating...' : 'Update Product',
                    style: TextStyle(
                      color: isSaving ? _C.blue : Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      letterSpacing: 0.3,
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

  // ── Section card container ──
  Widget _sectionCard({
    required IconData icon,
    required String label,
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: _C.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _C.border),
                  ),
                  child: Icon(icon, color: _C.textSecondary, size: 15),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: _C.textMuted,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.8,
                      ),
                    ),
                    Text(
                      title,
                      style: const TextStyle(
                        color: _C.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: _C.border),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  // ── Text field ──
  Widget _field(
      String label,
      TextEditingController ctrl, {
        IconData icon = Icons.edit_outlined,
        TextInputType type = TextInputType.text,
        int maxLines = 1,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: ctrl,
        keyboardType: type,
        maxLines: maxLines,
        style: const TextStyle(
          color: _C.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(
            color: _C.textSecondary,
            fontSize: 13,
          ),
          prefixIcon: Icon(icon, color: _C.textMuted, size: 17),
          filled: true,
          fillColor: _C.surfaceElevated,
          contentPadding: const EdgeInsets.symmetric(
              horizontal: 14, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: _C.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: _C.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide:
            const BorderSide(color: _C.blue, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: _C.red),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── DELETE DIALOG ─────────────────────────
class _DeleteDialog extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: _C.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _C.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: _C.redDim,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _C.red.withOpacity(0.3)),
              ),
              child: const Icon(Icons.delete_forever_rounded,
                  color: _C.red, size: 26),
            ),
            const SizedBox(height: 16),
            const Text(
              'Delete Product',
              style: TextStyle(
                color: _C.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'This action cannot be undone.\nThe product will be permanently removed.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _C.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context, false),
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: _C.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _C.border),
                      ),
                      child: const Center(
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            color: _C.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context, true),
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: _C.redDim,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _C.red.withOpacity(0.4)),
                      ),
                      child: const Center(
                        child: Text(
                          'Delete',
                          style: TextStyle(
                            color: _C.red,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}