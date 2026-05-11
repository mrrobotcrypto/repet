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

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final TextEditingController _usernameController = TextEditingController();
  bool _isChecking = false;

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _handleStart() async {
    final username = _usernameController.text.trim();
    if (username.isEmpty) {
      _showError('Lütfen GitHub kullanıcı adını gir.');
      return;
    }

    setState(() => _isChecking = true);

    try {
      final isValid = await ref.read(githubProvider.notifier).validateUsername(username);
      
      if (isValid) {
        // 1. Save Username (Fixed method name: saveUsername)
        final storage = StorageService();
        await storage.saveUsername(username);
        
        // 2. Create Initial Bit (Pet)
        await ref.read(petProvider.notifier).createPet(name: 'Bit');
        
        // 3. Mark Onboarding Done
        await storage.setOnboardingDone();

        // 4. Register Background Task (Mobile only)
        if (!kIsWeb) {
          await BackgroundService.registerTask(6); 
        }

        // 5. Navigate
        if (mounted) _navigateToHome();
      } else {
        _showError('GitHub kullanıcısı bulunamadı.');
      }
    } catch (e) {
      _showError('Bir hata oluştu: $e');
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
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              
              // Bit Larva (0) - The Birth of a Character
              _buildBitLarva(),
              
              const SizedBox(height: 48),
              
              Text(
                'BİR DİJİTAL VARLIK DOĞUYOR',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  fontSize: 22,
                  letterSpacing: 4,
                  fontWeight: FontWeight.w300,
                ),
                textAlign: TextAlign.center,
              ),
              
              const SizedBox(height: 16),
              
              const Text(
                'Senin kodların onun nefesi olacak.\nCommit attıkça 0\'dan 1\'e evrilecek.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 15,
                  height: 1.6,
                  letterSpacing: 0.5,
                ),
                textAlign: TextAlign.center,
              ),
              
              const Spacer(),
              
              // Input Area
              TextField(
                controller: _usernameController,
                decoration: InputDecoration(
                  hintText: 'GITHUB KULLANICI ADIN',
                  prefixIcon: const Icon(Icons.alternate_email, size: 20),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.white10),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.primary),
                  ),
                ),
                style: const TextStyle(fontFamily: 'monospace', letterSpacing: 2),
                textAlign: TextAlign.center,
              ),
              
              const SizedBox(height: 24),
              
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isChecking ? null : _handleStart,
                  child: _isChecking
                      ? const CircularProgressIndicator(color: Colors.black)
                      : const Text('YAŞAMI BAŞLAT'),
                ),
              ),
              
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBitLarva() {
    return Container(
      width: 140,
      height: 140,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.1),
            blurRadius: 60,
            spreadRadius: 10,
          ),
        ],
      ),
      child: const Center(
        child: Text(
          '0',
          style: TextStyle(
            fontSize: 100,
            fontWeight: FontWeight.w900,
            color: AppColors.primary,
            fontFamily: 'monospace',
            shadows: [
              Shadow(color: AppColors.primary, blurRadius: 20),
            ],
          ),
        ),
      ),
    );
  }
}
