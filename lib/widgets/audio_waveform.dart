import 'dart:math';
import 'package:flutter/material.dart';

import '../config/theme.dart';

/// Widget de visualización de forma de onda de audio
class AudioWaveform extends StatefulWidget {
  final Stream<double>? amplitudeStream;
  final bool isRecording;
  final Color? color;
  final double height;

  const AudioWaveform({
    super.key,
    this.amplitudeStream,
    this.isRecording = false,
    this.color,
    this.height = 100,
  });

  @override
  State<AudioWaveform> createState() => _AudioWaveformState();
}

class _AudioWaveformState extends State<AudioWaveform>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  final List<double> _amplitudes = [];
  static const int _maxBars = 50;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );

    // Inicializar con valores aleatorios pequeños
    for (int i = 0; i < _maxBars; i++) {
      _amplitudes.add(0.1);
    }

    // Escuchar el stream de amplitud
    widget.amplitudeStream?.listen((amplitude) {
      if (mounted && widget.isRecording) {
        setState(() {
          _amplitudes.add(amplitude);
          if (_amplitudes.length > _maxBars) {
            _amplitudes.removeAt(0);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: CustomPaint(
        size: Size(double.infinity, widget.height),
        painter: _WaveformPainter(
          amplitudes: _amplitudes,
          color: widget.color ?? AppColors.primaryOrange,
          isAnimating: widget.isRecording,
        ),
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final List<double> amplitudes;
  final Color color;
  final bool isAnimating;

  _WaveformPainter({
    required this.amplitudes,
    required this.color,
    required this.isAnimating,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final barWidth = size.width / amplitudes.length;
    final centerY = size.height / 2;

    for (int i = 0; i < amplitudes.length; i++) {
      final amplitude = amplitudes[i].clamp(0.1, 1.0);
      final barHeight = amplitude * size.height * 0.8;

      final x = i * barWidth + barWidth / 2;
      final startY = centerY - barHeight / 2;
      final endY = centerY + barHeight / 2;

      // Aplicar opacidad gradual hacia los extremos
      final opacity = _calculateOpacity(i, amplitudes.length);
      paint.color = color.withOpacity(opacity);

      canvas.drawLine(
        Offset(x, startY),
        Offset(x, endY),
        paint,
      );
    }
  }

  double _calculateOpacity(int index, int total) {
    // Crear efecto de desvanecimiento en los bordes
    final normalizedPosition = index / total;
    if (normalizedPosition < 0.1) {
      return 0.4 + (normalizedPosition / 0.1) * 0.6;
    } else if (normalizedPosition > 0.9) {
      return 0.4 + ((1 - normalizedPosition) / 0.1) * 0.6;
    }
    return 1.0;
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) {
    return oldDelegate.amplitudes != amplitudes ||
        oldDelegate.isAnimating != isAnimating;
  }
}

/// Waveform estático para previsualización
class StaticWaveform extends StatelessWidget {
  final Color? color;
  final double height;
  final int barCount;

  const StaticWaveform({
    super.key,
    this.color,
    this.height = 60,
    this.barCount = 40,
  });

  @override
  Widget build(BuildContext context) {
    final random = Random(42); // Seed fijo para consistencia

    return SizedBox(
      height: height,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: List.generate(barCount, (index) {
          final amplitude = 0.2 + random.nextDouble() * 0.8;
          final barHeight = amplitude * height * 0.8;

          return Container(
            width: 2,
            height: barHeight,
            decoration: BoxDecoration(
              color: (color ?? AppColors.primaryOrange).withOpacity(
                0.4 + amplitude * 0.6,
              ),
              borderRadius: BorderRadius.circular(1),
            ),
          );
        }),
      ),
    );
  }
}
