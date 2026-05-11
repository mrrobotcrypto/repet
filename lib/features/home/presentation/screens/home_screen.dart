import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/github_provider.dart';
import '../../../../core/providers/pet_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../widgets/health_bar.dart';
import '../widgets/pet_display.dart';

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
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(githubProvider.notifier).checkActivity();
    });
  }

  Future<void> _onRefresh() async {
    await ref.read(githubProvider.notifier).forceCheck();
  }

  @override
  Widget build(BuildContext context) {
    final petState = ref.watch(petProvider);
    final githubState = ref.watch(githubProvider);

    if (petState.isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    final pet = petState.pet;
    if (pet == null) return const SizedBox.shrink();

    return SafeArea(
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
              HealthBar(percentage: pet.healthPercentage),
              const SizedBox(height: 60),
              SizedBox(
                height: MediaQuery.of(context).size.height * 0.35,
                child: PetDisplay(
                  state: pet.state,
                  healthPercentage: pet.healthPercentage,
                ),
              ),
              const SizedBox(height: 32),
              Text(
                pet.moodDescription,
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  fontSize: 24,
                  color: AppColors.getHealthColor(pet.healthPercentage),
                ),
              ),
              const SizedBox(height: 8),
              _buildInfoCard(githubState, pet),
              const SizedBox(height: 40),
              ElevatedButton.icon(
                onPressed: githubState.status == GitHubCheckStatus.loading 
                    ? null 
                    : _onRefresh,
                icon: githubState.status == GitHubCheckStatus.loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                      )
                    : const Icon(Icons.refresh),
                label: Text(githubState.status == GitHubCheckStatus.loading 
                    ? 'KONTROL EDİLİYOR...' 
                    : 'GITHUB\'I KONTROL ET'),
              ),
              if (githubState.status == GitHubCheckStatus.error)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    githubState.errorMessage ?? 'Hata oluştu',
                    style: const TextStyle(color: AppColors.error, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 20),
            ],
          ),
        ),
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
