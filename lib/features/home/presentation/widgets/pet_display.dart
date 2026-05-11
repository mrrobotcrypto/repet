import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../../../../core/models/pet_model.dart';
import '../../../../core/theme/app_colors.dart';

class PetDisplay extends StatefulWidget {
  final PetState state;
  final double healthPercentage;

  const PetDisplay({
    super.key,
    required this.state,
    required this.healthPercentage,
  });

  @override
  State<PetDisplay> createState() => _PetDisplayState();
}

class _PetDisplayState extends State<PetDisplay> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return _buildPetBody();
      },
    );
  }

  Widget _buildPetBody() {
    double size;
    Color color;
    String emoji;
    Widget transform;

    switch (widget.state) {
      case PetState.happy:
        size = 180;
        color = AppColors.primary;
        emoji = '🐲';
        // Bounce animation
        transform = Transform.translate(
          offset: Offset(0, -15 * _controller.value),
          child: _petCore(size, color, emoji),
        );
        break;
      case PetState.hungry:
        size = 160;
        color = AppColors.healthMedium;
        emoji = '🦖';
        // Slow sway animation
        transform = Transform.rotate(
          angle: 0.1 * math.sin(_controller.value * math.pi),
          child: _petCore(size, color, emoji),
        );
        break;
      case PetState.starving:
        size = 130;
        color = AppColors.healthLow;
        emoji = '🦎';
        // Shake animation
        transform = Transform.translate(
          offset: Offset(math.sin(_controller.value * 20) * 4, 0),
          child: _petCore(size, color, emoji),
        );
        break;
      case PetState.dead:
        size = 120;
        color = AppColors.healthDead;
        emoji = '👻';
        // Static pale ghost
        transform = Opacity(
          opacity: 0.6,
          child: _petCore(size, color, emoji),
        );
        break;
    }

    return Center(child: transform);
  }

  Widget _petCore(double size, Color color, String emoji) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 3),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.2),
            blurRadius: 30,
            spreadRadius: 10,
          ),
        ],
      ),
      child: Center(
        child: Text(
          emoji,
          style: TextStyle(fontSize: size * 0.5),
        ),
      ),
    );
  }
}
