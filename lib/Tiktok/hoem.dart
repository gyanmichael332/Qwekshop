import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// =======================================================================
/// TikTok-style Login Flow
/// -----------------------------------------------------------------------
/// Two screens:
///   1. LoginOptionsScreen  -> the picker list ("Use phone / email / username",
///      Facebook, Google, Apple, etc.)
///   2. PhoneEmailLoginScreen -> the tabbed phone/email/username entry screen
///      with country code picker + continue button.
///
/// Note: social icons here are generic Material icons in brand-ish colors,
/// not the actual trademarked logos. Swap in your own asset icons
/// (e.g. from a package like `font_awesome_flutter`) if you have rights
/// to use them.
/// =======================================================================

class LoginOptionsScreen extends StatelessWidget {
  const LoginOptionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 12),
              const Text(
                'Log in to your account',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 32),
              _LoginOptionTile(
                icon: Icons.person_outline,
                label: 'Use phone / email / username',
                iconColor: Colors.black87,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const PhoneEmailLoginScreen(),
                    ),
                  );
                },
              ),
              const _OptionDivider(),
              _LoginOptionTile(
                icon: Icons.facebook,
                label: 'Continue with Facebook',
                iconColor: const Color(0xFF1877F2),
                onTap: () {},
              ),
              const _OptionDivider(),
              _LoginOptionTile(
                icon: Icons.g_mobiledata,
                label: 'Continue with Google',
                iconColor: Colors.redAccent,
                onTap: () {},
              ),
              const _OptionDivider(),
              _LoginOptionTile(
                icon: Icons.apple,
                label: 'Continue with Apple',
                iconColor: Colors.black,
                onTap: () {},
              ),
              const _OptionDivider(),
              _LoginOptionTile(
                icon: Icons.alternate_email,
                label: 'Continue with Twitter',
                iconColor: const Color(0xFF1DA1F2),
                onTap: () {},
              ),
              const SizedBox(height: 40),
              RichText(
                textAlign: TextAlign.center,
                text: const TextSpan(
                  style: TextStyle(color: Colors.black54, fontSize: 13),
                  children: [
                    TextSpan(text: "Don't have an account? "),
                    TextSpan(
                      text: 'Sign up',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoginOptionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;
  final VoidCallback onTap;

  const _LoginOptionTile({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE0E0E0)),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            const SizedBox(width: 16),
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(width: 16),
            Text(
              label,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Colors.black,
              ),
            ),
            const Spacer(),
            const Icon(Icons.chevron_right, color: Colors.black38, size: 20),
            const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }
}

class _OptionDivider extends StatelessWidget {
  const _OptionDivider();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(height: 12);
  }
}

/// =======================================================================
/// Phone / Email / Username entry screen with tab switcher
/// =======================================================================

enum _LoginTab { phone, emailUsername }

class PhoneEmailLoginScreen extends StatefulWidget {
  const PhoneEmailLoginScreen({super.key});

  @override
  State<PhoneEmailLoginScreen> createState() => _PhoneEmailLoginScreenState();
}

class _PhoneEmailLoginScreenState extends State<PhoneEmailLoginScreen> {
  _LoginTab _tab = _LoginTab.phone;

  final _phoneController = TextEditingController();
  final _emailUsernameController = TextEditingController();
  final _passwordController = TextEditingController();

  String _countryCode = '+233'; // Default: Ghana
  String _countryFlag = '🇬🇭';
  bool _obscurePassword = true;

  @override
  void dispose() {
    _phoneController.dispose();
    _emailUsernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool get _canContinue {
    if (_tab == _LoginTab.phone) {
      return _phoneController.text.trim().length >= 6;
    }
    return _emailUsernameController.text.trim().isNotEmpty &&
        _passwordController.text.trim().length >= 6;
  }

  void _showCountryPicker() {
    // Minimal placeholder picker — swap for a package like
    // `country_code_picker` for a full country list.
    const countries = [
      {'name': 'Ghana', 'code': '+233', 'flag': '🇬🇭'},
      {'name': 'Nigeria', 'code': '+234', 'flag': '🇳🇬'},
      {'name': 'United States', 'code': '+1', 'flag': '🇺🇸'},
      {'name': 'United Kingdom', 'code': '+44', 'flag': '🇬🇧'},
    ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: countries.map((c) {
              return ListTile(
                leading: Text(c['flag']!, style: const TextStyle(fontSize: 22)),
                title: Text(c['name']!),
                trailing: Text(c['code']!),
                onTap: () {
                  setState(() {
                    _countryCode = c['code']!;
                    _countryFlag = c['flag']!;
                  });
                  Navigator.pop(context);
                },
              );
            }).toList(),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                const Text(
                  'Log in',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 24),
                _TabSwitcher(
                  selected: _tab,
                  onChanged: (tab) => setState(() => _tab = tab),
                ),
                const SizedBox(height: 24),
                if (_tab == _LoginTab.phone) _buildPhoneField(),
                if (_tab == _LoginTab.emailUsername) _buildEmailUsernameField(),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _canContinue ? () {} : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                      _canContinue ? Colors.black : const Color(0xFFE0E0E0),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFFE0E0E0),
                      disabledForegroundColor: Colors.black38,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Next',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: TextButton(
                    onPressed: () {},
                    child: const Text(
                      'Forgot password?',
                      style: TextStyle(color: Colors.black54, fontSize: 14),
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

  Widget _buildPhoneField() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE0E0E0))),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: _showCountryPicker,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Text(_countryFlag, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 6),
                  Text(
                    _countryCode,
                    style: const TextStyle(fontSize: 15, color: Colors.black87),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_drop_down, color: Colors.black54),
                ],
              ),
            ),
          ),
          Container(
            height: 20,
            width: 1,
            color: const Color(0xFFE0E0E0),
            margin: const EdgeInsets.symmetric(horizontal: 8),
          ),
          Expanded(
            child: TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Phone number',
                hintStyle: TextStyle(color: Colors.black38),
                border: InputBorder.none,
              ),
              style: const TextStyle(fontSize: 15, color: Colors.black),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmailUsernameField() {
    return Column(
      children: [
        Container(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFFE0E0E0))),
          ),
          child: TextField(
            controller: _emailUsernameController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Email or username',
              hintStyle: TextStyle(color: Colors.black38),
              border: InputBorder.none,
            ),
            style: const TextStyle(fontSize: 15, color: Colors.black),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFFE0E0E0))),
          ),
          child: TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Password',
              hintStyle: const TextStyle(color: Colors.black38),
              border: InputBorder.none,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: Colors.black38,
                  size: 20,
                ),
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
              ),
            ),
            style: const TextStyle(fontSize: 15, color: Colors.black),
          ),
        ),
      ],
    );
  }
}

class _TabSwitcher extends StatelessWidget {
  final _LoginTab selected;
  final ValueChanged<_LoginTab> onChanged;

  const _TabSwitcher({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _TabItem(
          label: 'Phone',
          isSelected: selected == _LoginTab.phone,
          onTap: () => onChanged(_LoginTab.phone),
        ),
        const SizedBox(width: 24),
        _TabItem(
          label: 'Email / Username',
          isSelected: selected == _LoginTab.emailUsername,
          onTap: () => onChanged(_LoginTab.emailUsername),
        ),
      ],
    );
  }
}

class _TabItem extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabItem({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? Colors.black : Colors.black38,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            height: 2,
            width: label.length * 7.5,
            color: isSelected ? Colors.black : Colors.transparent,
          ),
        ],
      ),
    );
  }
}