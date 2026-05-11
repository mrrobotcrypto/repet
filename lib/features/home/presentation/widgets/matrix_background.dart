import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../../../../core/theme/app_colors.dart';

class CitadelBackground extends StatelessWidget {
  final int level;
  final double progress;

  const CitadelBackground({
    super.key,
    required this.level,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          // Basic Digital Grid (Always present)
          _buildGrid(),
          
          // Circuit Lines (Level 2+)
          if (level >= 1) _buildCircuits(),
          
          // Growing Buildings/Modules (Level 4+)
          if (level >= 3) _buildStructures(),
        ],
      ),
    );
  }

  Widget _buildGrid() {
    return CustomPaint(
      painter: GridPainter(),
      size: Size.infinite,
    );
  }

  Widget _buildCircuits() {
    return CustomPaint(
      painter: CircuitPainter(level: level),
      size: Size.infinite,
    );
  }

  Widget _buildStructures() {
    return CustomPaint(
      painter: StructurePainter(level: level),
      size: Size.infinite,
    );
  }
}

class GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.03)
      ..strokeWidth = 1;

    for (double i = 0; i < size.width; i += 40) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }
    for (double i = 0; i < size.height; i += 40) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }
  }
  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

class CircuitPainter extends CustomPainter {
  final int level;
  CircuitPainter({required this.level});

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42);
    final paint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.08)
      ..strokeWidth = 1.5;

    int lineCount = (level * 5).clamp(5, 30);
    for (int i = 0; i < lineCount; i++) {
      double x = random.nextDouble() * size.width;
      double y = random.nextDouble() * size.height;
      double length = 50.0 + random.nextDouble() * 100.0;
      
      // Draw L-shaped circuit lines
      canvas.drawLine(Offset(x, y), Offset(x, y + length), paint);
      canvas.drawLine(Offset(x, y + length), Offset(x + length / 2, y + length), paint);
      canvas.drawCircle(Offset(x + length / 2, y + length), 3, paint);
    }
  }
  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}

class StructurePainter extends CustomPainter {
  final int level;
  StructurePainter({required this.level});

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(123);
    final paint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.05)
      ..style = PaintingStyle.stroke;

    int buildingCount = (level - 2) * 3;
    for (int i = 0; i < buildingCount; i++) {
      double w = 40.0 + random.nextDouble() * 40.0;
      double h = 100.0 + random.nextDouble() * 200.0;
      double x = random.nextDouble() * (size.width - w);
      
      Rect rect = Rect.fromLTWH(x, size.height - h, w, h);
      canvas.drawRect(rect, paint);
      
      // Add "windows" (data points)
      for (double wy = rect.top + 10; wy < rect.bottom - 10; wy += 20) {
        if (random.nextBool()) {
          canvas.drawRect(Rect.fromLTWH(x + 10, wy, 5, 5), paint);
        }
      }
    }
  }
  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}
