import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:repet/core/providers/github_provider.dart';
import 'package:repet/core/providers/pet_provider.dart';
import 'package:repet/core/services/storage_service.dart';
import 'package:repet/core/services/background_service.dart';
import 'package:repet/core/theme/app_colors.dart';
import 'package:repet/features/home/presentation/screens/home_screen.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with TickerProviderStateMixin {
  final TextEditingController _usernameController = TextEditingController();
  bool _isChecking = false;

  late AnimationController _pulseController;
  late AnimationController _floatController;
  late AnimationController _particleController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _pulseController.dispose();
    _floatController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  Future<void> _handleStart() async {
    final username = _usernameController.text.trim();
    if (username.isEmpty) {
      _showError('GitHub kullanıcı adını gir.');
      return;
    }

    setState(() => _isChecking = true);

    try {
      final isValid =
          await ref.read(githubProvider.notifier).validateUsername(username);

      if (isValid) {
        final storage = StorageService();
        await storage.saveUsername(username);
        await ref.read(petProvider.notifier).createPet(name: 'Bit');
        await storage.setOnboardingDone();

        if (!kIsWeb) {
          await BackgroundService.registerTask(6);
        }

        if (mounted) _navigateToHome();
      } else {
        _showError('Kullanıcı bulunamadı.');
      }
    } catch (e) {
      _showError('Hata: $e');
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  void _navigateToHome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Animated background particles
          AnimatedBuilder(
            animation: _particleController,
            builder: (context, _) => CustomPaint(
              painter: _IntroParticlesPainter(_particleController.value),
              size: Size.infinite,
            ),
          ),

          // Main content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  const Spacer(flex: 2),

                  // ── The Creature Preview (animated, alive) ──
                  AnimatedBuilder(
                    animation: Listenable.merge([_pulseController, _floatController]),
                    builder: (context, _) {
                      return Transform.translate(
                        offset: Offset(0, -10 * math.sin(_floatController.value * math.pi)),
                        child: _buildCreaturePreview(),
                      );
                    },
                  ),

                  const SizedBox(height: 40),

                  // ── Title ──
                  ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(
                      colors: [AppColors.primary, AppColors.accent],
                    ).createShader(bounds),
                    child: const Text(
                      'R E P E T',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 12,
                        color: Colors.white,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Kodların onun nefesi olacak.',
                    style: TextStyle(
                      color: AppColors.textSecondary.withValues(alpha: 0.7),
                      fontSize: 14,
                      letterSpacing: 1,
                    ),
                  ),

                  const Spacer(flex: 2),

                  // ── Username Input ──
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                      color: AppColors.surface,
                    ),
                    child: TextField(
                      controller: _usernameController,
                      decoration: const InputDecoration(
                        hintText: 'github kullanıcı adın',
                        hintStyle: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 14,
                          letterSpacing: 1,
                        ),
                        prefixIcon: Icon(Icons.alternate_email, size: 18, color: AppColors.primary),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      ),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 16,
                        letterSpacing: 2,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Start Button ──
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _isChecking ? null : _handleStart,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: _isChecking
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.black,
                              ),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'YAŞAMI BAŞLAT',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 3,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Icon(Icons.arrow_forward, size: 18),
                              ],
                            ),
                    ),
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── The Living Creature Preview ──
  Widget _buildCreaturePreview() {
    double glowIntensity = 0.1 + 0.1 * _pulseController.value;
    double breathScale = 1.0 + 0.04 * math.sin(_pulseController.value * math.pi);

    return SizedBox(
      width: 200,
      height: 200,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Aura
          Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: glowIntensity),
                  blurRadius: 60,
                  spreadRadius: 20,
                ),
              ],
            ),
          ),
          // Body
          Transform.scale(
            scale: breathScale,
            child: CustomPaint(
              painter: _LarvaPreviewPainter(
                pulseValue: _pulseController.value,
                floatValue: _floatController.value,
              ),
              size: const Size(120, 120),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Larva Preview Painter (Onboarding character)
// ─────────────────────────────────────────────

class _LarvaPreviewPainter extends CustomPainter {
  final double pulseValue;
  final double floatValue;

  _LarvaPreviewPainter({required this.pulseValue, required this.floatValue});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Body
    final bodyPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.4),
        colors: [
          const Color(0xFF00FF41).withValues(alpha: 0.9),
          const Color(0xFF00FF41).withValues(alpha: 0.3),
          const Color(0xFF00FF41).withValues(alpha: 0.1),
        ],
        stops: const [0.0, 0.6, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: 50));

    canvas.drawCircle(center, 48, bodyPaint);

    // Edge glow
    final edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFF00FF41).withValues(alpha: 0.3 + 0.2 * pulseValue);
    canvas.drawCircle(center, 48, edgePaint);

    // Highlight
    final hlPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawOval(
      Rect.fromCenter(center: center + const Offset(-12, -16), width: 18, height: 10),
      hlPaint,
    );

    // Eyes
    double eyeY = center.dy - 6;
    double eyeOpen = 12;

    // Blink every ~3 seconds based on floatValue
    double blinkCycle = (floatValue * 4) % 1.0;
    if (blinkCycle > 0.95) {
      eyeOpen = 12 * (1.0 - ((blinkCycle - 0.95) / 0.05));
    }

    final eyeWhite = Paint()..color = Colors.white.withValues(alpha: 0.95);

    // Left eye
    canvas.drawOval(
      Rect.fromCenter(center: Offset(center.dx - 12, eyeY), width: 13, height: eyeOpen.clamp(1, 13)),
      eyeWhite,
    );
    // Right eye
    canvas.drawOval(
      Rect.fromCenter(center: Offset(center.dx + 12, eyeY), width: 13, height: eyeOpen.clamp(1, 13)),
      eyeWhite,
    );

    // Pupils
    if (eyeOpen > 4) {
      final pupilPaint = Paint()..color = const Color(0xFF111111);
      double px = 1.5 * math.sin(floatValue * math.pi * 2);
      canvas.drawCircle(Offset(center.dx - 12 + px, eyeY), 3, pupilPaint);
      canvas.drawCircle(Offset(center.dx + 12 + px, eyeY), 3, pupilPaint);

      // Sparkle
      final sparkle = Paint()..color = Colors.white.withValues(alpha: 0.8);
      canvas.drawCircle(Offset(center.dx - 13 + px, eyeY - 2), 1.2, sparkle);
      canvas.drawCircle(Offset(center.dx + 11 + px, eyeY - 2), 1.2, sparkle);
    }

    // Mouth - curious "o"
    final mouthPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(center.dx, center.dy + 12), width: 8, height: 6),
      mouthPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ─────────────────────────────────────────────
// Background Particles
// ─────────────────────────────────────────────

class _IntroParticlesPainter extends CustomPainter {
  final double time;
  _IntroParticlesPainter(this.time);

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42);

    for (int i = 0; i < 30; i++) {
      double baseX = random.nextDouble() * size.width;
      double baseY = random.nextDouble() * size.height;
      double speed = 0.3 + random.nextDouble() * 0.7;
      double particleSize = 1 + random.nextDouble() * 2;

      double y = (baseY + time * speed * size.height) % size.height;
      double opacity = 0.05 + 0.1 * math.sin(time * math.pi * 2 + i);

      canvas.drawCircle(
        Offset(baseX, y),
        particleSize,
        Paint()..color = AppColors.primary.withValues(alpha: opacity.clamp(0.02, 0.15)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
