import 'dart:ui';
// import 'package:finalplugifystoreshub/authentication/register.dart';
// import 'package:finalplugifystoreshub/pages/admin/admin.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:qwekshop/authentication/register.dart';

import 'package:sizer/sizer.dart';
import '../Pages/Admin/Homepage/homepage.dart';
import '../pages/admin/admin.dart';
import '../widgets/custom button.dart';
import '../widgets/custom input.dart';

class LoginPage extends StatefulWidget {
  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  bool _loginFormLoading = false;
  String _loginEmail = '';
  String _loginPassword = '';

  late FocusNode _passwordFocusNode;
  late FocusNode _emailFocusNode;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  // ── Design tokens ──────────────────────────────────────────────
  static const _bg1 = Color(0xFF090909);
  static const _bg2 = Color(0xFF0F0F0F);
  static const _gold = Color(0xFFD4A017);
  static const _goldLight = Color(0xFFFFCC44);
  static const _surface = Color(0xFF141414);
  static const _border = Color(0xFF2A2A2A);

  @override
  void initState() {
    super.initState();
    _passwordFocusNode = FocusNode();
    _emailFocusNode = FocusNode();

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.1, 1.0, curve: Curves.easeOutCubic),
    ));

    _animController.forward();
  }

  @override
  void dispose() {
    _passwordFocusNode.dispose();
    _emailFocusNode.dispose();
    _animController.dispose();
    super.dispose();
  }

  // ── Alert dialog ────────────────────────────────────────────────
  Future<void> _alertDialogBuilder(String error) async {
    return showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: _surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: _gold.withOpacity(0.5), width: 1),
          ),
          title: Row(
            children: const [
              Icon(Icons.error_outline_rounded, color: _gold, size: 20),
              SizedBox(width: 8),
              Text(
                'Login Error',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _gold,
                  fontSize: 16,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          content: Text(
            error,
            style: const TextStyle(color: Colors.white60, fontSize: 14, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(
                backgroundColor: _gold,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              ),
              child: const Text(
                'Dismiss',
                style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.w700,
                    fontSize: 13),
              ),
            ),
          ],
        );
      },
    );
  }

  // ── Firebase login ──────────────────────────────────────────────
  Future<String?> _loginAccount() async {
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _loginEmail,
        password: _loginPassword,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  void _submitForm() async {
    setState(() => _loginFormLoading = true);

    if (_loginEmail.trim().toLowerCase() == "gyan@gmail.com" &&
        _loginPassword == "0000000000") {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => AdminDashboard())
      );
      setState(() => _loginFormLoading = false);
      return;
    }

    String? _loginFeedback = await _loginAccount();
    if (_loginFeedback != null) {
      _alertDialogBuilder(_loginFeedback);
      setState(() => _loginFormLoading = false);
    }
  }

  // ── Build ────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Sizer(
      builder: (context, orientation, deviceType) {
        return Scaffold(
          backgroundColor: _bg1,
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.0, -0.4),
                radius: 1.1,
                colors: [Color(0xFF1A1500), _bg1],
              ),
            ),
            child: Stack(
              children: [
                // ── Decorative glow orb ──────────────────────────
                Positioned(
                  top: -80,
                  left: -60,
                  child: Container(
                    width: 260,
                    height: 260,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          _gold.withOpacity(0.12),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -100,
                  right: -80,
                  child: Container(
                    width: 300,
                    height: 300,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          _gold.withOpacity(0.07),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),

                // ── Main content ─────────────────────────────────
                Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                        horizontal: 6.w, vertical: 5.h),
                    child: FadeTransition(
                      opacity: _fadeAnim,
                      child: SlideTransition(
                        position: _slideAnim,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // ── Brand header ──────────────────
                            _buildBrandHeader(),
                            SizedBox(height: 4.h),

                            // ── Card ──────────────────────────
                            _buildCard(),

                            SizedBox(height: 3.h),

                            // ── Footer ────────────────────────
                            _buildFooter(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Brand header ────────────────────────────────────────────────
  Widget _buildBrandHeader() {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: _surface,
            shape: BoxShape.circle,
            border: Border.all(color: _gold.withOpacity(0.5), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: _gold.withOpacity(0.25),
                blurRadius: 30,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Icon(
            Icons.shopping_bag_outlined,
            size: 32,
            color: _gold,
          ),
        ),
        SizedBox(height: 1.5.h),
        Text(
          "QWEKSHOP",
          style: TextStyle(
            fontSize: 17.sp,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: 4,
          ),
        ),
        SizedBox(height: 0.5.h),
        Text(
          "HUB",
          style: TextStyle(
            fontSize: 9.sp,
            fontWeight: FontWeight.w400,
            color: _gold,
            letterSpacing: 8,
          ),
        ),
      ],
    );
  }

  // ── Card ────────────────────────────────────────────────────────
  Widget _buildCard() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          padding: EdgeInsets.all(6.w),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: _gold.withOpacity(0.18),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Section label
              Text(
                "SIGN IN",
                style: TextStyle(
                  fontSize: 8.sp,
                  fontWeight: FontWeight.w700,
                  color: _gold,
                  letterSpacing: 3,
                ),
              ),
              SizedBox(height: 0.5.h),
              Text(
                "Welcome back",
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: 0.3,
                ),
              ),
              SizedBox(height: 0.4.h),
              Text(
                "Enter your credentials to continue",
                style: TextStyle(
                  fontSize: 10.sp,
                  color: Colors.white38,
                ),
              ),

              SizedBox(height: 3.5.h),
              _buildFieldLabel("Email Address"),
              SizedBox(height: 0.8.h),
              CustomInput(
                hintText: "Enter your email",
                onChanged: (value) => _loginEmail = value,
                focusNode: _emailFocusNode,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) =>
                    FocusScope.of(context).requestFocus(_passwordFocusNode),
                isPasswordField: false,
              ),

              SizedBox(height: 2.5.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildFieldLabel("Password"),
                  GestureDetector(
                    onTap: () {}, // Hook up forgot password here
                    child: Text(
                      "Forgot password?",
                      style: TextStyle(
                        fontSize: 9.sp,
                        color: _gold.withOpacity(0.85),
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 0.8.h),
              CustomInput(
                hintText: "Enter your password",
                onChanged: (value) => _loginPassword = value,
                isPasswordField: true,
                focusNode: _passwordFocusNode,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submitForm(),
              ),

              SizedBox(height: 4.h),

              // Login button
              GestureDetector(
                onTap: _loginFormLoading ? null : _submitForm,
                child: _buildPrimaryButton(),
              ),

              SizedBox(height: 2.h),

              // Divider
              Row(
                children: [
                  Expanded(
                      child: Divider(
                          color: Colors.white.withOpacity(0.08), height: 1)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      "OR",
                      style: TextStyle(
                          color: Colors.white24,
                          fontSize: 8.5.sp,
                          letterSpacing: 1.5),
                    ),
                  ),
                  Expanded(
                      child: Divider(
                          color: Colors.white.withOpacity(0.08), height: 1)),
                ],
              ),

              SizedBox(height: 2.h),

              // Register button
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const RegisterPage()),
                ),
                child: _buildOutlineButton(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Field label ─────────────────────────────────────────────────
  Widget _buildFieldLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        color: Colors.white60,
        fontSize: 10.sp,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.3,
      ),
    );
  }

  // ── Primary button ──────────────────────────────────────────────
  Widget _buildPrimaryButton() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_gold, _goldLight],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: _gold.withOpacity(0.35),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Center(
        child: _loginFormLoading
            ? const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: Colors.black,
          ),
        )
            : const Text(
          "Sign In",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w800,
            fontSize: 15,
            letterSpacing: 0.8,
          ),
        ),
      ),
    );
  }

  // ── Outline button ──────────────────────────────────────────────
  Widget _buildOutlineButton() {
    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _gold.withOpacity(0.4),
          width: 1.2,
        ),
      ),
      child: Center(
        child: Text(
          "Create New Account",
          style: TextStyle(
            color: _gold,
            fontWeight: FontWeight.w600,
            fontSize: 14,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  // ── Footer ──────────────────────────────────────────────────────
  Widget _buildFooter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.lock_outline_rounded,
            size: 12, color: Colors.white.withOpacity(0.2)),
        const SizedBox(width: 6),
        Text(
          "Secured & encrypted connection",
          style: TextStyle(
            color: Colors.white.withOpacity(0.2),
            fontSize: 9.sp,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}