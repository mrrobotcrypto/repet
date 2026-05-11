import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/providers/github_provider.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/services/background_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../onboarding/presentation/screens/onboarding_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _storage = StorageService();

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bağlantı açılamadı.')),
        );
      }
    }
  }

  Future<void> _handleChangeUser() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Kullanıcıyı Değiştir?'),
        content: const Text(
          'Mevcut pet verileriniz tamamen silinecek. Emin misiniz?',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İPTAL', style: TextStyle(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('EVET, SİL', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _storage.clearAll();
      ref.read(githubProvider.notifier).clearActivity();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const OnboardingScreen()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final username = _storage.getUsername() ?? 'Bilinmiyor';
    final weekendMode = _storage.isWeekendModeEnabled();
    final vacationActive = _storage.isVacationModeActive();
    final vacationUses = _storage.vacationDaysUsedThisMonth();
    final notifications = _storage.isNotificationsEnabled();
    final frequency = _storage.getCheckFrequency();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('AYARLAR'),
        backgroundColor: AppColors.background,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          // ── Bölüm 1: PROFİL ──
          _sectionHeader('PROFİL'),
          ListTile(
            title: Text(
              username,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: const Text('GitHub Kullanıcı Adı'),
            trailing: IconButton(
              icon: const Icon(Icons.open_in_new, color: AppColors.accent),
              onPressed: () => _launchUrl('https://github.com/$username'),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.person_remove_outlined, color: AppColors.error),
            title: const Text('Kullanıcıyı Değiştir', style: TextStyle(color: AppColors.error)),
            onTap: _handleChangeUser,
          ),

          const Divider(height: 32, color: Colors.white10),

          // ── Bölüm 2: KORUMA MODLARI ──
          _sectionHeader('KORUMA MODLARI'),
          SwitchListTile(
            value: weekendMode,
            onChanged: (val) async {
              await _storage.setWeekendMode(val);
              setState(() {});
            },
            title: const Text('Hafta Sonu Modu'),
            subtitle: const Text('Cumartesi ve Pazar ceza uygulanmaz'),
            activeColor: AppColors.primary,
          ),
          ListTile(
            title: const Text('Tatil Modu'),
            subtitle: Text(vacationActive 
              ? 'Aktif! Koruma devam ediyor.' 
              : 'Bu ay $vacationUses/2 kullanım hakkın kaldı'),
            trailing: vacationActive 
              ? ElevatedButton(
                  onPressed: () async {
                    await _storage.endVacation();
                    setState(() {});
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error.withOpacity(0.2),
                    foregroundColor: AppColors.error,
                    minimumSize: const Size(80, 36),
                  ),
                  child: const Text('BİTİR'),
                )
              : ElevatedButton(
                  onPressed: _storage.canStartVacation() ? () async {
                    await _storage.startVacation();
                    setState(() {});
                  } : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary.withOpacity(0.2),
                    foregroundColor: AppColors.primary,
                    minimumSize: const Size(80, 36),
                  ),
                  child: const Text('BAŞLAT'),
                ),
          ),

          const Divider(height: 32, color: Colors.white10),

          // ── Bölüm 3: BİLDİRİMLER ──
          _sectionHeader('BİLDİRİMLER'),
          SwitchListTile(
            value: notifications,
            onChanged: (val) async {
              await _storage.setNotificationsEnabled(val);
              setState(() {});
            },
            title: const Text('Bildirimler'),
            subtitle: const Text('Pet acıkınca uyar'),
            activeColor: AppColors.primary,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Kontrol Sıklığı', style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                const SizedBox(height: 12),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 3, label: Text('3s')),
                    ButtonSegment(value: 6, label: Text('6s')),
                    ButtonSegment(value: 12, label: Text('12s')),
                  ],
                  selected: {frequency},
                  onSelectionChanged: (Set<int> newSelection) async {
                    final hours = newSelection.first;
                    await _storage.setCheckFrequency(hours);
                    if (!kIsWeb) {
                      await BackgroundService.registerTask(hours);
                    }
                    setState(() {});
                  },
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: AppColors.primary.withOpacity(0.2),
                    selectedForegroundColor: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 32, color: Colors.white10),

          // ── Bölüm 4: HAKKINDA ──
          _sectionHeader('HAKKINDA'),
          const ListTile(
            title: Text('Versiyon'),
            trailing: Text('1.0.0', style: TextStyle(color: AppColors.textMuted)),
          ),
          ListTile(
            leading: const Icon(Icons.star_border, color: Colors.amber),
            title: const Text('GitHub\'da Yıldız Ver'),
            onTap: () => _launchUrl('https://github.com/'),
          ),
          ListTile(
            leading: const Icon(Icons.bug_report_outlined, color: AppColors.textMuted),
            title: const Text('Bug Bildir'),
            onTap: () => _launchUrl('https://github.com/'),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}
