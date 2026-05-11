import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../../../../core/models/pet_model.dart';

class PetDisplay extends StatefulWidget {
  final PetModel pet;

  const PetDisplay({super.key, required this.pet});

  @override
  State<PetDisplay> createState() => _PetDisplayState();
}

class _PetDisplayState extends State<PetDisplay> with TickerProviderStateMixin {
  late AnimationController _idleController;
  late AnimationController _blinkController;
  late AnimationController _bounceController;

  @override
  void initState() {
    super.initState();

    // Main idle loop (breathing, floating)
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat(reverse: true);

    // Eye blink (quick close-open)
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _startBlinking();

    // Bounce on happy
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);
  }

  void _startBlinking() async {
    while (mounted) {
      await Future.delayed(Duration(milliseconds: 2500 + math.Random().nextInt(3000)));
      if (!mounted) return;
      await _blinkController.forward();
      if (!mounted) return;
      await _blinkController.reverse();
    }
  }

  @override
  void dispose() {
    _idleController.dispose();
    _blinkController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_idleController, _blinkController, _bounceController]),
      builder: (context, _) {
        return CustomPaint(
          painter: BitCreaturePainter(
            evolution: widget.pet.evolution,
            state: widget.pet.state,
            healthPercent: widget.pet.healthPercentage,
            idleValue: _idleController.value,
            blinkValue: _blinkController.value,
            bounceValue: _bounceController.value,
          ),
          size: const Size(300, 300),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
// The Creature Painter
// ─────────────────────────────────────────────

class BitCreaturePainter extends CustomPainter {
  final EvolutionStage evolution;
  final PetState state;
  final double healthPercent;
  final double idleValue;   // 0..1 breathing
  final double blinkValue;  // 0..1 blink
  final double bounceValue; // 0..1 bounce

  BitCreaturePainter({
    required this.evolution,
    required this.state,
    required this.healthPercent,
    required this.idleValue,
    required this.blinkValue,
    required this.bounceValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Movement offset based on state
    double yOffset = 0;
    double xOffset = 0;
    double rotation = 0;

    switch (state) {
      case PetState.happy:
        yOffset = -12 * math.sin(bounceValue * math.pi);
        break;
      case PetState.hungry:
        yOffset = -4 * math.sin(idleValue * math.pi);
        rotation = 0.03 * math.sin(idleValue * math.pi * 2);
        break;
      case PetState.starving:
        xOffset = 3 * math.sin(idleValue * 30);
        yOffset = 1 * math.cos(idleValue * 20);
        break;
      case PetState.dead:
        yOffset = 10;
        break;
    }

    canvas.save();
    canvas.translate(center.dx + xOffset, center.dy + yOffset);
    canvas.rotate(rotation);

    // Scale by evolution
    double scale = _getScale();
    canvas.scale(scale);

    // Draw layers
    _drawAura(canvas);
    _drawShadow(canvas);
    _drawBody(canvas);
    _drawFace(canvas);

    if (evolution == EvolutionStage.awake || 
        evolution == EvolutionStage.mature || 
        evolution == EvolutionStage.legend) {
      _drawLimbs(canvas);
    }

    if (evolution == EvolutionStage.mature || evolution == EvolutionStage.legend) {
      _drawCircuitMarks(canvas);
    }

    if (evolution == EvolutionStage.legend) {
      _drawWings(canvas);
      _drawCrown(canvas);
    }

    canvas.restore();

    // Particles (drawn without transform)
    if (evolution != EvolutionStage.larva && state != PetState.dead) {
      _drawParticles(canvas, center, yOffset);
    }
  }

  double _getScale() {
    switch (evolution) {
      case EvolutionStage.larva: return 0.7;
      case EvolutionStage.awake: return 0.85;
      case EvolutionStage.mature: return 1.0;
      case EvolutionStage.legend: return 1.1;
    }
  }

  Color get _baseColor {
    if (state == PetState.dead) return const Color(0xFF444444);
    switch (evolution) {
      case EvolutionStage.larva: return const Color(0xFF00CC33);
      case EvolutionStage.awake: return const Color(0xFF00FF41);
      case EvolutionStage.mature: return const Color(0xFF00E5FF);
      case EvolutionStage.legend: return const Color(0xFFFFD700);
    }
  }

  // ── Aura ──
  void _drawAura(Canvas canvas) {
    if (state == PetState.dead) return;
    
    double auraRadius = 70 + (10 * idleValue);
    double auraOpacity = 0.05 + (0.05 * idleValue);
    
    if (evolution == EvolutionStage.legend) {
      auraRadius = 90 + (15 * idleValue);
      auraOpacity = 0.1 + (0.08 * idleValue);
    }

    final auraPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          _baseColor.withValues(alpha: auraOpacity),
          _baseColor.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: auraRadius));

    canvas.drawCircle(Offset.zero, auraRadius, auraPaint);
  }

  // ── Shadow ──
  void _drawShadow(Canvas canvas) {
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    double compression = state == PetState.happy ? (1.0 + 0.1 * bounceValue) : 1.0;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 55), width: 60 * compression, height: 10),
      shadowPaint,
    );
  }

  // ── Body ──
  void _drawBody(Canvas canvas) {
    // Breathing effect
    double breathScale = 1.0 + (0.03 * math.sin(idleValue * math.pi));
    
    double bodyW = 50 * breathScale;
    double bodyH = 55 * breathScale;

    // Main body gradient
    final bodyPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.4),
        colors: [
          _baseColor.withValues(alpha: 0.9),
          _baseColor.withValues(alpha: 0.4),
          _baseColor.withValues(alpha: 0.15),
        ],
        stops: const [0.0, 0.6, 1.0],
      ).createShader(Rect.fromCenter(center: Offset.zero, width: bodyW * 2, height: bodyH * 2));

    // Body shape — rounded blob
    final bodyPath = Path();
    bodyPath.addOval(Rect.fromCenter(center: Offset.zero, width: bodyW * 2, height: bodyH * 2));
    canvas.drawPath(bodyPath, bodyPaint);

    // Highlight (specular)
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-12, -18), width: 20, height: 12),
      highlightPaint,
    );

    // Edge glow
    final edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = _baseColor.withValues(alpha: 0.3 + 0.2 * idleValue);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: bodyW * 2, height: bodyH * 2),
      edgePaint,
    );
  }

  // ── Face ──
  void _drawFace(Canvas canvas) {
    if (state == PetState.dead) {
      _drawDeadFace(canvas);
      return;
    }

    // Eyes
    double eyeY = -8;
    double eyeSpacing = 14;
    double eyeHeight = 12 * (1.0 - blinkValue); // Blink!
    
    // Eye whites
    final eyeWhitePaint = Paint()..color = Colors.white.withValues(alpha: 0.95);
    
    // Left eye
    canvas.drawOval(
      Rect.fromCenter(center: Offset(-eyeSpacing, eyeY), width: 14, height: eyeHeight.clamp(1, 14)),
      eyeWhitePaint,
    );
    // Right eye
    canvas.drawOval(
      Rect.fromCenter(center: Offset(eyeSpacing, eyeY), width: 14, height: eyeHeight.clamp(1, 14)),
      eyeWhitePaint,
    );

    // Pupils (only when eyes are open enough)
    if (eyeHeight > 3) {
      final pupilPaint = Paint()..color = const Color(0xFF111111);
      double pupilSize = 6;
      
      // Pupil position (slightly looking around based on idle)
      double pupilOffsetX = 1.5 * math.sin(idleValue * math.pi * 2);
      
      canvas.drawCircle(Offset(-eyeSpacing + pupilOffsetX, eyeY), pupilSize / 2, pupilPaint);
      canvas.drawCircle(Offset(eyeSpacing + pupilOffsetX, eyeY), pupilSize / 2, pupilPaint);
      
      // Eye sparkle
      final sparklePaint = Paint()..color = Colors.white.withValues(alpha: 0.8);
      canvas.drawCircle(Offset(-eyeSpacing - 1 + pupilOffsetX, eyeY - 2), 1.5, sparklePaint);
      canvas.drawCircle(Offset(eyeSpacing - 1 + pupilOffsetX, eyeY - 2), 1.5, sparklePaint);
    }

    // Mouth
    _drawMouth(canvas);

    // Cheeks (blush when happy)
    if (state == PetState.happy) {
      final blushPaint = Paint()
        ..color = _baseColor.withValues(alpha: 0.15)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawCircle(const Offset(-22, 4), 6, blushPaint);
      canvas.drawCircle(const Offset(22, 4), 6, blushPaint);
    }
  }

  void _drawMouth(Canvas canvas) {
    final mouthPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final mouthPath = Path();
    
    switch (state) {
      case PetState.happy:
        // Wide smile
        mouthPath.moveTo(-8, 10);
        mouthPath.quadraticBezierTo(0, 20, 8, 10);
        break;
      case PetState.hungry:
        // Neutral/slight frown
        mouthPath.moveTo(-5, 14);
        mouthPath.lineTo(5, 14);
        break;
      case PetState.starving:
        // Sad frown
        mouthPath.moveTo(-7, 18);
        mouthPath.quadraticBezierTo(0, 12, 7, 18);
        break;
      case PetState.dead:
        break; // handled in _drawDeadFace
    }

    canvas.drawPath(mouthPath, mouthPaint);
  }

  void _drawDeadFace(Canvas canvas) {
    final xPaint = Paint()
      ..color = const Color(0xFF666666)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    // X eyes
    double eyeY = -8;
    double s = 5;
    // Left X
    canvas.drawLine(Offset(-14 - s, eyeY - s), Offset(-14 + s, eyeY + s), xPaint);
    canvas.drawLine(Offset(-14 + s, eyeY - s), Offset(-14 - s, eyeY + s), xPaint);
    // Right X
    canvas.drawLine(Offset(14 - s, eyeY - s), Offset(14 + s, eyeY + s), xPaint);
    canvas.drawLine(Offset(14 + s, eyeY - s), Offset(14 - s, eyeY + s), xPaint);

    // Flat mouth
    canvas.drawLine(const Offset(-6, 14), const Offset(6, 14), xPaint);
  }

  // ── Limbs (Awake+) ──
  void _drawLimbs(Canvas canvas) {
    final limbPaint = Paint()
      ..color = _baseColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    double armWave = 8 * math.sin(idleValue * math.pi * 2);
    
    // Left arm
    final leftArm = Path();
    leftArm.moveTo(-42, -5);
    leftArm.quadraticBezierTo(-55, -10 + armWave, -58, 5 + armWave);
    canvas.drawPath(leftArm, limbPaint);
    canvas.drawCircle(Offset(-58, 5 + armWave), 3, Paint()..color = _baseColor.withValues(alpha: 0.4));

    // Right arm
    final rightArm = Path();
    rightArm.moveTo(42, -5);
    rightArm.quadraticBezierTo(55, -10 - armWave, 58, 5 - armWave);
    canvas.drawPath(rightArm, limbPaint);
    canvas.drawCircle(Offset(58, 5 - armWave), 3, Paint()..color = _baseColor.withValues(alpha: 0.4));

    // Feet
    final footPaint = Paint()..color = _baseColor.withValues(alpha: 0.5);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-15, 50), width: 16, height: 8),
      footPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(15, 50), width: 16, height: 8),
      footPaint,
    );
  }

  // ── Circuit Marks (Mature+) ──
  void _drawCircuitMarks(Canvas canvas) {
    final circuitPaint = Paint()
      ..color = _baseColor.withValues(alpha: 0.2 + 0.1 * idleValue)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // Decorative circuit lines on body
    final p1 = Path();
    p1.moveTo(-20, -25);
    p1.lineTo(-20, -15);
    p1.lineTo(-10, -15);
    canvas.drawPath(p1, circuitPaint);

    final p2 = Path();
    p2.moveTo(15, -20);
    p2.lineTo(15, -5);
    p2.lineTo(25, -5);
    canvas.drawPath(p2, circuitPaint);

    final p3 = Path();
    p3.moveTo(-5, 20);
    p3.lineTo(-5, 30);
    p3.lineTo(10, 30);
    canvas.drawPath(p3, circuitPaint);

    // Nodes
    final nodePaint = Paint()..color = _baseColor.withValues(alpha: 0.3 + 0.2 * idleValue);
    canvas.drawCircle(const Offset(-10, -15), 2, nodePaint);
    canvas.drawCircle(const Offset(25, -5), 2, nodePaint);
    canvas.drawCircle(const Offset(10, 30), 2, nodePaint);
  }

  // ── Wings (Legend) ──
  void _drawWings(Canvas canvas) {
    double flapAngle = 0.15 * math.sin(idleValue * math.pi * 2);
    
    final wingPaint = Paint()
      ..color = _baseColor.withValues(alpha: 0.15 + 0.1 * idleValue)
      ..style = PaintingStyle.fill;

    final wingStroke = Paint()
      ..color = _baseColor.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // Left wing
    canvas.save();
    canvas.translate(-40, -20);
    canvas.rotate(-0.3 + flapAngle);
    final leftWing = Path();
    leftWing.moveTo(0, 0);
    leftWing.quadraticBezierTo(-40, -30, -50, 10);
    leftWing.quadraticBezierTo(-30, 0, 0, 0);
    canvas.drawPath(leftWing, wingPaint);
    canvas.drawPath(leftWing, wingStroke);
    canvas.restore();

    // Right wing
    canvas.save();
    canvas.translate(40, -20);
    canvas.rotate(0.3 - flapAngle);
    final rightWing = Path();
    rightWing.moveTo(0, 0);
    rightWing.quadraticBezierTo(40, -30, 50, 10);
    rightWing.quadraticBezierTo(30, 0, 0, 0);
    canvas.drawPath(rightWing, wingPaint);
    canvas.drawPath(rightWing, wingStroke);
    canvas.restore();
  }

  // ── Crown / Halo (Legend) ──
  void _drawCrown(Canvas canvas) {
    final haloPaint = Paint()
      ..color = _baseColor.withValues(alpha: 0.3 + 0.15 * idleValue)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    double haloY = -62 - (3 * idleValue);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, haloY), width: 40, height: 10),
      haloPaint,
    );
  }

  // ── Floating Particles ──
  void _drawParticles(Canvas canvas, Offset center, double yOffset) {
    final random = math.Random(42);
    int count = evolution == EvolutionStage.legend ? 12 : (evolution == EvolutionStage.mature ? 8 : 4);

    for (int i = 0; i < count; i++) {
      double angle = (i / count) * 2 * math.pi + (idleValue * math.pi);
      double radius = 80 + random.nextDouble() * 40 + (10 * math.sin(idleValue * math.pi + i));
      double particleSize = 2 + random.nextDouble() * 2;
      double opacity = 0.2 + 0.2 * math.sin(idleValue * math.pi + i);

      canvas.drawCircle(
        Offset(
          center.dx + radius * math.cos(angle),
          center.dy + yOffset + radius * math.sin(angle),
        ),
        particleSize,
        Paint()..color = _baseColor.withValues(alpha: opacity),
      );
    }
  }

  @override
  bool shouldRepaint(covariant BitCreaturePainter oldDelegate) => true;
}
