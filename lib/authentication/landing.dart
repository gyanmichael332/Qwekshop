import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:finalplugifystoreshub/pages/admin/admin.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../pages/admin/admin.dart';
import '../pages/homepage/homepage.dart';
import 'login.dart';

class LandingPage extends StatelessWidget {
  final Future<FirebaseApp> _initialization = Firebase.initializeApp();

  LandingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<FirebaseApp>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _ErrorScreen(
            icon: Icons.cloud_off_rounded,
            title: 'Connection Failed',
            message: 'Unable to initialize Firebase.\nPlease check your internet connection and try again.',
            technicalDetail: snapshot.error.toString(),
          );
        }

        if (snapshot.connectionState == ConnectionState.done) {
          return _AuthGate();
        }

        return const _SplashScreen(message: 'Initializing App...');
      },
    );
  }
}

// ─────────────────────────────────────────────
// 🔐 AUTH STATE GATE
// ─────────────────────────────────────────────
class _AuthGate extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.hasError) {
          return _ErrorScreen(
            icon: Icons.lock_outline_rounded,
            title: 'Authentication Error',
            message: 'Something went wrong while verifying your session.',
            technicalDetail: authSnapshot.error.toString(),
          );
        }

        if (authSnapshot.connectionState == ConnectionState.active) {
          final user = authSnapshot.data;

          if (user == null) return LoginPage();

          return _RoleRouter(user: user);
        }

        return const _SplashScreen(message: 'Checking authentication...');
      },
    );
  }
}

// ─────────────────────────────────────────────
// 🧭 ROLE-BASED ROUTER
// ─────────────────────────────────────────────
class _RoleRouter extends StatelessWidget {
  final User user;

  const _RoleRouter({required this.user});

  Future<String?> _fetchUserRole() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (!doc.exists) return null;

      final data = doc.data() as Map<String, dynamic>?;
      return data?['role'] as String?;
    } catch (e) {
      debugPrint('Error fetching user role: $e');
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _fetchUserRole(),
      builder: (context, roleSnapshot) {
        // ── Loading ──────────────────────────────
        if (roleSnapshot.connectionState == ConnectionState.waiting) {
          return const _SplashScreen(message: 'Loading your profile...');
        }

        // ── Error ────────────────────────────────
        if (roleSnapshot.hasError) {
          return _ErrorScreen(
            icon: Icons.warning_amber_rounded,
            title: 'Profile Error',
            message: 'Unable to load your profile. Please try signing in again.',
            technicalDetail: roleSnapshot.error.toString(),
            action: _SignOutButton(),
          );
        }

        final role = roleSnapshot.data;

        // ── No Firestore Record ──────────────────
        if (role == null) {
          return _ErrorScreen(
            icon: Icons.person_off_outlined,
            title: 'Account Not Found',
            message: 'Your account record could not be located.\nPlease contact support.',
            action: _SignOutButton(),
          );
        }

        // ── Role Routing ─────────────────────────
        switch (role) {
          case 'buyer':
            return Homepage();
          case 'admin':
            return AdminDashboard();
          default:
            return _ErrorScreen(
              icon: Icons.block_rounded,
              title: 'Access Denied',
              message: 'Your account has an unrecognized role: "$role".\nPlease contact support.',
              action: _SignOutButton(),
            );
        }
      },
    );
  }
}

// ─────────────────────────────────────────────
// 💫 SPLASH / LOADING SCREEN
// ─────────────────────────────────────────────
class _SplashScreen extends StatelessWidget {
  final String message;

  const _SplashScreen({required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // App Logo / Icon placeholder
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                Icons.storefront_rounded,
                size: 48,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 32),
            const SizedBox(
              width: 36,
              height: 36,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(height: 20),
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// ⚠️ ERROR SCREEN
// ─────────────────────────────────────────────
class _ErrorScreen extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? technicalDetail;
  final Widget? action;

  const _ErrorScreen({
    required this.icon,
    required this.title,
    required this.message,
    this.technicalDetail,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(icon, size: 40, color: theme.colorScheme.error),
                ),
                const SizedBox(height: 24),
                Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),

                // Technical detail (collapsed, for debugging)
                if (technicalDetail != null) ...[
                  const SizedBox(height: 20),
                  _TechnicalDetailTile(detail: technicalDetail!),
                ],

                if (action != null) ...[
                  const SizedBox(height: 28),
                  action!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// 🔍 COLLAPSIBLE TECHNICAL DETAIL
// ─────────────────────────────────────────────
class _TechnicalDetailTile extends StatefulWidget {
  final String detail;

  const _TechnicalDetailTile({required this.detail});

  @override
  State<_TechnicalDetailTile> createState() => _TechnicalDetailTileState();
}

class _TechnicalDetailTileState extends State<_TechnicalDetailTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Text(
                  'Technical Details',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Icon(
                  _expanded ? Icons.expand_less : Icons.expand_more,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
            if (_expanded) ...[
              const SizedBox(height: 8),
              Text(
                widget.detail,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// 🚪 SIGN OUT BUTTON
// ─────────────────────────────────────────────
class _SignOutButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: () async {
        await FirebaseAuth.instance.signOut();
      },
      icon: const Icon(Icons.logout_rounded, size: 18),
      label: const Text('Sign Out'),
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}