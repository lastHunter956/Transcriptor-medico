import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'dart:math' as math;

import '../config/theme.dart';
import '../config/constants.dart';
import '../providers/settings_provider.dart';
import '../services/audio_service.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_card.dart';
import '../widgets/patient_name_dialog.dart';
import 'processing_screen.dart';

class RecordingScreen extends StatefulWidget {
  const RecordingScreen({super.key});

  @override
  State<RecordingScreen> createState() => _RecordingScreenState();
}

class _RecordingScreenState extends State<RecordingScreen>
    with TickerProviderStateMixin {
  final AudioService _audioService = AudioService.instance;

  RecordingState _recordingState = RecordingState.idle;
  Duration _duration = Duration.zero;
  String? _recordedPath;
  bool _isPlaying = false;
  List<double> _waveformData = [];

  // Animaciones
  late AnimationController _pulseController;
  late AnimationController _waveController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _waveAnimation;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _setupListeners();
  }

  void _setupAnimations() {
    // Animación de pulso para el botón de grabación
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Animación para las ondas
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    _waveAnimation =
        Tween<double>(begin: 0.0, end: 1.0).animate(_waveController);
  }

  void _setupListeners() {
    _audioService.recordingStateStream.listen((state) {
      if (mounted) {
        setState(() => _recordingState = state);
        if (state == RecordingState.recording) {
          _pulseController.repeat(reverse: true);
          _waveController.repeat();
        } else {
          _pulseController.stop();
          _pulseController.reset();
          _waveController.stop();
        }
      }
    });

    _audioService.durationStream.listen((duration) {
      if (mounted) {
        setState(() => _duration = duration);
      }
    });

    _audioService.playbackStateStream.listen((state) {
      if (mounted) {
        setState(() => _isPlaying = state == PlaybackState.playing);
      }
    });

    _audioService.amplitudeStream.listen((amplitude) {
      if (mounted && _recordingState == RecordingState.recording) {
        setState(() {
          _waveformData.add(amplitude);
          if (_waveformData.length > 50) {
            _waveformData.removeAt(0);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _waveController.dispose();
    if (_recordingState == RecordingState.recording) {
      _audioService.cancelRecording();
    }
    _audioService.stopAudio();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.screenMargin),
          child: Column(
            children: [
              Expanded(
                child: _buildContent(settings),
              ),
              _buildBottomAction(settings),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        icon:
            const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
        onPressed: _handleBack,
      ),
      title: AnimatedSwitcher(
        duration: AppAnimations.fast,
        child: Text(
          _getAppBarTitle(),
          key: ValueKey(_recordingState),
          style: AppTextStyles.heading2,
        ),
      ),
      actions: [
        if (_recordingState == RecordingState.recording)
          Padding(
            padding: const EdgeInsets.only(right: Spacing.lg),
            child: _buildRecordingIndicator(),
          ),
      ],
    );
  }

  Widget _buildRecordingIndicator() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: AppColors.error,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.error
                        .withOpacity(0.5 * _pulseAnimation.value),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(width: Spacing.sm),
        Text(
          'REC',
          style: AppTextStyles.caption.copyWith(
            color: AppColors.error,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  String _getAppBarTitle() {
    switch (_recordingState) {
      case RecordingState.idle:
        return 'Grabar Audio';
      case RecordingState.recording:
        return 'Grabando...';
      case RecordingState.stopped:
        return 'Audio Grabado';
      default:
        return 'Grabar Audio';
    }
  }

  Widget _buildContent(SettingsProvider settings) {
    return AnimatedSwitcher(
      duration: AppAnimations.normal,
      child: _recordingState == RecordingState.idle
          ? _buildIdleState()
          : _recordingState == RecordingState.recording
              ? _buildRecordingState()
              : _buildStoppedState(settings),
    );
  }

  Widget _buildIdleState() {
    return Center(
      key: const ValueKey('idle'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icono decorativo
          Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: _buildRecordButton(),
                ),
              ),
            ),
          ),
          const SizedBox(height: Spacing.xxxl),
          Text(
            'Toca para grabar',
            style: AppTextStyles.heading3.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: Spacing.sm),
          Text(
            'Máximo ${AppConstants.maxRecordingDurationMinutes} minutos de grabación',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
          const SizedBox(height: Spacing.huge),

          // Tips
          _buildTipsCard(),
        ],
      ),
    );
  }

  Widget _buildRecordButton() {
    return GestureDetector(
      onTap: _startRecording,
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: const Icon(
          Icons.mic_rounded,
          color: Colors.white,
          size: 36,
        ),
      ),
    );
  }

  Widget _buildTipsCard() {
    return CustomCard(
      enableAnimation: false,
      padding: const EdgeInsets.all(Spacing.lg),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.info.withOpacity(0.1),
              borderRadius: BorderRadius.circular(Spacing.sm),
            ),
            child: const Icon(
              Icons.lightbulb_outline_rounded,
              color: AppColors.info,
              size: 20,
            ),
          ),
          const SizedBox(width: Spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Consejo',
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.info,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Habla claro y en un ambiente silencioso para mejores resultados',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordingState() {
    return Center(
      key: const ValueKey('recording'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Visualizador de ondas animado
          SizedBox(
            height: 120,
            child: _buildAnimatedWaveform(),
          ),
          const SizedBox(height: Spacing.xxxl),

          // Timer grande
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.8, end: 1.0),
            duration: AppAnimations.fast,
            builder: (context, value, child) {
              return Transform.scale(
                scale: value,
                child: Text(
                  _formatDuration(_duration),
                  style: AppTextStyles.metricsLarge.copyWith(
                    fontSize: 56,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w300,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: Spacing.sm),

          // Subtítulo
          Text(
            'Máximo ${AppConstants.maxRecordingDurationMinutes} minutos',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: Spacing.xxxl),

          // Botón de stop
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _pulseAnimation.value,
                child: GestureDetector(
                  onTap: _stopRecording,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.error.withOpacity(0.4),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.stop_rounded,
                      color: Colors.white,
                      size: 36,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: Spacing.lg),
          Text(
            'Toca para detener',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedWaveform() {
    return AnimatedBuilder(
      animation: _waveAnimation,
      builder: (context, child) {
        return CustomPaint(
          size: Size(MediaQuery.of(context).size.width - 48, 120),
          painter: WaveformPainter(
            waveformData: _waveformData,
            animationValue: _waveAnimation.value,
            color: AppColors.primary,
          ),
        );
      },
    );
  }

  Widget _buildStoppedState(SettingsProvider settings) {
    return Center(
      key: const ValueKey('stopped'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Card de resultado
          _buildResultCard(settings),
        ],
      ),
    );
  }

  Widget _buildResultCard(SettingsProvider settings) {
    return CustomCard(
      enableAnimation: true,
      child: Column(
        children: [
          // Icono de éxito
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: AppColors.success,
              size: 32,
            ),
          ),
          const SizedBox(height: Spacing.lg),

          Text(
            '¡Audio grabado!',
            style: AppTextStyles.heading2,
          ),
          const SizedBox(height: Spacing.sm),

          // Duración
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.timer_outlined,
                color: AppColors.textTertiary,
                size: 18,
              ),
              const SizedBox(width: Spacing.xs),
              Text(
                'Duración: ${_formatDuration(_duration)}',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),

          if (settings.previewAudioEnabled && _recordedPath != null) ...[
            const SizedBox(height: Spacing.xl),
            const Divider(),
            const SizedBox(height: Spacing.lg),

            // Mini reproductor de vista previa
            _buildAudioPreviewPlayer(),
          ],
        ],
      ),
    );
  }

  Widget _buildAudioPreviewPlayer() {
    return Container(
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(
        color: AppColors.chipBackground,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Botón de play/pause
          GestureDetector(
            onTap: _togglePlayback,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: Spacing.lg),

          // Indicador visual de audio
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isPlaying ? 'Reproduciendo...' : 'Vista previa del audio',
                  style: AppTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatDuration(_duration),
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),

          // Botón de detener
          if (_isPlaying)
            IconButton(
              onPressed: () async {
                await _audioService.stopAudio();
              },
              icon: const Icon(
                Icons.stop_rounded,
                color: AppColors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomAction(SettingsProvider settings) {
    if (_recordingState == RecordingState.stopped) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SecondaryButton(
            text: 'Grabar de nuevo',
            icon: Icons.refresh_rounded,
            onPressed: _resetRecording,
          ),
          const SizedBox(height: Spacing.md),
          PrimaryButton(
            text: 'Analizar Audio',
            icon: Icons.auto_awesome_rounded,
            onPressed: _navigateToProcessing,
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _startRecording() async {
    HapticFeedback.mediumImpact();
    try {
      final settings = context.read<SettingsProvider>();
      await _audioService.startRecording(quality: settings.recordingQuality);
      setState(() => _waveformData.clear());
    } catch (e) {
      _showErrorToast(e.toString());
    }
  }

  Future<void> _stopRecording() async {
    HapticFeedback.mediumImpact();
    try {
      final path = await _audioService.stopRecording();
      if (path != null) {
        setState(() {
          _recordedPath = path;
        });
      }
    } catch (e) {
      _showErrorToast(e.toString());
      _resetRecording();
    }
  }

  void _togglePlayback() async {
    HapticFeedback.lightImpact();
    if (_recordedPath == null) return;

    if (_isPlaying) {
      await _audioService.pauseAudio();
    } else {
      await _audioService.playAudio(_recordedPath!);
    }
  }

  void _resetRecording() {
    HapticFeedback.lightImpact();
    _audioService.reset();
    setState(() {
      _recordedPath = null;
      _duration = Duration.zero;
      _recordingState = RecordingState.idle;
      _waveformData.clear();
    });
  }

  Future<void> _navigateToProcessing() async {
    if (_recordedPath == null) return;
    HapticFeedback.mediumImpact();

    // Solicitar nombre del paciente si está habilitado
    final (shouldContinue, patientName) = await showPatientNameDialogAndContinue(context);
    
    if (!shouldContinue || !mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ProcessingScreen(
          audioPath: _recordedPath!,
          isFromRecording: true,
          patientName: patientName,
        ),
      ),
    );
  }

  void _handleBack() {
    if (_recordingState == RecordingState.recording) {
      _showCancelDialog();
    } else {
      Navigator.pop(context);
    }
  }

  void _showCancelDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusXXL),
        ),
        title: Text(
          '¿Cancelar grabación?',
          style: AppTextStyles.heading3,
        ),
        content: Text(
          'Se perderá el audio grabado hasta ahora.',
          style:
              AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Continuar',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _audioService.cancelRecording();
              Navigator.pop(context);
            },
            child: Text(
              'Cancelar',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  void _showErrorToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_LONG,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: AppColors.error,
      textColor: Colors.white,
    );
  }
}

/// Custom painter para el visualizador de ondas
class WaveformPainter extends CustomPainter {
  final List<double> waveformData;
  final double animationValue;
  final Color color;

  WaveformPainter({
    required this.waveformData,
    required this.animationValue,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final barWidth = size.width / 50;
    final spacing = barWidth * 0.5;

    if (waveformData.isEmpty) {
      // Dibujar barras de placeholder con animación
      for (int i = 0; i < 50; i++) {
        final x = i * (barWidth + spacing);
        final animatedHeight =
            math.sin((animationValue * 2 * math.pi) + (i * 0.2)) * 20 + 25;
        final y1 = size.height / 2 - animatedHeight / 2;
        final y2 = size.height / 2 + animatedHeight / 2;

        paint.color = color.withOpacity(
            0.3 + math.sin((animationValue * 2 * math.pi) + (i * 0.3)) * 0.2);
        canvas.drawLine(Offset(x, y1), Offset(x, y2), paint);
      }
    } else {
      // Dibujar datos reales
      for (int i = 0; i < waveformData.length; i++) {
        final x = i * (barWidth + spacing);
        final amplitude = waveformData[i].clamp(0.0, 1.0);
        final barHeight = amplitude * (size.height * 0.8) + 10;
        final y1 = size.height / 2 - barHeight / 2;
        final y2 = size.height / 2 + barHeight / 2;

        paint.color = color.withOpacity(0.5 + amplitude * 0.5);
        canvas.drawLine(Offset(x, y1), Offset(x, y2), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant WaveformPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.waveformData.length != waveformData.length;
  }
}
