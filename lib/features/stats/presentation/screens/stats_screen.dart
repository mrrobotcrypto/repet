import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/pet_provider.dart';
import '../../../../core/theme/app_colors.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final petState = ref.watch(petProvider);
    final pet = petState.pet;

    if (pet == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Text('Henüz veri yok, commit atmaya başla!'),
        ),
      );
    }

    // Calculations
    final petAge = DateTime.now().toUtc().difference(pet.createdAt).inDays;
    final activeDays = petAge - pet.inactiveDays; // Basic estimation

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('REPET STATS'),
        backgroundColor: AppColors.background,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Summary Grid (2x2) ──
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.5,
              children: [
                _buildStatCard('EN UZUN STREAK', '${pet.longestStreak} 🔥'),
                _buildStatCard('TOPLAM COMMIT', '${pet.totalCommits}'),
                _buildStatCard('AKTİF GÜN', '$activeDays'),
                _buildStatCard('PET YAŞI', '$petAge GÜN'),
              ],
            ),

            const SizedBox(height: 32),

            // ── Activity Graph ──
            const Text(
              'SON 7 GÜN AKTİVİTESİ',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 16),
            _buildActivityChart(),

            const SizedBox(height: 32),

            // ── Pet History ──
            const Text(
              'PET GEÇMİŞİ',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 16),
            _buildHistoryCard(pet),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 10),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityChart() {
    // Simulated data for 7 days (logic will be expanded later with actual history)
    final activity = [true, true, false, true, true, false, true]; // Today is last
    final days = ['Pz', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pa'];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(7, (index) {
          final isActive = activity[index];
          final isToday = index == 6;

          return Column(
            children: [
              Container(
                width: 30,
                height: isActive ? 60 : 15,
                decoration: BoxDecoration(
                  color: isActive 
                      ? AppColors.primary.withOpacity(isToday ? 1.0 : 0.6)
                      : Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: isToday ? Border.all(color: Colors.white, width: 1) : null,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                days[index],
                style: TextStyle(
                  color: isToday ? AppColors.textPrimary : AppColors.textMuted,
                  fontSize: 10,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildHistoryCard(dynamic pet) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _historyItem(Icons.heart_broken, 'Ölüm Sayısı', '${pet.reviveCount}'),
          const Divider(color: Colors.white10, height: 24),
          _historyItem(Icons.auto_awesome, 'Diriltilme', '${pet.reviveCount}'),
          const Divider(color: Colors.white10, height: 24),
          _historyItem(Icons.timer, 'En Uzun Hayatta Kalma', '${pet.longestStreak} Gün'),
        ],
      ),
    );
  }

  Widget _historyItem(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: AppColors.textSecondary, size: 20),
        const SizedBox(width: 12),
        Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
