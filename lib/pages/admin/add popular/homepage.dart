import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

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

const bool kIsWeb = identical(0, 0.0);

// ═══════════════════════════════════════════════════════════════════════
//  ADD PRODUCT PAGE
// ═══════════════════════════════════════════════════════════════════════
class AddProductPage extends StatefulWidget {
  const AddProductPage({super.key});

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  // ════════════════════════════════════════════════════════════════════
  //  State
  // ════════════════════════════════════════════════════════════════════
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl        = TextEditingController();
  final _brandCtrl       = TextEditingController();
  final _priceCtrl       = TextEditingController();
  final _stockCtrl       = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  final _whatsappCtrl    = TextEditingController();
  final _callNumberCtrl  = TextEditingController();
  bool _isPopular = false;

  String? _selectedCategory;
  String? _selectedSubcategory;

  // ── Categories & Subcategories ────────────────────────────────────────
  final Map<String, List<String>> _categoriesAndSubcategories = {
    // ── Original ──
    'Mobile Phones and Tablets': ['Mobile Phones', 'Accessories for Phone', 'Smart Watches', 'Tablets'],
    'Electronics': ['Laptops and Computer', 'Audio and Equipments', 'Computer Accessories', 'Headphones', 'Softwares', 'Networking Products'],
    'Beauty and Health Care': ['Oral Care', 'Body Care', 'Fragrances'],
    'Fashion': ['Kids', 'Adults'],
    'Services': ['Rental', 'Education', 'Cleaning', 'I.T', 'Photography and Video Graphy'],
    // ── New ──
    'Grocery': ['Foods', 'Cooking', 'Drinks', 'Water'],
    'Health and Beauty': ['Fragrances', 'Sanitary Pads', 'Personal Care', 'Soap'],
    'Oral Care': ['Tooth Paste', 'Brush'],
    'Child Care': ['Pampers', 'Child Foods'],
    'Washing': ['Washing Soap', 'Detergents'],
    'Bathing': ['Bathing Soap'],
  };

  // ── Spec controllers ──────────────────────────────────────────────────
  final Map<String, TextEditingController> _specCtrls = {
    // ── Original ──
    'condition':           TextEditingController(),
    'model':               TextEditingController(),
    'internalStorage':     TextEditingController(),
    'ram':                 TextEditingController(),
    'color':               TextEditingController(),
    'operatingSystem':     TextEditingController(),
    'type':                TextEditingController(),
    'speakerConnectivity': TextEditingController(),
    'connectivity':        TextEditingController(),
    'processor':           TextEditingController(),
    'storageCapacity':     TextEditingController(),
    'storageType':         TextEditingController(),
    'graphicCard':         TextEditingController(),
    'numberOfCores':       TextEditingController(),
    'name':                TextEditingController(),
    'platform':            TextEditingController(),
    'version':             TextEditingController(),
    'formatDownload':      TextEditingController(),
    'numberOfLanPoints':   TextEditingController(),
    'maxLanSpeed':         TextEditingController(),
    'flavor':              TextEditingController(),
    'ingredients':         TextEditingController(),
    'features':            TextEditingController(),
    'volume':              TextEditingController(),
    'gender':              TextEditingController(),
    'size':                TextEditingController(),
    'specialization':      TextEditingController(),
    'Name':                TextEditingController(),
    'duration':            TextEditingController(),
    // ── New ──
    'weight':              TextEditingController(),
    'quantity':            TextEditingController(),
    'expiryDate':          TextEditingController(),
    'usage':               TextEditingController(),
    'ageRange':            TextEditingController(),
  };

  final ImagePicker _picker       = ImagePicker();
  final List<XFile> _pickedImages = [];
  bool _isSaving = false;

  int _currentStep = 0; // 0=Basic, 1=Media, 2=Specs, 3=Contact

  // ════════════════════════════════════════════════════════════════════
  //  Lifecycle
  // ════════════════════════════════════════════════════════════════════
  @override
  void dispose() {
    _nameCtrl.dispose();
    _brandCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    _descriptionCtrl.dispose();
    _whatsappCtrl.dispose();
    _callNumberCtrl.dispose();
    for (final c in _specCtrls.values) c.dispose();
    super.dispose();
  }

  // ════════════════════════════════════════════════════════════════════
  //  Image helpers
  // ════════════════════════════════════════════════════════════════════
  Future<void> _pickImage() async {
    if (kIsWeb) {
      // ───── WEB VERSION ─────
      final List<XFile>? images = await _picker.pickMultiImage(
        imageQuality: 85,
      );

      if (images == null || images.isEmpty) return;

      if (_pickedImages.length + images.length > 4) {
        _showSnack('You can only select a maximum of 4 images.', isError: true);
        return;
      }

      setState(() {
        _pickedImages.addAll(images.take(4 - _pickedImages.length));
      });
    } else {
      // ───── MOBILE VERSION ─────
      final List<XFile>? images = await _picker.pickMultiImage(
        imageQuality: 85,
      );

      if (images == null || images.isEmpty) return;

      if (_pickedImages.length + images.length > 4) {
        _showSnack('You can only select a maximum of 4 images.', isError: true);
        return;
      }

      setState(() {
        _pickedImages.addAll(images.take(4 - _pickedImages.length));
      });
    }
  }

  void _removeImage(int index) =>
      setState(() => _pickedImages.removeAt(index));

  // ════════════════════════════════════════════════════════════════════
  //  Build Specifications
  // ════════════════════════════════════════════════════════════════════
  Map<String, dynamic> _buildSpecifications() {
    if (_selectedSubcategory == null) return {};
    switch (_selectedSubcategory) {
    // ── Original cases ──
      case 'Mobile Phones':
        return {
          'condition':       _specCtrls['condition']!.text.trim(),
          'model':           _specCtrls['model']!.text.trim(),
          'internalStorage': _specCtrls['internalStorage']!.text.trim(),
          'ram':             _specCtrls['ram']!.text.trim(),
          'color':           _specCtrls['color']!.text.trim(),
          'operatingSystem': _specCtrls['operatingSystem']!.text.trim(),
        };
      case 'Accessories for Phone':
      case 'Smart Watches':
        return {
          'condition': _specCtrls['condition']!.text.trim(),
          'type':      _specCtrls['type']!.text.trim(),
          'color':     _specCtrls['color']!.text.trim(),
        };
      case 'Tablets':
        return {
          'condition':       _specCtrls['condition']!.text.trim(),
          'model':           _specCtrls['model']!.text.trim(),
          'internalStorage': _specCtrls['internalStorage']!.text.trim(),
          'ram':             _specCtrls['ram']!.text.trim(),
          'color':           _specCtrls['color']!.text.trim(),
          'operatingSystem': _specCtrls['operatingSystem']!.text.trim(),
        };
      case 'Laptops and Computer':
        return {
          'condition':       _specCtrls['condition']!.text.trim(),
          'model':           _specCtrls['model']!.text.trim(),
          'ram':             _specCtrls['ram']!.text.trim(),
          'color':           _specCtrls['color']!.text.trim(),
          'operatingSystem': _specCtrls['operatingSystem']!.text.trim(),
          'type':            _specCtrls['type']!.text.trim(),
          'processor':       _specCtrls['processor']!.text.trim(),
          'storageCapacity': _specCtrls['storageCapacity']!.text.trim(),
          'storageType':     _specCtrls['storageType']!.text.trim(),
          'graphicCard':     _specCtrls['graphicCard']!.text.trim(),
          'numberOfCores':   int.tryParse(_specCtrls['numberOfCores']!.text.trim()) ?? _specCtrls['numberOfCores']!.text.trim(),
        };
      case 'Audio and Equipments':
        final ct = _specCtrls['speakerConnectivity']!.text.trim();
        return {
          'condition':           _specCtrls['condition']!.text.trim(),
          'type':                _specCtrls['type']!.text.trim(),
          'speakerConnectivity': ct.isEmpty ? [] : ct.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
        };
      case 'Computer Accessories':
        return {'type': _specCtrls['type']!.text.trim()};
      case 'Headphones':
        final ct = _specCtrls['connectivity']!.text.trim();
        return {
          'type':         _specCtrls['type']!.text.trim(),
          'condition':    _specCtrls['condition']!.text.trim(),
          'connectivity': ct.isEmpty ? [] : ct.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
        };
      case 'Softwares':
        return {
          'name':           _specCtrls['name']!.text.trim(),
          'platform':       _specCtrls['platform']!.text.trim(),
          'version':        _specCtrls['version']!.text.trim(),
          'type':           _specCtrls['type']!.text.trim(),
          'formatDownload': _specCtrls['formatDownload']!.text.trim(),
        };
      case 'Networking Products':
        return {
          'type':              _specCtrls['type']!.text.trim(),
          'model':             _specCtrls['model']!.text.trim(),
          'numberOfLanPoints': int.tryParse(_specCtrls['numberOfLanPoints']!.text.trim()) ?? _specCtrls['numberOfLanPoints']!.text.trim(),
          'condition':         _specCtrls['condition']!.text.trim(),
          'maxLanSpeed':       int.tryParse(_specCtrls['maxLanSpeed']!.text.trim()) ?? _specCtrls['maxLanSpeed']!.text.trim(),
        };
      case 'Oral Care':
        return {
          'type':        _specCtrls['type']!.text.trim(),
          'flavor':      _specCtrls['flavor']!.text.trim(),
          'ingredients': _specCtrls['ingredients']!.text.trim(),
          'features':    _specCtrls['features']!.text.trim(),
        };
      case 'Body Care':
      case 'Fragrances':
        return {
          'type':   _specCtrls['type']!.text.trim(),
          'volume': _specCtrls['volume']!.text.trim(),
          'gender': _specCtrls['gender']!.text.trim(),
        };
      case 'Kids':
      case 'Adults':
        return {
          'type':   _specCtrls['type']!.text.trim(),
          'gender': _specCtrls['gender']!.text.trim(),
          'size':   _specCtrls['size']!.text.trim(),
          'color':  _specCtrls['color']!.text.trim(),
        };
      case 'Rental':
      case 'Education':
      case 'Cleaning':
      case 'I.T':
      case 'Photography and Video Graphy':
        return {
          'type':           _specCtrls['type']!.text.trim(),
          'specialization': _specCtrls['specialization']!.text.trim(),
          'Name':           _specCtrls['Name']!.text.trim(),
          'duration':       _specCtrls['duration']!.text.trim(),
        };

    // ── New cases ──
      case 'Foods':
      case 'Cooking':
      case 'Drinks':
        return {
          'weight':      _specCtrls['weight']!.text.trim(),
          'quantity':    _specCtrls['quantity']!.text.trim(),
          'flavor':      _specCtrls['flavor']!.text.trim(),
          'ingredients': _specCtrls['ingredients']!.text.trim(),
          'expiryDate':  _specCtrls['expiryDate']!.text.trim(),
        };
      case 'Water':
        return {
          'weight':     _specCtrls['weight']!.text.trim(),
          'quantity':   _specCtrls['quantity']!.text.trim(),
          'expiryDate': _specCtrls['expiryDate']!.text.trim(),
        };
      case 'Soap':
      case 'Personal Care':
        return {
          'weight':   _specCtrls['weight']!.text.trim(),
          'quantity': _specCtrls['quantity']!.text.trim(),
          'usage':    _specCtrls['usage']!.text.trim(),
          'gender':   _specCtrls['gender']!.text.trim(),
        };
      case 'Sanitary Pads':
        return {
          'quantity': _specCtrls['quantity']!.text.trim(),
          'usage':    _specCtrls['usage']!.text.trim(),
          'ageRange': _specCtrls['ageRange']!.text.trim(),
        };
      case 'Tooth Paste':
        return {
          'weight':      _specCtrls['weight']!.text.trim(),
          'quantity':    _specCtrls['quantity']!.text.trim(),
          'flavor':      _specCtrls['flavor']!.text.trim(),
          'ingredients': _specCtrls['ingredients']!.text.trim(),
          'expiryDate':  _specCtrls['expiryDate']!.text.trim(),
        };
      case 'Brush':
        return {
          'quantity': _specCtrls['quantity']!.text.trim(),
          'usage':    _specCtrls['usage']!.text.trim(),
        };
      case 'Pampers':
        return {
          'quantity': _specCtrls['quantity']!.text.trim(),
          'ageRange': _specCtrls['ageRange']!.text.trim(),
          'gender':   _specCtrls['gender']!.text.trim(),
        };
      case 'Child Foods':
        return {
          'weight':      _specCtrls['weight']!.text.trim(),
          'quantity':    _specCtrls['quantity']!.text.trim(),
          'flavor':      _specCtrls['flavor']!.text.trim(),
          'ingredients': _specCtrls['ingredients']!.text.trim(),
          'expiryDate':  _specCtrls['expiryDate']!.text.trim(),
          'ageRange':    _specCtrls['ageRange']!.text.trim(),
        };
      case 'Washing Soap':
      case 'Detergents':
      case 'Bathing Soap':
        return {
          'weight':      _specCtrls['weight']!.text.trim(),
          'quantity':    _specCtrls['quantity']!.text.trim(),
          'ingredients': _specCtrls['ingredients']!.text.trim(),
          'usage':       _specCtrls['usage']!.text.trim(),
        };

      default:
        return {};
    }
  }

  // ════════════════════════════════════════════════════════════════════
  //  Validate Specifications
  // ════════════════════════════════════════════════════════════════════
  String? _validateSpecs() {
    if (_selectedSubcategory == null || _selectedSubcategory!.isEmpty)
      return 'Please choose a subcategory';
    final needed = <String>[];
    switch (_selectedSubcategory) {
    // ── Original ──
      case 'Mobile Phones':         needed.addAll(['condition','model','internalStorage','ram','color','operatingSystem']); break;
      case 'Accessories for Phone': needed.addAll(['condition','type','color']); break;
      case 'Smart Watches':         needed.addAll(['condition','type','color']); break;
      case 'Tablets':               needed.addAll(['condition','model','internalStorage','ram','color','operatingSystem']); break;
      case 'Laptops and Computer':  needed.addAll(['condition','model','ram','color','operatingSystem','type','processor','storageCapacity','storageType','graphicCard','numberOfCores']); break;
      case 'Audio and Equipments':  needed.addAll(['condition','type','speakerConnectivity']); break;
      case 'Computer Accessories':  needed.addAll(['type']); break;
      case 'Headphones':            needed.addAll(['type','condition','connectivity']); break;
      case 'Softwares':             needed.addAll(['name','platform','version','type','formatDownload']); break;
      case 'Networking Products':   needed.addAll(['type','model','numberOfLanPoints','condition','maxLanSpeed']); break;
      case 'Oral Care':             needed.addAll(['type','flavor','ingredients','features']); break;
      case 'Body Care':             needed.addAll(['type','volume','gender']); break;
      case 'Fragrances':            needed.addAll(['type','volume','gender']); break;
      case 'Kids':                  needed.addAll(['type','gender','size','color']); break;
      case 'Adults':                needed.addAll(['type','gender','size','color']); break;
      case 'Rental':
      case 'Education':
      case 'Cleaning':
      case 'I.T':
      case 'Photography and Video Graphy':
        needed.addAll(['type','specialization','Name','duration']); break;
    // ── New ──
      case 'Foods':
      case 'Cooking':
      case 'Drinks':
        needed.addAll(['weight','quantity','flavor','ingredients','expiryDate']); break;
      case 'Water':
        needed.addAll(['weight','quantity','expiryDate']); break;
      case 'Soap':
      case 'Personal Care':
        needed.addAll(['weight','quantity','usage','gender']); break;
      case 'Sanitary Pads':
        needed.addAll(['quantity','usage','ageRange']); break;
      case 'Tooth Paste':
        needed.addAll(['weight','quantity','flavor','ingredients','expiryDate']); break;
      case 'Brush':
        needed.addAll(['quantity','usage']); break;
      case 'Pampers':
        needed.addAll(['quantity','ageRange','gender']); break;
      case 'Child Foods':
        needed.addAll(['weight','quantity','flavor','ingredients','expiryDate','ageRange']); break;
      case 'Washing Soap':
      case 'Detergents':
      case 'Bathing Soap':
        needed.addAll(['weight','quantity','ingredients','usage']); break;
    }
    for (final k in needed) {
      if (_specCtrls[k]!.text.trim().isEmpty) return 'Please fill in: $k';
    }
    return null;
  }

  // ════════════════════════════════════════════════════════════════════
  //  Upload & Save
  // ════════════════════════════════════════════════════════════════════
  Future<List<String>> _uploadImages(String productId) async {
    final storage = FirebaseStorage.instance;
    final List<String> urls = [];
    for (int i = 0; i < _pickedImages.length; i++) {
      final x   = _pickedImages[i];
      final ref = storage.ref().child('products/$productId/image_$i.jpg');
      UploadTask task;
      if (kIsWeb) {
        final bytes = await x.readAsBytes();
        task = ref.putData(bytes);
      } else {
        task = ref.putFile(File(x.path));
      }
      final snap = await task.whenComplete(() {});
      urls.add(await snap.ref.getDownloadURL());
    }
    return urls;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory == null)    { _showSnack('Please select a category',       isError: true); return; }
    if (_selectedSubcategory == null) { _showSnack('Please select a subcategory',    isError: true); return; }
    if (_pickedImages.length != 4)    { _showSnack('Please select exactly 4 images', isError: true); return; }
    final specErr = _validateSpecs();
    if (specErr != null) { _showSnack(specErr, isError: true); return; }
    final price = double.tryParse(_priceCtrl.text.trim());
    if (price == null || price <= 0)  { _showSnack('Enter a valid price',        isError: true); return; }
    final stock = int.tryParse(_stockCtrl.text.trim());
    if (stock == null || stock < 0)   { _showSnack('Enter a valid stock',        isError: true); return; }
    final whatsapp = int.tryParse(_whatsappCtrl.text.trim());
    if (whatsapp == null)             { _showSnack('Enter a valid WhatsApp number', isError: true); return; }
    final callNumber = int.tryParse(_callNumberCtrl.text.trim());
    if (callNumber == null)           { _showSnack('Enter a valid call number',  isError: true); return; }

    setState(() => _isSaving = true);
    try {
      final productId = _nameCtrl.text.trim().replaceAll(RegExp(r'[.#$/\[\]]'), '_');
      final docRef    = FirebaseFirestore.instance.collection('All Products').doc(productId);
      final imageUrls = await _uploadImages(productId);
      final now       = Timestamp.now();

      await docRef.set({
        'category'      : _selectedCategory,
        'subcategory'   : _selectedSubcategory,
        'productName'   : _nameCtrl.text.trim(),
        'brand'         : _brandCtrl.text.trim(),
        'price'         : price,
        'stock'         : stock,
        'description'   : _descriptionCtrl.text.trim(),
        'whatsapp'      : whatsapp,
        'callNumber'    : callNumber,
        'popular'       : _isPopular,
        'images'        : imageUrls,
        'specifications': _buildSpecifications(),
        'createdAt'     : now,
        'updatedAt'     : now,
      });

      if (mounted) {
        _showSnack('Product added successfully! 🎉');

      }
    } catch (e) {
      if (mounted) _showSnack('Failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _resetForm() {
    _nameCtrl.clear();
    _brandCtrl.clear();
    _priceCtrl.clear();
    _stockCtrl.clear();
    _descriptionCtrl.clear();
    _whatsappCtrl.clear();
    _callNumberCtrl.clear();
    for (final c in _specCtrls.values) c.clear();
    setState(() {
      _selectedCategory    = null;
      _selectedSubcategory = null;
      _pickedImages.clear();
      _isPopular   = false;
      _currentStep = 0;
    });
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
                isError ? Icons.error_outline_rounded : Icons.check_circle_rounded,
                color: _K.white, size: 18),
            const SizedBox(width: 10),
            Expanded(child: Text(msg,
                style: const TextStyle(fontWeight: FontWeight.w600))),
          ],
        ),
        backgroundColor: isError ? Colors.redAccent : _K.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════
  //  BUILD
  // ════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _K.bg,
      appBar: AppBar(
        backgroundColor: _K.green,
        elevation: 0,
        iconTheme: const IconThemeData(color: _K.white),
        title: const Text(
          'Add Product',
          style: TextStyle(color: _K.white, fontWeight: FontWeight.bold, fontSize: 17),
        ),
        centerTitle: true,
        actions: [
          if (!_isSaving)
            TextButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.cloud_upload_rounded, color: _K.white, size: 18),
              label: const Text('Publish',
                  style: TextStyle(color: _K.white, fontWeight: FontWeight.bold)),
            )
          else
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 20, height: 20,
                  child: CircularProgressIndicator(color: _K.white, strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: AbsorbPointer(
        absorbing: _isSaving,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 60),
            children: [
              _buildStepTabs(),
              const SizedBox(height: 20),

              // ── Step 0: Basic Info ─────────────────────────────────
              if (_currentStep == 0) ...[
                _sectionLabel(Icons.info_outline_rounded, 'Basic Information'),
                const SizedBox(height: 12),
                _buildCard([
                  _buildDropdown(
                    label: 'Category',
                    value: _selectedCategory,
                    items: _categoriesAndSubcategories.keys.toList(),
                    icon: Icons.grid_view_rounded,
                    onChanged: (v) => setState(() {
                      _selectedCategory    = v;
                      _selectedSubcategory = null;
                    }),
                    validator: (v) => (v == null || v.isEmpty) ? 'Select a category' : null,
                  ),
                  const SizedBox(height: 12),
                  _buildDropdown(
                    label: 'Subcategory',
                    value: _selectedSubcategory,
                    items: _selectedCategory != null
                        ? _categoriesAndSubcategories[_selectedCategory]!
                        : [],
                    icon: Icons.account_tree_outlined,
                    onChanged: (v) => setState(() => _selectedSubcategory = v),
                    validator: (v) => (v == null || v.isEmpty) ? 'Select a subcategory' : null,
                  ),
                  const SizedBox(height: 12),
                  _field(_nameCtrl, 'Product Name', Icons.label_outline_rounded,
                      validator: (v) => v!.trim().isEmpty ? 'Enter name' : null),
                  const SizedBox(height: 12),
                  _field(_brandCtrl, 'Brand', Icons.branding_watermark_outlined,
                      validator: (v) => v!.trim().isEmpty ? 'Enter brand' : null),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: _field(_priceCtrl, 'Price (GHS)', Icons.attach_money_rounded,
                        inputType: const TextInputType.numberWithOptions(decimal: true),
                        hint: '0.00',
                        validator: (v) {
                          final d = double.tryParse(v?.trim() ?? '');
                          return (d == null || d <= 0) ? 'Invalid' : null;
                        })),
                    const SizedBox(width: 12),
                    Expanded(child: _field(_stockCtrl, 'Stock', Icons.inventory_2_outlined,
                        inputType: TextInputType.number,
                        hint: '0',
                        validator: (v) {
                          final n = int.tryParse(v?.trim() ?? '');
                          return (n == null || n < 0) ? 'Invalid' : null;
                        })),
                  ]),
                  const SizedBox(height: 12),
                  _field(_descriptionCtrl, 'Description', Icons.description_outlined,
                      maxLines: 4,
                      validator: (v) => v!.trim().isEmpty ? 'Enter description' : null),
                  const SizedBox(height: 4),
                  _buildPopularToggle(),
                ]),
              ],

              // ── Step 1: Media ──────────────────────────────────────
              if (_currentStep == 1) ...[
                _sectionLabel(Icons.photo_library_outlined, 'Product Images'),
                const SizedBox(height: 4),
                Text('Add exactly 4 high-quality images',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                const SizedBox(height: 12),
                _buildImagePicker(),
              ],

              // ── Step 2: Specifications ─────────────────────────────
              if (_currentStep == 2) ...[
                _sectionLabel(Icons.tune_rounded, 'Specifications'),
                const SizedBox(height: 4),
                if (_selectedSubcategory == null)
                  _buildEmptySpec()
                else ...[
                  Text('Fields for $_selectedSubcategory',
                      style: const TextStyle(fontSize: 12, color: _K.textMid)),
                  const SizedBox(height: 12),
                  _buildCard([_buildSubcategorySpecForm()]),
                ],
              ],

              // ── Step 3: Contact ────────────────────────────────────
              if (_currentStep == 3) ...[
                _sectionLabel(Icons.contact_phone_outlined, 'Contact Information'),
                const SizedBox(height: 12),
                _buildCard([
                  _field(_whatsappCtrl, 'WhatsApp Number', Icons.chat_rounded,
                      inputType: TextInputType.phone,
                      hint: '024 000 0000',
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        return n == null ? 'Enter valid number' : null;
                      }),
                  const SizedBox(height: 12),
                  _field(_callNumberCtrl, 'Call Number', Icons.call_rounded,
                      inputType: TextInputType.phone,
                      hint: '024 000 0000',
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        return n == null ? 'Enter valid number' : null;
                      }),
                ]),
                const SizedBox(height: 28),
                _buildSaveButton(),
              ],

              const SizedBox(height: 20),
              _buildStepNavButtons(),
            ],
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════
  //  Widget Builders
  // ════════════════════════════════════════════════════════════════════

  static const _stepLabels = ['Basic', 'Media', 'Specs', 'Contact'];
  static const _stepIcons  = [
    Icons.info_outline_rounded,
    Icons.photo_library_outlined,
    Icons.tune_rounded,
    Icons.contact_phone_outlined,
  ];

  Widget _buildStepTabs() {
    return Row(
      children: List.generate(_stepLabels.length, (i) {
        final done   = i < _currentStep;
        final active = i == _currentStep;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _currentStep = i),
            child: Column(
              children: [
                Row(
                  children: [
                    if (i > 0)
                      Expanded(child: Container(height: 2,
                          color: done ? _K.green : Colors.grey.shade200)),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: 34, height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: active ? _K.green : done ? _K.greenLight : Colors.grey.shade200,
                      ),
                      child: Icon(done ? Icons.check_rounded : _stepIcons[i],
                          size: 16,
                          color: (active || done) ? _K.white : Colors.grey),
                    ),
                    if (i < _stepLabels.length - 1)
                      Expanded(child: Container(height: 2,
                          color: done ? _K.green : Colors.grey.shade200)),
                  ],
                ),
                const SizedBox(height: 5),
                Text(_stepLabels[i],
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: active ? FontWeight.bold : FontWeight.normal,
                      color: active ? _K.green : Colors.grey.shade400,
                    )),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildStepNavButtons() {
    return Row(
      children: [
        if (_currentStep > 0)
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => setState(() => _currentStep--),
              style: OutlinedButton.styleFrom(
                foregroundColor: _K.green,
                side: const BorderSide(color: _K.green),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              icon: const Icon(Icons.arrow_back_rounded, size: 17),
              label: const Text('Back', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        if (_currentStep > 0) const SizedBox(width: 12),
        if (_currentStep < 3)
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => setState(() => _currentStep++),
              style: ElevatedButton.styleFrom(
                backgroundColor: _K.green,
                foregroundColor: _K.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 17),
              label: const Text('Next', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
      ],
    );
  }

  Widget _sectionLabel(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 17, color: _K.green),
        const SizedBox(width: 8),
        Text(text,
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.bold, color: _K.textDark)),
      ],
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: _K.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: _K.green.withOpacity(0.07), blurRadius: 10, offset: const Offset(0, 3))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required IconData icon,
    required void Function(String?) onChanged,
    String? Function(String?)? validator,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: _K.textMid, fontSize: 13),
        prefixIcon: Icon(icon, color: _K.green, size: 19),
        filled: true,
        fillColor: _K.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _K.green, width: 1.5)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.green.shade100)),
      ),
      items: items.map((s) => DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 13)))).toList(),
      onChanged: onChanged,
      validator: validator,
    );
  }

  Widget _field(
      TextEditingController ctrl,
      String label,
      IconData icon, {
        int maxLines             = 1,
        String? hint,
        TextInputType inputType  = TextInputType.text,
        String? Function(String?)? validator,
      }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: inputType,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: _K.textMid, fontSize: 13),
        prefixIcon: Icon(icon, color: _K.green, size: 19),
        filled: true,
        fillColor: _K.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _K.green, width: 1.5)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.green.shade100)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.redAccent)),
      ),
    );
  }

  Widget _buildPopularToggle() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _isPopular ? _K.greenSurface : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _isPopular ? _K.green : Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.local_fire_department_rounded,
              color: _isPopular ? Colors.orange : Colors.grey, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Mark as Popular',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: _K.textDark)),
                Text('Shows in Flash Deals & Popular sections',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
              ],
            ),
          ),
          Switch(
            value: _isPopular,
            activeColor: _K.green,
            onChanged: (v) => setState(() => _isPopular = v),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePicker() {
    return Column(
      children: [
        Row(
          children: List.generate(4, (i) {
            final filled = i < _pickedImages.length;
            return Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                height: 5,
                decoration: BoxDecoration(
                  color: filled ? _K.green : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
        Text(
          '${_pickedImages.length} / 4 images selected',
          style: TextStyle(
              fontSize: 12,
              color: _pickedImages.length == 4 ? _K.green : Colors.grey.shade400,
              fontWeight: _pickedImages.length == 4 ? FontWeight.bold : FontWeight.normal),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1,
          ),
          itemCount: 4,
          itemBuilder: (_, i) {
            final hasPic = i < _pickedImages.length;
            return GestureDetector(
              onTap: hasPic ? null : _pickImage,
              child: Container(
                decoration: BoxDecoration(
                  color: hasPic ? Colors.transparent : _K.greenSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: hasPic ? Colors.transparent : Colors.green.shade200,
                  ),
                ),
                child: hasPic
                    ? Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: kIsWeb
                          ? Image.network(
                        _pickedImages[i].path,
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                      )
                          : Image.file(
                        File(_pickedImages[i].path),
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 6, right: 6,
                      child: GestureDetector(
                        onTap: () => _removeImage(i),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                          child: const Icon(Icons.close_rounded, size: 14, color: _K.white),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 6, left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(6)),
                        child: Text('Photo ${i + 1}',
                            style: const TextStyle(color: _K.white, fontSize: 10)),
                      ),
                    ),
                  ],
                )
                    : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_photo_alternate_outlined, color: Colors.green.shade300, size: 32),
                    const SizedBox(height: 6),
                    Text('Photo ${i + 1}', style: const TextStyle(fontSize: 12, color: _K.textMid)),
                    Text('Tap to add', style: TextStyle(fontSize: 10, color: Colors.grey.shade400)),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildEmptySpec() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: Column(
          children: [
            Icon(Icons.tune_rounded, size: 52, color: Colors.green.shade200),
            const SizedBox(height: 10),
            const Text('Select a category & subcategory first',
                style: TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => setState(() => _currentStep = 0),
              style: TextButton.styleFrom(foregroundColor: _K.green),
              child: const Text('Go to Basic Info'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton.icon(
        onPressed: _isSaving ? null : _save,
        style: ElevatedButton.styleFrom(
          backgroundColor: _K.green,
          foregroundColor: _K.white,
          elevation: 2,
          shadowColor: _K.green.withOpacity(0.35),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        ),
        icon: const Icon(Icons.cloud_upload_rounded, size: 20),
        label: Text(
          _isSaving ? 'Publishing...' : 'Publish Product',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
    );
  }

  Widget _specField(String label, TextEditingController ctrl,
      {TextInputType keyboardType = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: ctrl,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: _K.textMid, fontSize: 13),
          filled: true,
          fillColor: _K.greenSurface,
          contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _K.green, width: 1.5)),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════
  //  Spec Form
  // ════════════════════════════════════════════════════════════════════
  Widget _buildSubcategorySpecForm() {
    if (_selectedSubcategory == null) return const SizedBox.shrink();
    switch (_selectedSubcategory) {
    // ── Original cases ──
      case 'Mobile Phones':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Condition', _specCtrls['condition']!),
          _specField('Model', _specCtrls['model']!),
          _specField('Internal Storage', _specCtrls['internalStorage']!),
          _specField('RAM', _specCtrls['ram']!),
          _specField('Color', _specCtrls['color']!),
          _specField('Operating System', _specCtrls['operatingSystem']!),
        ]);
      case 'Accessories for Phone':
      case 'Smart Watches':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Condition', _specCtrls['condition']!),
          _specField('Type', _specCtrls['type']!),
          _specField('Color', _specCtrls['color']!),
        ]);
      case 'Tablets':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Condition', _specCtrls['condition']!),
          _specField('Model', _specCtrls['model']!),
          _specField('Internal Storage', _specCtrls['internalStorage']!),
          _specField('RAM', _specCtrls['ram']!),
          _specField('Color', _specCtrls['color']!),
          _specField('Operating System', _specCtrls['operatingSystem']!),
        ]);
      case 'Laptops and Computer':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Condition', _specCtrls['condition']!),
          _specField('Model', _specCtrls['model']!),
          _specField('RAM', _specCtrls['ram']!),
          _specField('Color', _specCtrls['color']!),
          _specField('Operating System', _specCtrls['operatingSystem']!),
          _specField('Type', _specCtrls['type']!),
          _specField('Processor', _specCtrls['processor']!),
          _specField('Storage Capacity', _specCtrls['storageCapacity']!),
          _specField('Storage Type', _specCtrls['storageType']!),
          _specField('Graphic Card', _specCtrls['graphicCard']!),
          _specField('Number of Cores', _specCtrls['numberOfCores']!, keyboardType: TextInputType.number),
        ]);
      case 'Audio and Equipments':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Condition', _specCtrls['condition']!),
          _specField('Type', _specCtrls['type']!),
          _specField('Speaker Connectivity (comma-separated)', _specCtrls['speakerConnectivity']!),
        ]);
      case 'Computer Accessories':
        return _specField('Type', _specCtrls['type']!);
      case 'Headphones':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Type', _specCtrls['type']!),
          _specField('Condition', _specCtrls['condition']!),
          _specField('Connectivity (comma-separated)', _specCtrls['connectivity']!),
        ]);
      case 'Softwares':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Name', _specCtrls['name']!),
          _specField('Platform', _specCtrls['platform']!),
          _specField('Version', _specCtrls['version']!),
          _specField('Type', _specCtrls['type']!),
          _specField('Format Download', _specCtrls['formatDownload']!),
        ]);
      case 'Networking Products':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Type', _specCtrls['type']!),
          _specField('Model', _specCtrls['model']!),
          _specField('Number Of LAN Points', _specCtrls['numberOfLanPoints']!, keyboardType: TextInputType.number),
          _specField('Condition', _specCtrls['condition']!),
          _specField('Max LAN Speed', _specCtrls['maxLanSpeed']!, keyboardType: TextInputType.number),
        ]);
      case 'Oral Care':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Type', _specCtrls['type']!),
          _specField('Flavor', _specCtrls['flavor']!),
          _specField('Ingredients', _specCtrls['ingredients']!),
          _specField('Features', _specCtrls['features']!),
        ]);
      case 'Body Care':
      case 'Fragrances':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Type', _specCtrls['type']!),
          _specField('Volume', _specCtrls['volume']!),
          _specField('Gender', _specCtrls['gender']!),
        ]);
      case 'Kids':
      case 'Adults':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Type', _specCtrls['type']!),
          _specField('Gender', _specCtrls['gender']!),
          _specField('Size', _specCtrls['size']!),
          _specField('Color', _specCtrls['color']!),
        ]);
      case 'Rental':
      case 'Education':
      case 'Cleaning':
      case 'I.T':
      case 'Photography and Video Graphy':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Type', _specCtrls['type']!),
          _specField('Specialization', _specCtrls['specialization']!),
          _specField('Name', _specCtrls['Name']!),
          _specField('Duration', _specCtrls['duration']!),
        ]);

    // ── New cases ──
      case 'Foods':
      case 'Cooking':
      case 'Drinks':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Weight', _specCtrls['weight']!),
          _specField('Quantity', _specCtrls['quantity']!),
          _specField('Flavor', _specCtrls['flavor']!),
          _specField('Ingredients', _specCtrls['ingredients']!),
          _specField('Expiry Date', _specCtrls['expiryDate']!),
        ]);
      case 'Water':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Weight', _specCtrls['weight']!),
          _specField('Quantity', _specCtrls['quantity']!),
          _specField('Expiry Date', _specCtrls['expiryDate']!),
        ]);
      case 'Soap':
      case 'Personal Care':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Weight', _specCtrls['weight']!),
          _specField('Quantity', _specCtrls['quantity']!),
          _specField('Usage', _specCtrls['usage']!),
          _specField('Gender', _specCtrls['gender']!),
        ]);
      case 'Sanitary Pads':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Quantity', _specCtrls['quantity']!),
          _specField('Usage', _specCtrls['usage']!),
          _specField('Age Range', _specCtrls['ageRange']!),
        ]);
      case 'Tooth Paste':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Weight', _specCtrls['weight']!),
          _specField('Quantity', _specCtrls['quantity']!),
          _specField('Flavor', _specCtrls['flavor']!),
          _specField('Ingredients', _specCtrls['ingredients']!),
          _specField('Expiry Date', _specCtrls['expiryDate']!),
        ]);
      case 'Brush':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Quantity', _specCtrls['quantity']!),
          _specField('Usage', _specCtrls['usage']!),
        ]);
      case 'Pampers':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Quantity', _specCtrls['quantity']!),
          _specField('Age Range', _specCtrls['ageRange']!),
          _specField('Gender', _specCtrls['gender']!),
        ]);
      case 'Child Foods':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Weight', _specCtrls['weight']!),
          _specField('Quantity', _specCtrls['quantity']!),
          _specField('Flavor', _specCtrls['flavor']!),
          _specField('Ingredients', _specCtrls['ingredients']!),
          _specField('Expiry Date', _specCtrls['expiryDate']!),
          _specField('Age Range', _specCtrls['ageRange']!),
        ]);
      case 'Washing Soap':
      case 'Detergents':
      case 'Bathing Soap':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _specField('Weight', _specCtrls['weight']!),
          _specField('Quantity', _specCtrls['quantity']!),
          _specField('Ingredients', _specCtrls['ingredients']!),
          _specField('Usage', _specCtrls['usage']!),
        ]);

      default:
        return const SizedBox.shrink();
    }
  }
}

// ── Constant extensions ───────────────────────────────────────────────
extension _KX on _K {
  static const Color greenSurface = Color(0xFFE8F5E9);
  static const Color textMid      = Color(0xFF4E6B52);
}