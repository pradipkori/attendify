// lib/pages/success_page.dart
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

class SuccessPage extends StatefulWidget {
  const SuccessPage({super.key});

  @override
  State<SuccessPage> createState() => _SuccessPageState();
}

class _SuccessPageState extends State<SuccessPage> with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnim;

  // For simple confetti particles
  late final AnimationController _confettiController;
  final Random _rand = Random();
  final int _particleCount = 12;
  final List<_Particle> _particles = [];

  String _timeText = "";

  @override
  void initState() {
    super.initState();

    // Pulse animation for the check circle
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.95, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Confetti controller: drives particle positions
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    );

    // create particles with random start offsets/directions
    for (int i = 0; i < _particleCount; i++) {
      _particles.add(_Particle.random(_rand));
    }
    _confettiController.forward();

    // read timestamp from arguments (if provided) or use now
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      String t = "";
      if (args is Map && args['time'] != null) {
        t = args['time'].toString();
      } else {
        t = DateTime.now().toString();
      }
      setState(() => _timeText = t);
    });

    // auto-navigate back to home after delay
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/home');
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  Color _randColor(int i) {
    const palette = [
      Color(0xFFFFC107), // amber
      Color(0xFF4CAF50), // green
      Color(0xFF2196F3), // blue
      Color(0xFFFF5252), // redAccent
      Color(0xFF9C27B0), // purple
      Color(0xFFFF9800), // orange
    ];
    return palette[i % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    const double size = 160;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            // center column
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Animated pulsing check circle
                  AnimatedBuilder(
                    animation: _pulseAnim,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _pulseAnim.value,
                        child: child,
                      );
                    },
                    child: Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        color: Colors.green.shade600,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.green.shade600.withValues(alpha: 0.3),
                            blurRadius: 20,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.check_rounded,
                          size: 96,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  const Text(
                    "Attendance Marked Successfully",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    _formatTime(_timeText),
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // manual back button (in case auto route not desirable)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade600,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () {
                      Navigator.pushReplacementNamed(context, '/home');
                    },
                    icon: const Icon(Icons.home, size: 18),
                    label: const Text("Back to Home"),
                  ),
                ],
              ),
            ),

            // Confetti layer
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _confettiController,
                  builder: (context, child) {
                    final t = _confettiController.value; // 0.0 -> 1.0
                    return CustomPaint(
                      painter: _ConfettiPainter(_particles, t, _randColor),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatTime(String raw) {
    try {
      final dt = DateTime.parse(raw);
      return "${_two(dt.hour)}:${_two(dt.minute)} • ${dt.day}/${dt.month}/${dt.year}";
    } catch (_) {
      return raw;
    }
  }

  static String _two(int v) => v.toString().padLeft(2, '0');
}

/// simple particle model
class _Particle {
  final Offset start; // relative center offset
  final double angle; // radians
  final double speed; // px per t
  final double size;
  final Color color;
  final double rotation; // initial rotation

  _Particle({
    required this.start,
    required this.angle,
    required this.speed,
    required this.size,
    required this.color,
    required this.rotation,
  });

  factory _Particle.random(Random r) {
    final dx = (r.nextDouble() * 2 - 1) * 30; // -30..30
    final dy = (r.nextDouble() * -1.2) * 10 - 10; // -10..-22 (upward)
    final angle = (r.nextDouble() * pi * 2);
    final speed = 120 + r.nextDouble() * 140;
    final size = 6 + r.nextDouble() * 10;
    final color = Colors.primaries[r.nextInt(Colors.primaries.length)][
        (r.nextInt(5) + 2) * 100] ??
        Colors.primaries[r.nextInt(Colors.primaries.length)];
    final rotation = r.nextDouble() * pi;
    return _Particle(
      start: Offset(dx, dy),
      angle: angle,
      speed: speed,
      size: size,
      color: color,
      rotation: rotation,
    );
  }
}

/// Paints confetti using particle list and progress t in [0..1]
class _ConfettiPainter extends CustomPainter {
  final List<_Particle> particles;
  final double t;
  final Color Function(int) pickColor;

  _ConfettiPainter(this.particles, this.t, this.pickColor);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 40);
    final paint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < particles.length; i++) {
      final p = particles[i];
      // easing and gravity
      final progress = Curves.easeOut.transform(t);
      final dx = p.start.dx + cos(p.angle) * p.speed * progress * 0.6;
      final dy = p.start.dy + sin(p.angle) * p.speed * progress * 0.8 + (progress * progress * 220);
      final pos = center + Offset(dx, dy);
      paint.color = p.color.withValues(alpha: (1.0 - progress).clamp(0.0, 1.0));
      final rect = Rect.fromCenter(center: pos, width: p.size, height: p.size * 0.6);
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(p.rotation * (0.6 + progress));
      canvas.translate(-pos.dx, -pos.dy);
      // simple rounded rectangle confetti
      final rrect = RRect.fromRectAndRadius(rect, Radius.circular(p.size * 0.15));
      canvas.drawRRect(rrect, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) {
    return old.t != t || old.particles != particles;
  }
}
