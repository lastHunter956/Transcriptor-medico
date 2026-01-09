import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../config/theme.dart';
import '../config/constants.dart';
import '../services/audio_service.dart';
import '../widgets/custom_card.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/patient_name_dialog.dart';
import 'recording_screen.dart';
import 'processing_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOut),
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: CustomScrollView(
            slivers: [
              // AppBar personalizado
              SliverToBoxAdapter(
                child: _buildHeader(),
              ),

              // Contenido principal
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.screenMargin,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: Spacing.lg),

                      // Saludo
                      _buildGreeting(),

                      const SizedBox(height: Spacing.xxxl),

                      // Opciones de entrada
                      _buildOptions(),

                      const SizedBox(height: Spacing.xxl),

                      // Tip informativo
                      _buildInfoTip(),

                      const SizedBox(height: Spacing.huge),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screenMargin,
        vertical: Spacing.lg,
      ),
      child: Row(
        children: [
          // Logo y título
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Transcripción',
                  style: AppTextStyles.heading1.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Médica',
                  style: AppTextStyles.heading1.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),

          // Botones de acción
          Row(
            children: [
              _buildHeaderButton(
                icon: Icons.history_rounded,
                onTap: () => _navigateToHistory(context),
              ),
              const SizedBox(width: Spacing.sm),
              _buildHeaderButton(
                icon: Icons.settings_rounded,
                onTap: () => _navigateToSettings(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            boxShadow: AppShadows.cardShadowLight,
          ),
          child: Icon(
            icon,
            color: AppColors.textSecondary,
            size: 22,
          ),
        ),
      ),
    );
  }

  Widget _buildGreeting() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.paddingL),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
        boxShadow: AppShadows.cardShadowLight,
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: AppDimensions.paddingM),

          // Texto de saludo
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '¡Hola, Doctor!',
                  style: AppTextStyles.heading3,
                ),
                const SizedBox(height: 2),
                Text(
                  '¿Cómo vas a crear el informe hoy?',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Opción: Grabar Audio
        OptionCard(
          title: 'Grabar Audio',
          subtitle: 'Dicta tu informe en voz',
          icon: Icons.mic_none_rounded,
          isHighlighted: true,
          animationDelay: 100,
          onTap: () => _handleRecordAudio(context),
        ),

        // Opción: Seleccionar Audio
        OptionCard(
          title: 'Seleccionar Audio',
          subtitle: 'Sube un archivo de audio',
          icon: Icons.audio_file_rounded,
          animationDelay: 180,
          onTap: () => _handleSelectAudio(context),
        ),

        // Opción: Escribir Texto
        OptionCard(
          title: 'Escribir Texto',
          subtitle: 'Escribe o pega el texto',
          icon: Icons.edit_note_rounded,
          animationDelay: 260,
          onTap: () => _handleWriteText(context),
        ),
      ],
    );
  }

  Widget _buildInfoTip() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.paddingM),
      decoration: BoxDecoration(
        color: AppColors.info.withOpacity(0.08),
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        border: Border.all(
          color: AppColors.info.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.info.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lightbulb_outline_rounded,
              color: AppColors.info,
              size: 18,
            ),
          ),
          const SizedBox(width: AppDimensions.paddingS),
          Expanded(
            child: Text(
              'Los audios son procesados con IA para mayor precisión en la transcripción',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.info,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToHistory(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const HistoryScreen()),
    );
  }

  void _navigateToSettings(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SettingsScreen()),
    );
  }

  Future<void> _handleRecordAudio(BuildContext context) async {
    // Verificar permisos de micrófono
    final status = await Permission.microphone.status;

    if (status.isDenied) {
      final result = await Permission.microphone.request();
      if (!result.isGranted) {
        if (context.mounted) {
          _showPermissionDialog(context);
        }
        return;
      }
    } else if (status.isPermanentlyDenied) {
      if (context.mounted) {
        _showPermissionDialog(context);
      }
      return;
    }

    if (context.mounted) {
      Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              const RecordingScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.1, 0),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                )),
                child: child,
              ),
            );
          },
          transitionDuration: const Duration(milliseconds: 300),
        ),
      );
    }
  }

  Future<void> _handleSelectAudio(BuildContext context) async {
    try {
      // Solicitar permisos si es necesario
      if (Platform.isAndroid) {
        final status = await Permission.audio.status;
        if (status.isDenied) {
          await Permission.audio.request();
        }
      }

      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: AppConstants.supportedAudioFormats,
      );

      if (result != null && result.files.single.path != null) {
        final filePath = result.files.single.path!;
        final file = File(filePath);

        // Validar que el archivo existe
        if (!await file.exists()) {
          if (context.mounted) {
            _showErrorToast(AppStrings.errorFileNotFound);
          }
          return;
        }

        // Copiar archivo al directorio de la app
        final savedPath = await AudioService.instance.saveSelectedFile(file);

        if (context.mounted) {
          // Solicitar nombre del paciente si está habilitado
          final (shouldContinue, patientName) = await showPatientNameDialogAndContinue(context);
          
          if (!shouldContinue || !context.mounted) return;
          
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ProcessingScreen(
                audioPath: savedPath,
                isFromRecording: false,
                patientName: patientName,
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        _showErrorToast(AppStrings.errorGeneral);
      }
    }
  }

  void _handleWriteText(BuildContext context) {
    final textController = TextEditingController();
    // Guardar el contexto de HomeScreen para usarlo después
    final homeContext = context;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _buildTextInputSheet(sheetContext, textController, homeContext),
    );
  }

  Widget _buildTextInputSheet(
      BuildContext sheetContext, TextEditingController controller, BuildContext homeContext) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusXXL),
        ),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.paddingXL),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderLight,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.paddingXL),

              // Título
              Text(
                'Escribir Texto',
                style: AppTextStyles.heading2,
              ),
              const SizedBox(height: Spacing.sm),
              Text(
                'Escribe o pega la información médica que deseas analizar',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
              const SizedBox(height: AppDimensions.paddingL),

              // Campo de texto
              MultilineTextField(
                controller: controller,
                hintText: 'Paciente presenta dolor abdominal...',
                minLines: 5,
                maxLines: 10,
                maxLength: 5000,
                autofocus: true,
              ),
              const SizedBox(height: AppDimensions.paddingL),

              // Botones
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      text: 'Cancelar',
                      onPressed: () => Navigator.pop(sheetContext),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.paddingM),
                  Expanded(
                    flex: 2,
                    child: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: controller,
                      builder: (context, value, child) {
                        final isValid = value.text.trim().isNotEmpty;
                        return PrimaryButton(
                          text: 'Analizar',
                          icon: Icons.send_rounded,
                          onPressed: isValid
                              ? () {
                                  final text = controller.text.trim();
                                  Navigator.pop(sheetContext);
                                  // Usar homeContext (el de HomeScreen) que sí estará mounted
                                  _navigateToTextProcessing(
                                    homeContext,
                                    text,
                                  );
                                }
                              : null,
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Spacing.lg),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _navigateToTextProcessing(BuildContext context, String text) async {
    debugPrint('🚀 _navigateToTextProcessing: Iniciando...');
    // Solicitar nombre del paciente si está habilitado
    final (shouldContinue, patientName) = await showPatientNameDialogAndContinue(context);
    
    debugPrint('🚀 Después del diálogo: shouldContinue=$shouldContinue, patientName=$patientName');
    debugPrint('🚀 context.mounted: ${context.mounted}');
    
    if (!shouldContinue) {
      debugPrint('❌ Usuario canceló el diálogo');
      return;
    }
    
    if (!context.mounted) {
      debugPrint('❌ Context no está mounted');
      return;
    }
    
    debugPrint('✅ Navegando a ProcessingScreen...');
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProcessingScreen(
          inputText: text,
          patientName: patientName,
        ),
      ),
    );
  }

  void _showPermissionDialog(BuildContext context) {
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
                Icons.mic_off_rounded,
                color: AppColors.warning,
                size: 22,
              ),
            ),
            const SizedBox(width: AppDimensions.paddingS),
            const Expanded(
              child: Text(AppStrings.microphonePermissionTitle),
            ),
          ],
        ),
        content: Text(
          AppStrings.microphonePermissionMessage,
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppStrings.cancel,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text(AppStrings.goToSettings),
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
