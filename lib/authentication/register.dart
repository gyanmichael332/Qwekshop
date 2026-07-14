import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// ─────────────────────────────────────────────────────────────
//  Design tokens
// ─────────────────────────────────────────────────────────────
class _R {
  static const Color primary     = Color(0xFF0D3B2E); // deep forest
  static const Color accent      = Color(0xFF1B8A4A); // emerald
  static const Color gold        = Color(0xFFC9A84C); // warm gold
  static const Color surface     = Color(0xFFF7FAF8);
  static const Color cardBg      = Colors.white;
  static const Color inputBg     = Color(0xFFF0F7F3);
  static const Color textDark    = Color(0xFF0D2B1E);
  static const Color textMid     = Color(0xFF4E6B57);
  static const Color textLight   = Color(0xFF8FA898);
  static const Color divider     = Color(0xFFD8EAE0);
  static const Color error       = Color(0xFFD64045);
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage>
    with SingleTickerProviderStateMixin {
  // ─── All original state — UNCHANGED ──────────────────────────────────
  final _formKey = GlobalKey<FormState>();

  String _fullName        = '';
  String _email           = '';
  String _password        = '';
  String _confirmPassword = '';
  String _phone           = '';
  bool   _agreed          = false;

  bool _obscurePassword = true;
  bool _isLoading       = false;

  final _nameFocusNode    = FocusNode();
  final _emailFocusNode   = FocusNode();
  final _passwordFocusNode = FocusNode();
  final _confirmFocusNode = FocusNode();
  final _phoneFocusNode   = FocusNode();

  late final AnimationController _animCtrl;
  late final Animation<double>   _fadeAnim;
  late final Animation<Offset>   _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _nameFocusNode.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _confirmFocusNode.dispose();
    _phoneFocusNode.dispose();
    super.dispose();
  }

  // ─── All original logic — UNCHANGED ──────────────────────────────────
  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must agree to the terms.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: _email, password: _password);

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .set({
        'fullName' : _fullName,
        'email'    : _email,
        'phone'    : _phone,
        'createdAt': Timestamp.now(),
        'uid'      : userCredential.user!.uid,
        'role'     : 'buyer',
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Registration successful!')),
      );
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Registration failed')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ─── Build ────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _R.surface,
      body: Stack(
        children: [
          // ── Decorative header band ────────────────────────────────────
          _HeaderBand(),

          // ── Content ───────────────────────────────────────────────────
          SafeArea(
            child: Column(
              children: [
                // App-bar row
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: Colors.white, size: 20),
                      ),
                      const Spacer(),
                      const Text('Create Account',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              letterSpacing: 0.4)),
                      const Spacer(),
                      const SizedBox(width: 48), // balance
                    ],
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                    child: FadeTransition(
                      opacity: _fadeAnim,
                      child: SlideTransition(
                        position: _slideAnim,
                        child: Column(
                          children: [
                            const SizedBox(height: 20),

                            // ── Hero badge ────────────────────────────
                            _HeroBadge(),
                            const SizedBox(height: 24),

                            // ── Main form card ────────────────────────
                            _FormCard(
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _sectionHeading('Personal Details'),
                                    const SizedBox(height: 14),
                                    _buildTextField(
                                        'Full Name',
                                        Icons.person_outline_rounded,
                                            (val) => _fullName = val,
                                        _nameFocusNode,
                                        _emailFocusNode),
                                    _buildTextField(
                                        'Email Address',
                                        Icons.mail_outline_rounded,
                                            (val) => _email = val,
                                        _emailFocusNode,
                                        _passwordFocusNode,
                                        inputType: TextInputType.emailAddress),
                                    _buildTextField(
                                        'Phone Number',
                                        Icons.phone_outlined,
                                            (val) => _phone = val,
                                        _phoneFocusNode,
                                        null,
                                        inputType: TextInputType.phone),

                                    const SizedBox(height: 8),
                                    _divider(),
                                    const SizedBox(height: 16),

                                    _sectionHeading('Security'),
                                    const SizedBox(height: 14),
                                    _buildPasswordField(isConfirm: false),
                                    _buildPasswordField(isConfirm: true),

                                    const SizedBox(height: 12),
                                    _divider(),
                                    const SizedBox(height: 16),

                                    // Terms checkbox (redesigned, same logic)
                                    _TermsRow(
                                      agreed: _agreed,
                                      onChanged: (val) =>
                                          setState(() => _agreed = val ?? false),
                                    ),

                                    const SizedBox(height: 24),

                                    // Register button
                                    _isLoading
                                        ? const Center(
                                      child: Padding(
                                        padding: EdgeInsets.all(10),
                                        child: CircularProgressIndicator(
                                            color: _R.accent,
                                            strokeWidth: 2.5),
                                      ),
                                    )
                                        : _RegisterButton(onTap: _register),

                                    const SizedBox(height: 16),

                                    // Back to login hint
                                    Center(
                                      child: GestureDetector(
                                        onTap: () => Navigator.pop(context),
                                        child: RichText(
                                          text: const TextSpan(
                                            text: 'Already have an account? ',
                                            style: TextStyle(
                                                color: _R.textLight,
                                                fontSize: 13),
                                            children: [
                                              TextSpan(
                                                text: 'Sign In',
                                                style: TextStyle(
                                                    color: _R.accent,
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 13),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),
                            _FooterNote(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Helpers — styling only, all original logic kept ─────────────────

  Widget _sectionHeading(String text) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 16,
          decoration: BoxDecoration(
            color: _R.gold,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(text,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _R.textMid,
                letterSpacing: 0.8)),
      ],
    );
  }

  Widget _divider() => Container(
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          _R.divider.withOpacity(0),
          _R.divider,
          _R.divider.withOpacity(0),
        ]),
      ));

  // ── Original _buildTextField — logic UNCHANGED, decoration updated ──
  Widget _buildTextField(
      String label,
      IconData icon,
      Function(String) onChanged,
      FocusNode focusNode,
      FocusNode? nextFocus, {
        TextInputType inputType = TextInputType.text,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        keyboardType: inputType,
        focusNode: focusNode,
        style: const TextStyle(
            color: _R.textDark, fontSize: 14, fontWeight: FontWeight.w500),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(
              color: _R.textLight, fontSize: 13, fontWeight: FontWeight.w500),
          prefixIcon: Icon(icon, color: _R.accent, size: 20),
          filled: true,
          fillColor: _R.inputBg,
          contentPadding:
          const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: _R.divider, width: 1.2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _R.accent, width: 1.8),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _R.error, width: 1.2),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _R.error, width: 1.8),
          ),
        ),
        onChanged: onChanged,
        textInputAction:
        nextFocus != null ? TextInputAction.next : TextInputAction.done,
        onFieldSubmitted: (_) {
          if (nextFocus != null) FocusScope.of(context).requestFocus(nextFocus);
        },
        validator: (value) =>
        value == null || value.isEmpty ? 'Enter $label' : null,
      ),
    );
  }

  // ── Original _buildPasswordField — logic UNCHANGED, decoration updated ──
  Widget _buildPasswordField({required bool isConfirm}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        obscureText: _obscurePassword,
        focusNode: isConfirm ? _confirmFocusNode : _passwordFocusNode,
        style: const TextStyle(
            color: _R.textDark, fontSize: 14, fontWeight: FontWeight.w500),
        decoration: InputDecoration(
          labelText: isConfirm ? 'Confirm Password' : 'Password',
          labelStyle: const TextStyle(
              color: _R.textLight, fontSize: 13, fontWeight: FontWeight.w500),
          prefixIcon: const Icon(Icons.lock_outline_rounded,
              color: _R.accent, size: 20),
          suffixIcon: IconButton(
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: _R.textMid,
              size: 20,
            ),
            onPressed: () =>
                setState(() => _obscurePassword = !_obscurePassword),
          ),
          filled: true,
          fillColor: _R.inputBg,
          contentPadding:
          const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: _R.divider, width: 1.2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _R.accent, width: 1.8),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _R.error, width: 1.2),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _R.error, width: 1.8),
          ),
        ),
        onChanged: (val) =>
        isConfirm ? _confirmPassword = val : _password = val,
        validator: (value) {
          if (value == null || value.isEmpty) return 'Enter password';
          if (!isConfirm && value.length < 6) {
            return 'Password must be at least 6 characters';
          }
          if (isConfirm && value != _password) {
            return 'Passwords do not match';
          }
          return null;
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  Sub-widgets
// ═══════════════════════════════════════════════════════════════

class _HeaderBand extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0A2E20), Color(0xFF1B6B40)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(36),
          bottomRight: Radius.circular(36),
        ),
      ),
      child: Stack(
        children: [
          // Decorative circles
          Positioned(
            top: -30,
            right: -30,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.04),
              ),
            ),
          ),
          Positioned(
            bottom: 10,
            left: -20,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.05),
              ),
            ),
          ),
          Positioned(
            top: 40,
            right: 60,
            child: Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFC9A84C),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                  color: const Color(0xFF1B8A4A).withOpacity(0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 8)),
            ],
          ),
          child: const Icon(Icons.storefront_rounded,
              size: 34, color: Color(0xFF1B8A4A)),
        ),
        const SizedBox(height: 14),
        const Text('Join Our Marketplace',
            style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: _R.textDark,
                letterSpacing: -0.3)),
        const SizedBox(height: 4),
        const Text('Fill in your details to start buying',
            style: TextStyle(fontSize: 13, color: _R.textLight)),
      ],
    );
  }
}

class _FormCard extends StatelessWidget {
  final Widget child;
  const _FormCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _R.cardBg,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0D3B2E).withOpacity(0.08),
            blurRadius: 30,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: _R.divider.withOpacity(0.6)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: child,
    );
  }
}

class _TermsRow extends StatelessWidget {
  final bool agreed;
  final ValueChanged<bool?> onChanged;
  const _TermsRow({required this.agreed, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!agreed),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: agreed
              ? const Color(0xFFE8F5EE)
              : const Color(0xFFF7F7F7),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: agreed
                  ? const Color(0xFF1B8A4A)
                  : _R.divider),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: agreed ? _R.accent : Colors.transparent,
                border: Border.all(
                    color: agreed ? _R.accent : _R.textLight, width: 1.8),
                borderRadius: BorderRadius.circular(6),
              ),
              child: agreed
                  ? const Icon(Icons.check_rounded,
                  color: Colors.white, size: 14)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: RichText(
                text: const TextSpan(
                  text: 'I agree to the ',
                  style: TextStyle(color: _R.textMid, fontSize: 13),
                  children: [
                    TextSpan(
                      text: 'Terms & Conditions',
                      style: TextStyle(
                          color: _R.accent,
                          fontWeight: FontWeight.w700,
                          fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RegisterButton extends StatelessWidget {
  final VoidCallback onTap;
  const _RegisterButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF145F34), Color(0xFF1B8A4A)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1B8A4A).withOpacity(0.38),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_add_alt_1_rounded,
                color: Colors.white, size: 20),
            SizedBox(width: 10),
            Text('Create Account',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3)),
          ],
        ),
      ),
    );
  }
}

class _FooterNote extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _R.divider),
          ),
          child: const Row(
            children: [
              Icon(Icons.shield_outlined, color: _R.accent, size: 14),
              SizedBox(width: 5),
              Text('Your data is securely protected',
                  style: TextStyle(
                      fontSize: 11,
                      color: _R.textMid,
                      fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    );
  }
}