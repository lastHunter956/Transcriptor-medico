import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../config/constants.dart';
import '../providers/settings_provider.dart';

/// Resultado del diálogo de nombre del paciente
class PatientNameResult {
  final bool cancelled;
  final String? name;
  
  const PatientNameResult({required this.cancelled, this.name});
  
  static const cancelledResult = PatientNameResult(cancelled: true);
  static PatientNameResult withName(String? name) => PatientNameResult(cancelled: false, name: name);
}

/// Muestra un diálogo para solicitar el nombre del paciente
/// Retorna PatientNameResult con cancelled=true si el usuario cancela
/// Retorna PatientNameResult con el nombre (puede ser null o vacío) si el usuario continúa
Future<PatientNameResult> showPatientNameDialogWithResult(BuildContext context) async {
  final settings = context.read<SettingsProvider>();
  
  // Si no está habilitada la opción, continuar sin nombre
  if (!settings.askForPatientName) {
    return PatientNameResult.withName(null);
  }

  final controller = TextEditingController();

  final result = await showModalBottomSheet<PatientNameResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => Container(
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
                  margin: const EdgeInsets.only(bottom: Spacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.borderLight,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.paddingXL),

              // Título
              Text(
                'Nombre del Paciente',
                style: AppTextStyles.heading2,
              ),
              const SizedBox(height: Spacing.sm),
              Text(
                'Ingresa el nombre para identificar este informe en el historial',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
              const SizedBox(height: AppDimensions.paddingL),

              // Campo de texto (usando prefixIcon para consistencia)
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
                  prefixIcon: Container(
                    margin: const EdgeInsets.all(Spacing.sm),
                    padding: const EdgeInsets.all(Spacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(Spacing.sm),
                    ),
                    child: Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                ),
                onSubmitted: (value) {
                  final name = value.trim();
                  Navigator.pop(sheetContext, PatientNameResult.withName(name.isEmpty ? null : name));
                },
              ),
              const SizedBox(height: AppDimensions.paddingXL),

              // Botones
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(sheetContext, PatientNameResult.cancelledResult),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: const BorderSide(color: AppColors.borderLight, width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: Spacing.lg),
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
                  const SizedBox(width: AppDimensions.paddingM),
                  Expanded(
                    flex: 2,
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
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.mediumImpact();
                              final name = controller.text.trim();
                              Navigator.pop(sheetContext, PatientNameResult.withName(name.isEmpty ? null : name));
                            },
                            splashColor: Colors.white.withOpacity(0.2),
                            highlightColor: Colors.white.withOpacity(0.1),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: Spacing.lg),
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
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Spacing.lg),
            ],
          ),
        ),
      ),
    ),
  );
  
  return result ?? PatientNameResult.cancelledResult;
}

/// Función simplificada - SOLO usar para obtener el nombre
/// NO usar para verificar si el usuario canceló
Future<String?> showPatientNameDialog(BuildContext context) async {
  final result = await showPatientNameDialogWithResult(context);
  // Si el usuario canceló, retornamos null para que el flujo no continúe
  // Si el usuario continuó (aunque sin nombre), se pasa null como nombre pero el flujo debe continuar
  return result.name;
}

/// Muestra el diálogo y retorna true si se debe continuar con el procesamiento
Future<(bool shouldContinue, String? patientName)> showPatientNameDialogAndContinue(BuildContext context) async {
  debugPrint('📝 showPatientNameDialogAndContinue: Iniciando...');
  final result = await showPatientNameDialogWithResult(context);
  debugPrint('📝 Resultado del diálogo: cancelled=${result.cancelled}, name=${result.name}');
  final shouldContinue = !result.cancelled;
  debugPrint('📝 shouldContinue: $shouldContinue');
  return (shouldContinue, result.name);
}
