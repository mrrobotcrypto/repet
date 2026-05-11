import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/pet_model.dart';
import '../../../../core/providers/github_provider.dart';
import '../../../../core/providers/pet_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../widgets/pet_display.dart';
import '../widgets/matrix_background.dart';

import 'package:repet/features/stats/presentation/screens/stats_screen.dart';
import 'package:repet/features/settings/presentation/screens/settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const _HomeContent(),
    const StatsScreen(),
    const SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _screens[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primary.withValues(alpha: 0.2),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.pets), label: 'Pet'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'İstatistik'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Ayarlar'),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// THE GAME SCREEN
// ─────────────────────────────────────────────

class _HomeContent extends ConsumerStatefulWidget {
  const _HomeContent();

  @override
  ConsumerState<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends ConsumerState<_HomeContent> with TickerProviderStateMixin {
  Timer? _refreshTimer;
  
  // Touch interaction
  final List<_FloatingHeart> _hearts = [];
  late AnimationController _tapBounceController;
  bool _isTapBouncing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(githubProvider.notifier).checkActivity();
    });
    _refreshTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
    
    _tapBounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _tapBounceController.reverse();
      }
      if (status == AnimationStatus.dismissed) {
        setState(() => _isTapBouncing = false);
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _tapBounceController.dispose();
    super.dispose();
  }

  void _onPetTapped(TapDownDetails details) {
    setState(() {
      _isTapBouncing = true;
      // Spawn hearts at tap location
      final random = math.Random();
      for (int i = 0; i < 3; i++) {
        _hearts.add(_FloatingHeart(
          x: details.localPosition.dx + random.nextDouble() * 40 - 20,
          y: details.localPosition.dy,
          emoji: ['💚', '✨', '💫', '🌟'][random.nextInt(4)],
          createdAt: DateTime.now(),
        ));
      }
    });
    _tapBounceController.forward(from: 0);
    
    // Clean old hearts
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _hearts.removeWhere((h) => 
            DateTime.now().difference(h.createdAt).inMilliseconds > 1500);
        });
      }
    });
  }

  Future<void> _onRefresh() async {
    await ref.read(githubProvider.notifier).forceCheck();
  }

  @override
  Widget build(BuildContext context) {
    final petState = ref.watch(petProvider);
    final githubState = ref.watch(githubProvider);
    final screenHeight = MediaQuery.of(context).size.height;

    if (petState.isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    final pet = petState.pet;
    if (pet == null) return const SizedBox.shrink();

    return Stack(
      children: [
        // Layer 1: Living habitat background
        CitadelBackground(
          level: pet.architectureLevel,
          progress: pet.architectureProgress,
        ),

        // Layer 2: Main content
        SafeArea(
          child: Column(
            children: [
              // ── Top HUD (minimal, game-style) ──
              _buildGameHUD(pet, githubState),
              
              // ── Pet Area (THE STAR — takes most of the screen) ──
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: _onPetTapped,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Fill the stack so it has a size
                      const SizedBox.expand(),
                      
                      // The creature (centered)
                      Center(
                        child: AnimatedBuilder(
                          animation: _tapBounceController,
                          builder: (context, child) {
                            double bounce = _isTapBouncing 
                                ? 1.0 + 0.08 * math.sin(_tapBounceController.value * math.pi)
                                : 1.0;
                            return Transform.scale(
                              scale: bounce,
                              child: SizedBox(
                                width: screenHeight * 0.35,
                                height: screenHeight * 0.35,
                                child: PetDisplay(pet: pet),
                              ),
                            );
                          },
                        ),
                      ),
                      
                      // Mood text (floating under pet)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 20,
                        child: Text(
                          pet.moodDescription,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w300,
                            color: AppColors.getHealthColor(pet.healthPercentage).withValues(alpha: 0.8),
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      
                      // Floating hearts from taps
                      ..._hearts.map((heart) {
                        final age = DateTime.now().difference(heart.createdAt).inMilliseconds;
                        final progress = (age / 1500).clamp(0.0, 1.0);
                        return Positioned(
                          left: heart.x - 12,
                          top: heart.y - (80 * progress),
                          child: IgnorePointer(
                            child: Opacity(
                              opacity: (1.0 - progress).clamp(0.0, 1.0),
                              child: Text(heart.emoji, style: const TextStyle(fontSize: 24)),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              
              // ── Bottom Action Bar ──
              _buildBottomBar(pet, githubState),
            ],
          ),
        ),
      ],
    );
  }

  // ── Game-Style HUD ──
  Widget _buildGameHUD(PetModel pet, GitHubState githubState) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        children: [
          // Row 1: Evolution badge + Streak + Architecture
          Row(
            children: [
              // Evolution badge
              GestureDetector(
                onTap: () => _showEvolutionGuide(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        pet.evolutionTitle,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.info_outline, size: 12, color: AppColors.primary),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              // Streak fire
              Text(
                '${pet.currentStreak}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const Text(' 🔥', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 16),
              // Total commits
              Text(
                '${pet.totalCommits}',
                style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
              ),
              const Text(' 📦', style: TextStyle(fontSize: 12)),
            ],
          ),
          const SizedBox(height: 8),
          // Row 2: Health bar (thin, game-style)
          _buildThinHealthBar(pet.healthPercentage),
          const SizedBox(height: 4),
          // Row 3: XP / Architecture progress
          _buildThinXPBar(pet),
        ],
      ),
    );
  }

  Widget _buildThinHealthBar(double percentage) {
    final color = AppColors.getHealthColor(percentage);
    return Row(
      children: [
        const Text('HP', style: TextStyle(fontSize: 9, color: AppColors.textMuted, fontWeight: FontWeight.bold)),
        const SizedBox(width: 6),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              height: 6,
              child: LinearProgressIndicator(
                value: percentage,
                backgroundColor: Colors.white.withValues(alpha: 0.05),
                color: color,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '${(percentage * 100).toInt()}',
          style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildThinXPBar(PetModel pet) {
    return Row(
      children: [
        const Text('XP', style: TextStyle(fontSize: 9, color: AppColors.textMuted, fontWeight: FontWeight.bold)),
        const SizedBox(width: 6),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              height: 4,
              child: LinearProgressIndicator(
                value: pet.architectureProgress,
                backgroundColor: Colors.white.withValues(alpha: 0.03),
                color: AppColors.accent.withValues(alpha: 0.5),
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          pet.architectureRank.split(' ').first.toUpperCase(),
          style: const TextStyle(fontSize: 9, color: AppColors.accent, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  // ── Bottom Bar ──
  Widget _buildBottomBar(PetModel pet, GitHubState githubState) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.5),
        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.03))),
      ),
      child: Row(
        children: [
          // Last commit info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('SON AKTİVİTE', style: TextStyle(fontSize: 9, color: AppColors.textMuted, letterSpacing: 1)),
                Text(
                  githubState.lastActivity?.lastCommitTimeAgo ?? 'Bilgi yok',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          // Check button
          SizedBox(
            height: 44,
            child: ElevatedButton.icon(
              onPressed: (githubState.status == GitHubCheckStatus.loading || !githubState.canCheck)
                  ? null
                  : _onRefresh,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: githubState.status == GitHubCheckStatus.loading
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                  : const Icon(Icons.bolt, size: 18),
              label: Text(
                _getButtonLabel(githubState),
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getButtonLabel(GitHubState state) {
    if (state.status == GitHubCheckStatus.loading) return 'KONTROL...';
    if (!state.canCheck) {
      final remaining = state.timeUntilNextCheck;
      return '${remaining.inMinutes} dk';
    }
    return 'SYNC';
  }

  void _showEvolutionGuide(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'EVRİM REHBERİ',
              style: TextStyle(color: AppColors.primary, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 2),
            ),
            const SizedBox(height: 24),
            _evoRow('👶', 'LARVA', '0-7 gün', 'Küçük blob. Gözleri var, kolları yok.'),
            _evoRow('🧒', 'UYANIK', '7+ gün', 'Kolları çıktı, el sallıyor.'),
            _evoRow('🧑', 'OLGUN', '30+ gün', 'Devre desenleri, cyan aura.'),
            _evoRow('👑', 'EFSANE', '90+ gün', 'Kanatlar, hale, altın parıltı.'),
            const SizedBox(height: 12),
            const Center(
              child: Text('Ölüm → Larva\'ya geri döner', style: TextStyle(color: AppColors.error, fontSize: 11)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _evoRow(String icon, String title, String req, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const Spacer(),
                    Text(req, style: const TextStyle(color: AppColors.primary, fontSize: 11)),
                  ],
                ),
                Text(desc, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Floating Heart Model ──
class _FloatingHeart {
  final double x;
  final double y;
  final String emoji;
  final DateTime createdAt;
  _FloatingHeart({required this.x, required this.y, required this.emoji, required this.createdAt});
}
