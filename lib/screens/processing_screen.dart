import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../config/constants.dart';
import '../models/consultation.dart';
import '../models/api_response.dart';
import '../providers/settings_provider.dart';
import '../providers/consultation_provider.dart';
import '../services/api_service.dart';
import '../services/user_id_service.dart';
// loading_indicator ya no necesario aquí
import '../widgets/custom_button.dart';
import '../widgets/custom_card.dart';
import 'result_screen.dart';
import 'home_screen.dart';
import 'limit_reached_screen.dart';

class ProcessingScreen extends StatefulWidget {
  final String? audioPath;
  final String? inputText;
  final bool isFromRecording;
  final String? patientName;

  const ProcessingScreen({
    super.key,
    this.audioPath,
    this.inputText,
    this.isFromRecording = false,
    this.patientName,
  });

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen>
    with SingleTickerProviderStateMixin {
  String _currentStep = '';
  double _progress = 0.0;
  bool _isProcessing = true;
  bool _hasError = false;
  String _errorMessage = '';
  bool _isCancelled = false;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // Pasos del proceso
  final List<ProcessStep> _audioSteps = [
    ProcessStep('Subiendo audio...', 0.0, 0.20),
    ProcessStep('Transcribiendo...', 0.20, 0.60),
    ProcessStep('Analizando con IA...', 0.60, 0.95),
    ProcessStep('Generando informe...', 0.95, 1.0),
  ];

  final List<ProcessStep> _textSteps = [
    ProcessStep('Preparando análisis...', 0.0, 0.30),
    ProcessStep('Analizando con IA...', 0.30, 0.90),
    ProcessStep('Generando informe...', 0.90, 1.0),
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _pulseController.repeat(reverse: true);

    // Iniciar procesamiento después de que el widget esté construido
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startProcessing();
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  bool get isAudioMode => widget.audioPath != null;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isProcessing,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _isProcessing) {
          _showCancelDialog();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.screenMargin),
            child: _hasError ? _buildErrorState() : _buildProcessingState(),
          ),
        ),
      ),
    );
  }

  Widget _buildProcessingState() {
    return Column(
      children: [
        // Espacio superior
        const Spacer(flex: 2),

        // Animación central
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) => Transform.scale(
            scale: _pulseAnimation.value,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: AppColors.cardBg,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.2),
                    blurRadius: 40,
                    spreadRadius: 10,
                  ),
                ],
              ),
              child: Center(
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isAudioMode
                        ? Icons.mic_rounded
                        : Icons.text_snippet_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: Spacing.xxxl),

        // Mensaje de paso actual
        AnimatedSwitcher(
          duration: AppAnimations.normal,
          child: Text(
            _currentStep,
            key: ValueKey(_currentStep),
            style: AppTextStyles.heading3.copyWith(
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
        ),

        const SizedBox(height: Spacing.xxl),

        // Barra de progreso
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.huge),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: _progress),
                  duration: AppAnimations.normal,
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) {
                    return LinearProgressIndicator(
                      value: value,
                      backgroundColor: AppColors.borderLight,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AppColors.primary),
                      minHeight: 8,
                    );
                  },
                ),
              ),
              const SizedBox(height: Spacing.md),
              Text(
                '${(_progress * 100).toInt()}%',
                style: AppTextStyles.heading3.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),

        // Mensaje de paciencia si demora
        if (_progress > 0.5 && _progress < 0.95) ...[
          const SizedBox(height: Spacing.xl),
          Text(
            'Esto puede tomar unos minutos...',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
        ],

        const Spacer(flex: 3),

        // Botón de cancelar
        TextActionButton(
          text: 'Cancelar',
          color: AppColors.textTertiary,
          onPressed: _showCancelDialog,
        ),

        const SizedBox(height: Spacing.lg),
      ],
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: CustomCard(
        padding: const EdgeInsets.all(AppDimensions.paddingXL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icono de error
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                color: AppColors.error,
                size: 40,
              ),
            ),
            const SizedBox(height: AppDimensions.paddingL),

            Text(
              'Error al procesar',
              style: AppTextStyles.heading2,
            ),
            const SizedBox(height: AppDimensions.paddingS),

            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.paddingM),
              child: Text(
                _errorMessage,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            const SizedBox(height: AppDimensions.paddingXL),

            // Botones de acción
            Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    text: 'Volver',
                    icon: Icons.arrow_back_rounded,
                    onPressed: _navigateToHome,
                  ),
                ),
                const SizedBox(width: AppDimensions.paddingM),
                Expanded(
                  child: PrimaryButton(
                    text: 'Reintentar',
                    icon: Icons.refresh_rounded,
                    onPressed: () {
                      setState(() {
                        _hasError = false;
                        _isProcessing = true;
                        _progress = 0;
                      });
                      _startProcessing();
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _startProcessing() async {
    if (_isCancelled || !mounted) return;

    final userId = UserIdService.instance.userId;
    debugPrint('🆔 UserId: $userId');

    try {
      ApiResponse response;

      if (isAudioMode) {
        response = await _processAudio(userId);
      } else {
        response = await _processText(userId);
      }

      if (_isCancelled || !mounted) return;

      if (response.isLimitReached) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => LimitReachedScreen(
              message: response.limitMessage ?? 'Límite alcanzado',
              userId: response.userId,
            ),
          ),
        );
        return;
      }

      if (response.success) {
        await _saveAndNavigate(response, widget.patientName);
      } else {
        _showError(response.error ?? AppStrings.errorGeneral);
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Error en _startProcessing: $e');
      debugPrint('📚 StackTrace: $stackTrace');
      if (!_isCancelled && mounted) {
        _showError(e.toString());
      }
    }
  }

  Future<ApiResponse> _processAudio(String userId) async {
    final steps = _audioSteps;

    // Paso 1: Subiendo audio
    _updateStepProgress(steps[0]);
    await _simulateProgress(steps[0]);

    if (_isCancelled) return ApiResponse.error('Cancelado', userId: userId);

    final file = File(widget.audioPath!);
    if (!await file.exists()) {
      return ApiResponse.error(AppStrings.errorFileNotFound, userId: userId);
    }

    // Paso 2: Transcribiendo
    _updateStepProgress(steps[1]);

    // Llamada real al API
    final response = await ApiService.instance.sendAudio(
      audioFile: file,
      userId: userId,
    );

    if (!response.success) {
      return response;
    }

    // Paso 3 y 4: Analizando y Generando
    for (int i = 2; i < steps.length; i++) {
      _updateStepProgress(steps[i]);
      await _simulateProgress(steps[i], duration: 500);
    }

    return response;
  }

  Future<ApiResponse> _processText(String userId) async {
    final steps = _textSteps;

    // Paso 1: Preparando
    _updateStepProgress(steps[0]);
    await _simulateProgress(steps[0]);

    if (_isCancelled) return ApiResponse.error('Cancelado', userId: userId);

    // Paso 2: Analizando (llamada real)
    _updateStepProgress(steps[1]);

    final response = await ApiService.instance.sendText(
      text: widget.inputText!,
      userId: userId,
    );

    if (!response.success) {
      return response;
    }

    // Paso 3: Generando informe
    _updateStepProgress(steps[2]);
    await _simulateProgress(steps[2], duration: 500);

    return response;
  }

  void _updateStepProgress(ProcessStep step) {
    if (mounted && !_isCancelled) {
      setState(() {
        _currentStep = step.label;
        _progress = step.startProgress;
      });
    }
  }

  Future<void> _simulateProgress(ProcessStep step, {int duration = 800}) async {
    final startProgress = step.startProgress;
    final endProgress = step.endProgress;
    final steps = 10;
    final stepDuration = duration ~/ steps;
    final progressIncrement = (endProgress - startProgress) / steps;

    for (int i = 0; i < steps; i++) {
      if (_isCancelled) return;
      await Future.delayed(Duration(milliseconds: stepDuration));
      if (mounted) {
        setState(() {
          _progress =
              (startProgress + (progressIncrement * (i + 1))).clamp(0.0, 1.0);
        });
      }
    }
  }

  void _showError(String message) {
    if (mounted) {
      HapticFeedback.heavyImpact();
      setState(() {
        _hasError = true;
        _errorMessage = message;
        _isProcessing = false;
      });
    }
  }

  Future<void> _saveAndNavigate(ApiResponse response, String? patientName) async {
    final settings = context.read<SettingsProvider>();

    final consultation = Consultation(
      type: isAudioMode ? ConsultationType.audio : ConsultationType.text,
      audioPath: widget.audioPath,
      inputText: widget.inputText,
      transcript: response.transcript,
      analysis: response.analysis,
      formattedOutput: response.formattedOutput,
      confidence: response.confidence,
      headerText: settings.getHeaderText(),
      signatureText: settings.getSignatureText(),
      patientName: patientName,
    );

    // Guardar en base de datos
    await context.read<ConsultationProvider>().addConsultation(consultation);

    if (mounted && !_isCancelled) {
      HapticFeedback.mediumImpact();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ResultScreen(consultation: consultation),
        ),
      );
    }
  }

  Future<String?> _showPatientNameDialog() async {
    final controller = TextEditingController();

    return await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusXXL),
        ),
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.cardBg,
                AppColors.cardBg.withOpacity(0.95),
              ],
            ),
            borderRadius: BorderRadius.circular(AppDimensions.radiusXXL),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.1),
                blurRadius: 40,
                spreadRadius: 5,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.paddingXL),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icono con animación
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.elasticOut,
                  builder: (context, value, child) {
                    return Transform.scale(
                      scale: value,
                      child: child,
                    );
                  },
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.3),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                ),
                
                const SizedBox(height: Spacing.xl),
                
                // Título
                Text(
                  'Nombre del Paciente',
                  style: AppTextStyles.heading2.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                
                const SizedBox(height: Spacing.sm),
                
                // Subtítulo
                Text(
                  'Ingresa el nombre para identificar este informe',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textTertiary,
                  ),
                  textAlign: TextAlign.center,
                ),
                
                const SizedBox(height: Spacing.xxl),
                
                // Campo de texto mejorado
                TextField(
                  controller: controller,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Ej: Juan Pérez González',
                    hintStyle: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textTertiary,
                    ),
                    prefixIcon: Container(
                      margin: const EdgeInsets.all(Spacing.sm),
                      padding: const EdgeInsets.all(Spacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(Spacing.sm),
                      ),
                      child: Icon(
                        Icons.edit_outlined,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    filled: true,
                    fillColor: AppColors.inputBackground,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                      borderSide: BorderSide(
                        color: AppColors.borderLight.withOpacity(0.5),
                        width: 1,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 2,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: Spacing.lg,
                      vertical: Spacing.lg,
                    ),
                  ),
                  onSubmitted: (value) {
                    final name = value.trim();
                    if (name.isNotEmpty) {
                      Navigator.pop(context, name);
                    }
                  },
                ),
                
                const SizedBox(height: Spacing.xxl),
                
                // Botones
                Row(
                  children: [
                    // Botón Cancelar
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context, null),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                          side: BorderSide(
                            color: AppColors.borderLight,
                            width: 1.5,
                          ),
                          padding: const EdgeInsets.symmetric(
                            vertical: Spacing.lg,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                          ),
                        ),
                        child: Text(
                          'Cancelar',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    
                    const SizedBox(width: Spacing.md),
                    
                    // Botón Continuar (con gradiente)
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            final name = controller.text.trim();
                            if (name.isEmpty) {
                              Navigator.pop(context, null);
                            } else {
                              Navigator.pop(context, name);
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            padding: const EdgeInsets.symmetric(
                              vertical: Spacing.lg,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Continuar',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: Spacing.sm),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCancelDialog() {
    HapticFeedback.lightImpact();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusXXL),
        ),
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.warning.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.warning,
                size: 22,
              ),
            ),
            const SizedBox(width: AppDimensions.paddingS),
            const Expanded(
              child: Text('¿Cancelar procesamiento?'),
            ),
          ],
        ),
        content: Text(
          'Se perderá el progreso actual y tendrás que volver a empezar.',
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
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
              _cancelAndNavigate();
            },
            child: const Text(
              'Cancelar',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  void _cancelAndNavigate() {
    _isCancelled = true;
    _navigateToHome();
  }

  void _navigateToHome() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const HomeScreen()),
      (route) => false,
    );
  }
}

/// Modelo para pasos del proceso
class ProcessStep {
  final String label;
  final double startProgress;
  final double endProgress;

  ProcessStep(this.label, this.startProgress, this.endProgress);
}
