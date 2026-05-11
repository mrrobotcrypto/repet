import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/pet_model.dart';
import '../../../../core/providers/github_provider.dart';
import '../../../../core/providers/pet_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../widgets/health_bar.dart';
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

class _HomeContent extends ConsumerStatefulWidget {
  const _HomeContent();

  @override
  ConsumerState<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends ConsumerState<_HomeContent> {
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(githubProvider.notifier).checkActivity();
    });
    // Refresh UI every minute to update countdown
    _refreshTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    await ref.read(githubProvider.notifier).forceCheck();
  }

  @override
  Widget build(BuildContext context) {
    // ...
    final petState = ref.watch(petProvider);
    final githubState = ref.watch(githubProvider);

    if (petState.isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    final pet = petState.pet;
    if (pet == null) return const SizedBox.shrink();

    return Stack(
      children: [
        CitadelBackground(
          level: pet.architectureLevel,
          progress: pet.architectureProgress,
        ),
        SafeArea(
          child: RefreshIndicator(
            onRefresh: _onRefresh,
            color: AppColors.primary,
            backgroundColor: AppColors.surface,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Architecture Status (The Build Progress)
                  _buildArchitectureHeader(pet),
                  const SizedBox(height: 32),
                  
                  HealthBar(percentage: pet.healthPercentage),
                  const SizedBox(height: 40),
                  
                  // Central Bit Character
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.35,
                    child: PetDisplay(pet: pet),
                  ),
                  
                  const SizedBox(height: 24),
                  Text(
                    pet.moodDescription,
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w300,
                      color: AppColors.getHealthColor(pet.healthPercentage),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildInfoCard(githubState, pet),
                  const SizedBox(height: 32),
                  _buildActionButtons(githubState),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildArchitectureHeader(PetModel pet) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'CURRENT ARCHITECTURE',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 10, letterSpacing: 2),
                ),
                Text(
                  pet.architectureRank.toUpperCase(),
                  style: const TextStyle(color: AppColors.primary, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            GestureDetector(
              onTap: () => _showEvolutionGuide(context),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  pet.evolutionTitle,
                  style: const TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: pet.architectureProgress,
            backgroundColor: Colors.white.withValues(alpha: 0.05),
            color: AppColors.primary.withValues(alpha: 0.5),
            minHeight: 2,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(GitHubState githubState) {
    return Column(
      children: [
        ElevatedButton.icon(
          onPressed: (githubState.status == GitHubCheckStatus.loading || !githubState.canCheck)
              ? null 
              : _onRefresh,
          icon: githubState.status == GitHubCheckStatus.loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                )
              : const Icon(Icons.bolt),
          label: Text(_getButtonLabel(githubState)),
        ),
        if (githubState.status == GitHubCheckStatus.error)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              githubState.errorMessage ?? 'Hata oluştu',
              style: const TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ),
      ],
    );
  }

  String _getButtonLabel(GitHubState state) {
    if (state.status == GitHubCheckStatus.loading) return 'KONTROL EDİLİYOR...';
    if (!state.canCheck) {
      final remaining = state.timeUntilNextCheck;
      return '${remaining.inMinutes} dk sonra yenilenebilir';
    }
    return 'GITHUB\'I KONTROL ET';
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
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 24),
            _evolutionStep('0', 'LARVA', '0-7 Gün Streak', 'Yaşamın en temel birimi. Henüz sadece bir veri parçası.'),
            _evolutionStep('01', 'UYANIK', '7+ Gün Streak', 'Veri akışı hızlanıyor. Işık saçmaya başladı.'),
            _evolutionStep('1010', 'OLGUN', '30+ Gün Streak', 'Karmaşık bir byte yapısına dönüştü.'),
            _evolutionStep('∞', 'EFSANE', '90+ Gün Streak', 'Dijital evrenin sonsuz döngüsüne ulaştı.'),
            const SizedBox(height: 16),
            const Center(
              child: Text(
                'NOT: Ölüm durumunda Bit tekrar 0\'a döner.',
                style: TextStyle(color: AppColors.error, fontSize: 10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _evolutionStep(String bit, String title, String requirement, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
            ),
            child: Center(
              child: Text(
                bit,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const Spacer(),
                    Text(requirement, style: const TextStyle(color: AppColors.primary, fontSize: 11)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(desc, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(GitHubState githubState, dynamic pet) {
    final lastCommitStr = githubState.lastActivity?.lastCommitTimeAgo ?? 'Bilgi yok';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _infoItem('STREAK', '${pet.currentStreak} 🔥'),
          Container(width: 1, height: 40, color: Colors.white.withValues(alpha: 0.1)),
          _infoItem('SON COMMIT', lastCommitStr),
        ],
      ),
    );
  }

  Widget _infoItem(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 10, letterSpacing: 1),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
