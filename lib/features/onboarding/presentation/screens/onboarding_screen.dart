import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/github_provider.dart';
import '../../../../core/providers/pet_provider.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/services/background_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../home/presentation/screens/home_screen.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final TextEditingController _usernameController = TextEditingController();
  bool _isInputEmpty = true;
  String? _localError;
  bool _isValidating = false;

  @override
  void initState() {
    super.initState();
    _usernameController.addListener(_onTextChanged);
    
    // Check if already done (Splash logic)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (StorageService().isOnboardingDone()) {
        _navigateToHome();
      }
    });
  }

  void _onTextChanged() {
    setState(() {
      _isInputEmpty = _usernameController.text.trim().isEmpty;
      _localError = null; // Clear error when user types
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _handleStart() async {
    final username = _usernameController.text.trim();
    if (username.isEmpty) return;

    setState(() {
      _isValidating = true;
      _localError = null;
    });

    try {
      final githubNotifier = ref.read(githubProvider.notifier);
      final exists = await githubNotifier.validateUsername(username);

      if (exists) {
        // 1. Save Username
        await StorageService().saveUsername(username);
        
        // 2. Create Initial Pet
        await ref.read(petProvider.notifier).createPet(name: 'Repet');
        
        // 3. Mark Onboarding Done
        await StorageService().setOnboardingDone();

        // 4. Register Background Task (Mobile only)
        if (!kIsWeb) {
          await BackgroundService.registerTask(6); 
        }

        // 5. Navigate
        if (mounted) _navigateToHome();
      } else {
        setState(() {
          _localError = 'GitHub kullanıcısı bulunamadı. Lütfen kontrol edin.';
        });
      }
    } catch (e) {
      setState(() {
        _localError = 'Bir hata oluştu. Bağlantınızı kontrol edin.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isValidating = false;
        });
      }
    }
  }

  void _navigateToHome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              
              // ── Placeholder Logo ──
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.2),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.terminal,
                  color: AppColors.primary,
                  size: 60,
                ),
              ),
              
              const SizedBox(height: 24),
              
              // ── Title ──
              Text(
                'REPET',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  color: AppColors.primary,
                  letterSpacing: 4,
                ),
              ),
              
              // ── Tagline ──
              const Text(
                'Keep coding. Keep it alive.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 16,
                  letterSpacing: 1.1,
                ),
              ),
              
              const Spacer(),
              
              // ── Input Area ──
              TextField(
                controller: _usernameController,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  hintText: 'GitHub Kullanıcı Adı',
                  prefixIcon: const Icon(Icons.person_outline, color: AppColors.textMuted),
                  errorText: _localError,
                ),
                style: const TextStyle(color: AppColors.textPrimary),
                onSubmitted: (_) => _handleStart(),
              ),
              
              const SizedBox(height: 24),
              
              // ── Start Button ──
              ElevatedButton(
                onPressed: (_isInputEmpty || _isValidating) ? null : _handleStart,
                child: _isValidating
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                        ),
                      )
                    : const Text('BAŞLA'),
              ),
              
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }
}
