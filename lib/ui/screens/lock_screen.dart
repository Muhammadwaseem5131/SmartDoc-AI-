import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../services/biometric_service.dart';
import 'home_screen.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  bool _authenticating = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _authenticate());
  }

  Future<void> _authenticate() async {
    setState(() {
      _authenticating = true;
      _failed = false;
    });

    final success = await BiometricService.instance.authenticate(
      reason: 'Authenticate to access SmartDoc AI',
    );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, a, __) => const HomeScreen(),
          transitionsBuilder: (_, a, __, child) =>
              FadeTransition(opacity: a, child: child),
          transitionDuration: const Duration(milliseconds: 400),
        ),
      );
    } else {
      setState(() {
        _authenticating = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0D1117), Color(0xFF161B22), Color(0xFF0D1117)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // App logo
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.primaryGradient,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.5),
                        blurRadius: 40,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: 44,
                  ),
                ).animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(
                      begin: 1.0,
                      end: 1.06,
                      duration: 1800.ms,
                      curve: Curves.easeInOut,
                    ),

                const SizedBox(height: 32),

                Text(
                  context.l10n.t('appName'),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.2),

                const SizedBox(height: 8),

                Text(
                  context.l10n.t('securedWithBiometrics'),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white54,
                      ),
                ).animate().fadeIn(duration: 600.ms, delay: 200.ms),

                const SizedBox(height: 56),

                // Lock icon / fingerprint prompt
                GestureDetector(
                  onTap: _authenticating ? null : _authenticate,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _failed
                          ? AppColors.error.withValues(alpha: 0.15)
                          : AppColors.primary.withValues(alpha: 0.15),
                      border: Border.all(
                        color: _failed ? AppColors.error : AppColors.primary,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      _authenticating
                          ? Icons.hourglass_top_rounded
                          : Icons.fingerprint_rounded,
                      color: _failed ? AppColors.error : AppColors.primary,
                      size: 40,
                    ),
                  ),
                )
                    .animate(
                      onPlay: (c) => _authenticating ? c.repeat() : c.forward(),
                    )
                    .rotate(
                      duration: 1500.ms,
                      begin: 0,
                      end: _authenticating ? 1 : 0,
                    ),

                const SizedBox(height: 24),

                Text(
                  _authenticating
                      ? context.l10n.t('verifying')
                      : _failed
                          ? context.l10n.t('authFailed')
                          : context.l10n.t('touchToAuthenticate'),
                  style: TextStyle(
                    color: _failed ? AppColors.error : Colors.white60,
                    fontSize: 14,
                  ),
                ).animate().fadeIn(duration: 400.ms),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
