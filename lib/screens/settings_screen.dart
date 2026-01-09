import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:intl/intl.dart';

import '../config/theme.dart';
import '../config/constants.dart';
import '../models/header_config.dart';
import '../providers/settings_provider.dart';
import '../services/audio_service.dart';
import '../widgets/custom_card.dart';
import 'signatures_manager_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _headerController = TextEditingController();
  bool _controllersInitialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initControllers();
    });
  }

  void _initControllers() {
    if (_controllersInitialized) return;
    final settings = context.read<SettingsProvider>();
    _headerController.text = settings.headerConfig.content;
    _controllersInitialized = true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_controllersInitialized) {
      final settings = context.read<SettingsProvider>();
      if (!settings.isLoading) {
        _initControllers();
      }
    }
  }

  @override
  void dispose() {
    _headerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: _buildAppBar(),
      body: Consumer<SettingsProvider>(
        builder: (context, settings, child) {
          // Actualizar el controller si el contenido ha cambiado y no está enfocado
          if (!_headerController.selection.isValid &&
              _headerController.text != settings.headerConfig.content) {
            _headerController.text = settings.headerConfig.content;
          }

          return ListView(
            padding: const EdgeInsets.all(AppDimensions.screenMargin),
            children: [
              // Sección: Personalización de Documento
              _buildSectionHeader('Personalización', Icons.edit_document),
              const SizedBox(height: Spacing.md),
              _buildHeaderCard(settings),
              const SizedBox(height: Spacing.md),
              _buildSignatureCard(settings),
              const SizedBox(height: Spacing.md),
              _buildPatientNameCard(settings),

              const SizedBox(height: Spacing.xl),

              // Sección: Configuración de Audio
              _buildSectionHeader('Audio', Icons.mic_rounded),
              const SizedBox(height: Spacing.md),
              _buildAudioCard(settings),

              const SizedBox(height: Spacing.xl),

              // Sección: General
              _buildSectionHeader('General', Icons.settings_rounded),
              const SizedBox(height: Spacing.md),
              _buildGeneralCard(settings),

              const SizedBox(height: Spacing.huge),
            ],
          );
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.scaffoldBg,
      elevation: 0,
      leading: IconButton(
        icon:
            const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text(
        'Ajustes',
        style: AppTextStyles.heading2,
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: AppColors.primary,
        ),
        const SizedBox(width: Spacing.sm),
        Text(
          title,
          style: AppTextStyles.heading3.copyWith(
            fontSize: 15,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildHeaderCard(SettingsProvider settings) {
    return CustomCard(
      enableAnimation: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Switch de cabecera
          _buildSettingRow(
            title: 'Cabecera personalizada',
            subtitle: 'Añade información al inicio del informe',
            trailing: Switch.adaptive(
              value: settings.headerConfig.enabled,
              onChanged: (value) {
                HapticFeedback.lightImpact();
                settings.toggleHeader(value);
              },
            ),
          ),

          // Opciones expandidas
          if (settings.headerConfig.enabled) ...[
            const SizedBox(height: Spacing.md),
            const Divider(height: 1),
            const SizedBox(height: Spacing.lg),

            // Campo de texto para cabecera
            _buildTextField(
              controller: _headerController,
              hint: 'Dr. Juan Pérez\nClínica Médica ABC\nEspecialista en...',
              maxLines: 4,
              onChanged: (value) => settings.updateHeaderContent(value),
            ),

            const SizedBox(height: Spacing.lg),

            // Checkbox fecha/hora
            _buildCheckboxRow(
              title: 'Incluir fecha y hora',
              value: settings.headerConfig.includeDatetime,
              onChanged: (value) => settings.toggleDatetime(value ?? false),
            ),

            // Opciones de fecha/hora
            if (settings.headerConfig.includeDatetime) ...[
              const SizedBox(height: Spacing.md),

              // Dropdown formato de fecha
              _buildDropdown<String>(
                label: 'Formato de fecha',
                value: settings.headerConfig.dateFormat,
                items: [
                  DropdownMenuItem(
                    value: AppConstants.dateFormatDMY,
                    child:
                        Text(_getDateFormatExample(AppConstants.dateFormatDMY)),
                  ),
                  DropdownMenuItem(
                    value: AppConstants.dateFormatMDY,
                    child:
                        Text(_getDateFormatExample(AppConstants.dateFormatMDY)),
                  ),
                  DropdownMenuItem(
                    value: AppConstants.dateFormatISO,
                    child:
                        Text(_getDateFormatExample(AppConstants.dateFormatISO)),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) settings.updateDateFormat(value);
                },
              ),

              const SizedBox(height: Spacing.lg),

              // Radio buttons modo hora
              Text(
                'Modo de fecha',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: Spacing.sm),
              _buildRadioOption<DateTimeMode>(
                title: 'Automática (al procesar)',
                value: DateTimeMode.automatic,
                groupValue: settings.headerConfig.datetimeMode,
                onChanged: (value) {
                  if (value != null) settings.updateDatetimeMode(value);
                },
              ),
              _buildRadioOption<DateTimeMode>(
                title: 'Manual',
                value: DateTimeMode.manual,
                groupValue: settings.headerConfig.datetimeMode,
                onChanged: (value) {
                  if (value != null) settings.updateDatetimeMode(value);
                },
              ),

              // Selector de fecha/hora manual
              if (settings.headerConfig.datetimeMode ==
                  DateTimeMode.manual) ...[
                const SizedBox(height: Spacing.sm),
                _buildDateTimeButton(settings),
              ],
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildSignatureCard(SettingsProvider settings) {
    return CustomCard(
      enableAnimation: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Switch de firma
          _buildSettingRow(
            title: 'Firma del documento',
            subtitle: 'Añade tu firma al final del informe',
            trailing: Switch.adaptive(
              value: settings.signatureEnabled,
              onChanged: (value) {
                HapticFeedback.lightImpact();
                settings.toggleSignature(value);
              },
            ),
          ),

          // Opciones de firma
          if (settings.signatureEnabled) ...[
            const SizedBox(height: Spacing.md),
            const Divider(height: 1),
            const SizedBox(height: Spacing.lg),

            // Dropdown de firmas
            if (settings.signatures.isNotEmpty) ...[
              _buildDropdown<String>(
                label: 'Seleccionar firma',
                value: settings.selectedSignature?.id,
                items: settings.signatures.map((sig) {
                  return DropdownMenuItem(
                    value: sig.id,
                    child: Text(sig.name),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    final signature = settings.signatures.firstWhere(
                      (s) => s.id == value,
                    );
                    settings.selectSignature(signature);
                  }
                },
              ),
              const SizedBox(height: Spacing.lg),
            ],

            // Botón administrar firmas
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _navigateToSignaturesManager(),
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: const Text('Administrar firmas'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  padding: const EdgeInsets.symmetric(vertical: Spacing.md),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPatientNameCard(SettingsProvider settings) {
    return CustomCard(
      enableAnimation: false,
      child: _buildSettingRow(
        title: 'Solicitar nombre del paciente',
        subtitle: 'Pedir nombre al crear cada informe',
        trailing: Switch.adaptive(
          value: settings.askForPatientName,
          onChanged: (value) {
            HapticFeedback.lightImpact();
            settings.toggleAskForPatientName(value);
          },
        ),
      ),
    );
  }

  Widget _buildAudioCard(SettingsProvider settings) {
    return CustomCard(
      enableAnimation: false,
      child: Column(
        children: [
          // Preview antes de enviar
          _buildSettingRow(
            title: 'Previsualizar audio',
            subtitle: 'Escuchar el audio antes de enviarlo',
            trailing: Switch.adaptive(
              value: settings.previewAudioEnabled,
              onChanged: (value) {
                HapticFeedback.lightImpact();
                settings.togglePreviewAudio(value);
              },
            ),
          ),

          const SizedBox(height: Spacing.md),
          const Divider(height: 1),
          const SizedBox(height: Spacing.lg),

          // Calidad de grabación
          _buildDropdown<String>(
            label: 'Calidad de grabación',
            value: settings.recordingQuality,
            items: const [
              DropdownMenuItem(
                value: AppConstants.qualityHigh,
                child: Text('Alta (mejor calidad)'),
              ),
              DropdownMenuItem(
                value: AppConstants.qualityMedium,
                child: Text('Media (recomendada)'),
              ),
              DropdownMenuItem(
                value: AppConstants.qualityLow,
                child: Text('Baja (menor tamaño)'),
              ),
            ],
            onChanged: (value) {
              if (value != null) settings.updateRecordingQuality(value);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildGeneralCard(SettingsProvider settings) {
    return CustomCard(
      enableAnimation: false,
      child: Column(
        children: [
          // Incluir transcripción al copiar
          _buildSettingRow(
            title: 'Incluir transcripción al copiar',
            subtitle: 'Al usar "Copiar todo" incluye la transcripción',
            trailing: Switch.adaptive(
              value: settings.includeTranscriptionInCopy,
              onChanged: (value) {
                HapticFeedback.lightImpact();
                settings.toggleIncludeTranscriptionInCopy(value);
              },
            ),
          ),

          const Divider(height: 1),

          // Limpiar caché
          _buildListTile(
            icon: Icons.cleaning_services_rounded,
            iconColor: AppColors.warning,
            title: 'Limpiar caché',
            subtitle: 'Eliminar archivos de audio antiguos',
            trailing: Icons.chevron_right_rounded,
            onTap: () => _confirmClearCache(),
          ),

          const Divider(height: 1),

          // Versión
          _buildListTile(
            icon: Icons.info_outline_rounded,
            iconColor: AppColors.textTertiary,
            title: 'Versión',
            subtitle: null,
            trailing: null,
            trailingText: '1.0.0',
          ),
        ],
      ),
    );
  }

  // ============ HELPERS ============

  Widget _buildSettingRow({
    required String title,
    required String subtitle,
    required Widget trailing,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ),
        trailing,
      ],
    );
  }

  Widget _buildCheckboxRow({
    required String title,
    required bool value,
    required ValueChanged<bool?> onChanged,
  }) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(Spacing.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                value: value,
                onChanged: onChanged,
                activeColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(width: Spacing.md),
            Text(
              title,
              style: AppTextStyles.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRadioOption<T>({
    required String title,
    required T value,
    required T groupValue,
    required ValueChanged<T?> onChanged,
  }) {
    return InkWell(
      onTap: () => onChanged(value),
      borderRadius: BorderRadius.circular(Spacing.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Radio<T>(
                value: value,
                groupValue: groupValue,
                onChanged: onChanged,
                activeColor: AppColors.primary,
              ),
            ),
            const SizedBox(width: Spacing.md),
            Text(
              title,
              style: AppTextStyles.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: AppTextStyles.bodyMedium,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.textTertiary,
        ),
        filled: true,
        fillColor: AppColors.inputBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.all(Spacing.md),
      ),
    );
  }

  Widget _buildDropdown<T>({
    required String label,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: Spacing.sm),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
          decoration: BoxDecoration(
            color: AppColors.inputBackground,
            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              items: items,
              onChanged: onChanged,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textPrimary,
              ),
              dropdownColor: AppColors.cardBg,
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
              icon: const Icon(
                Icons.expand_more_rounded,
                color: AppColors.textTertiary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateTimeButton(SettingsProvider settings) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => _selectDateTime(settings),
        icon: const Icon(Icons.calendar_today_rounded, size: 18),
        label: Text(
          settings.headerConfig.manualDatetime != null
              ? DateFormat(settings.headerConfig.dateFormat)
                  .format(settings.headerConfig.manualDatetime!)
              : 'Seleccionar fecha y hora',
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.borderLight),
          padding: const EdgeInsets.symmetric(vertical: Spacing.md),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          ),
        ),
      ),
    );
  }

  Widget _buildListTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String? subtitle,
    IconData? trailing,
    String? trailingText,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Spacing.md),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(Spacing.sm),
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(width: Spacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: AppTextStyles.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            if (trailing != null)
              Icon(trailing, color: AppColors.textTertiary, size: 20),
            if (trailingText != null)
              Text(
                trailingText,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _getDateFormatExample(String format) {
    final now = DateTime.now();
    return DateFormat(format).format(now);
  }

  Future<void> _selectDateTime(SettingsProvider settings) async {
    final date = await showDatePicker(
      context: context,
      initialDate: settings.headerConfig.manualDatetime ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        settings.headerConfig.manualDatetime ?? DateTime.now(),
      ),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (time == null) return;

    final dateTime = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    settings.updateManualDatetime(dateTime);
  }

  void _confirmClearCache() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusXXL),
        ),
        title: Text(
          'Limpiar caché',
          style: AppTextStyles.heading3,
        ),
        content: Text(
          'Se eliminarán los archivos de audio con más de 30 días.',
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancelar',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final count = await AudioService.instance.cleanOldAudioFiles();
              _showSuccessToast('$count archivos eliminados');
            },
            child: Text(
              'Eliminar',
              style: TextStyle(color: AppColors.warning),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToSignaturesManager() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SignaturesManagerScreen()),
    );
    // Recargar firmas al volver
    if (mounted) {
      context.read<SettingsProvider>().loadSignatures();
    }
  }

  void _showSuccessToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: AppColors.success,
      textColor: Colors.white,
    );
  }
}
