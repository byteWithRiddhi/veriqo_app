import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:veriqo_app/screens/auth/sign_in_screen.dart';
import 'package:veriqo_app/screens/main_shell_screen.dart';
import 'package:veriqo_app/services/app_state.dart';
import 'package:veriqo_app/theme/app_colors.dart';
import 'package:veriqo_app/widgets/veriqo_logo.dart';

/// Branded Veriqo splash screen displaying the Veriqo logo, title, and tagline
/// while checking for an existing authenticated JWT session.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.autoNavigateDelay = const Duration(milliseconds: 1800),
  });

  final Duration autoNavigateDelay;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _bootstrap();
    });
  }

  Future<void> _bootstrap() async {
    final appState = VeriqoScope.of(context);
    if (appState.products.isEmpty && !appState.isLoading) {
      unawaited(appState.loadProducts());
    }

    final results = await Future.wait<dynamic>([
      appState.restoreSession(),
      Future<void>.delayed(widget.autoNavigateDelay),
    ]);

    if (!mounted || _navigated) return;
    final hasSession = results.first as bool;
    _navigateNext(authenticated: hasSession);
  }

  void _navigateNext({required bool authenticated}) {
    if (!mounted || _navigated) return;
    _navigated = true;

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
    );

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) =>
            authenticated ? const MainShellScreen() : const SignInScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.deepNavy,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          height: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Spacer(flex: 3),
                const Center(child: VeriqoLogo(size: 92, darkBackground: true)),
                const SizedBox(height: 22),
                const Text(
                  'Veriqo',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.pureWhite,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: 8),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'See beyond the stars. Shop with intelligence.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.softLavender,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.navySurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.tealPrimary.withValues(alpha: 0.45),
                    ),
                  ),
                  child: const Text(
                    'Aspect-Based Review Intelligence',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.tealLight,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(flex: 3),
                const Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.tealLight,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Checking session...',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.softLavender,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
