import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/admin_dashboard_viewmodel.dart';
import '../../viewmodels/administrators_viewmodel.dart';
import '../../viewmodels/leads_viewmodel.dart';
import '../auth/login_screen.dart';
import '../dashboard/admin_dashboard_screen.dart';
import '../dashboard/administrator_dashboard_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _logoFade;
  late Animation<double> _logoScale;
  late Animation<double> _textFade;
  late Animation<Offset> _textSlide;
  String _statusLabel = "BUSINESS & PARTNER PORTAL";

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    // 1. Logo Animation: Scale up with subtle settle
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.45, curve: Curves.easeIn)),
    );

    _logoScale = TweenSequence([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.85, end: 1.0).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.02).chain(CurveTween(curve: Curves.easeInOutSine)),
        weight: 50,
      ),
    ]).animate(_controller);

    // 2. Subtitle & Progress: Fade & slide in
    _textFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.35, 0.75, curve: Curves.easeIn)),
    );

    _textSlide = Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.35, 0.80, curve: Curves.fastOutSlowIn)),
    );

    _controller.forward();
    _startFlow();
  }

  void _startFlow() async {
    final startTime = DateTime.now();

    final authVM = context.read<AuthViewModel>();
    final dashVM = context.read<AdminDashboardViewModel>();
    final adminVM = context.read<AdministratorsViewModel>();
    final leadsVM = context.read<LeadsViewModel>();

    // 1. Verify user session & token validation
    try {
      await authVM.init().timeout(const Duration(seconds: 5));
    } catch (e) {
      debugPrint("[SPLASH_PRELOAD] Auth check exception/timeout: $e");
    }

    if (!mounted) return;

    // 2. Execute parallel background preloading if user is logged in
    if (authVM.isLoggedIn) {
      if (mounted) {
        setState(() {
          _statusLabel = "PRELOADING DASHBOARD & DATA...";
        });
      }

      try {
        final List<Future> startupTasks = [
          dashVM.fetchDashboardStats(),
          adminVM.fetchMetaOptions(),
          adminVM.fetchRoles(),
        ];

        if (authVM.isAdministrator) {
          startupTasks.add(leadsVM.fetchLeads());
        }

        // Parallel background preloading with a 6-second safety timeout
        await Future.wait(startupTasks).timeout(const Duration(seconds: 6));
      } catch (e) {
        debugPrint("[SPLASH_PRELOAD] Preloading data exception/timeout: $e");
      }
    }

    if (!mounted) return;

    // 3. Ensure smooth minimum duration so splash animation completes cleanly
    final elapsed = DateTime.now().difference(startTime);
    const minSplashDuration = Duration(milliseconds: 1200);
    if (elapsed < minSplashDuration) {
      await Future.delayed(minSplashDuration - elapsed);
    }

    if (!mounted) return;

    // 4. Navigate smoothly to main home screen
    Widget targetScreen;
    if (authVM.isLoggedIn) {
      if (authVM.isSuperAdmin) {
        targetScreen = const AdminDashboardScreen();
      } else {
        targetScreen = const AdministratorDashboardScreen();
      }
    } else {
      targetScreen = const LoginScreen();
    }

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, anim, secondAnim) => targetScreen,
        transitionsBuilder: (context, anim, secondAnim, child) {
          return FadeTransition(opacity: anim, child: child);
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ));

    return Scaffold(
      backgroundColor: const Color(0xFFFCFDFF),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFCFDFF),
              Color(0xFFEEF3F9),
            ],
          ),
        ),
        child: Stack(
          children: [
            // Top Right Glow Accent
            Positioned(
              top: -100,
              right: -100,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.primary.withValues(alpha: 0.08),
                      AppColors.primary.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            // Bottom Left Glow Accent
            Positioned(
              bottom: -120,
              left: -120,
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.accent.withValues(alpha: 0.06),
                      AppColors.accent.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),

            // Center Logo & Progress
            Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // High-res crisp Logo
                      Transform.scale(
                        scale: _logoScale.value,
                        child: Opacity(
                          opacity: _logoFade.value,
                          child: Image.asset(
                            'assets/images/app_logo.png',
                            width: 250,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.high,
                          ),
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Text & Progress Indicator
                      Opacity(
                        opacity: _textFade.value,
                        child: SlideTransition(
                          position: _textSlide,
                          child: Column(
                            children: [
                              // Smooth Progress Line
                              Container(
                                width: 90,
                                height: 3.5,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Container(
                                    width: 90 * _controller.value,
                                    height: 3.5,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [AppColors.primary, AppColors.accent],
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                _statusLabel,
                                style: GoogleFonts.poppins(
                                  color: AppColors.primary.withValues(alpha: 0.75),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 3.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

            // Bottom Brand Tagline
            Positioned(
              bottom: 28,
              left: 0,
              right: 0,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Opacity(
                    opacity: _textFade.value,
                    child: Text(
                      "Find My Carz • Enterprise Platform",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        color: Colors.grey.shade500,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.8,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
