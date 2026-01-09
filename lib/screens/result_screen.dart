import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';

import '../config/theme.dart';
import '../config/constants.dart';
import '../models/consultation.dart';
import '../models/header_config.dart';
import '../providers/consultation_provider.dart';
import '../providers/settings_provider.dart';
import '../services/pdf_service.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_card.dart';
import 'home_screen.dart';

class ResultScreen extends StatefulWidget {
  final Consultation consultation;

  const ResultScreen({
    super.key,
    required this.consultation,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with SingleTickerProviderStateMixin {
  late Consultation _consultation;
  late TextEditingController _analysisController;
  late TextEditingController _nameController;
  late TabController _tabController;
  bool _isEditMode = false;
  bool _hasUnsavedChanges = false;
  bool _isGeneratingPdf = false;

  @override
  void initState() {
    super.initState();
    _consultation = widget.consultation;
    // Usar formattedOutput para el editor del Informe Radiológico
    _analysisController = TextEditingController(
      text: _stripHtmlTagsStatic(_consultation.formattedOutput),
    );
    _nameController = TextEditingController(
      text: _consultation.patientName ?? '',
    );
    _analysisController.addListener(_onContentChanged);
    _nameController.addListener(_onContentChanged);
    _tabController = TabController(length: 2, vsync: this);
  }

  /// Versión estática para usar en initState
  static String _stripHtmlTagsStatic(String htmlText) {
    return htmlText
        .replaceAll(RegExp(r'<b>|</b>'), '')
        .replaceAll(RegExp(r'<i>|</i>'), '')
        .replaceAll(RegExp(r'<strong>|</strong>'), '')
        .replaceAll(RegExp(r'<em>|</em>'), '')
        .replaceAll(RegExp(r'<br\s*/?>'), '\n')
        .replaceAll(RegExp(r'<[^>]*>'), '');
  }

  @override
  void dispose() {
    _analysisController.dispose();
    _nameController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _onContentChanged() {
    final cleanFormattedOutput = _stripHtmlTags(_consultation.formattedOutput);
    final hasAnalysisChanges = _analysisController.text != cleanFormattedOutput;
    final hasNameChanges = _nameController.text.trim() !=
        (_consultation.patientName ?? '');

    final hasChanges = hasAnalysisChanges || hasNameChanges;
    
    if (hasChanges != _hasUnsavedChanges) {
      setState(() => _hasUnsavedChanges = hasChanges);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          // Tab bar
          _buildTabBar(),

          // Contenido con tabs
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildAnalysisTab(),
                _buildTranscriptionTab(),
              ],
            ),
          ),

          // Botón inferior
          _buildBottomAction(),
        ],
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
        'Resultado',
        style: AppTextStyles.heading2,
      ),
      actions: [
        // Editar
        IconButton(
          icon: Icon(
            _isEditMode ? Icons.edit_off_rounded : Icons.edit_rounded,
            color: _isEditMode ? AppColors.primary : AppColors.textSecondary,
          ),
          onPressed: _toggleEditMode,
          tooltip: 'Editar',
        ),
        // Copiar
        IconButton(
          icon: const Icon(Icons.copy_rounded, color: AppColors.textSecondary),
          onPressed: _copyAll,
          tooltip: 'Copiar',
        ),
        // Compartir
        IconButton(
          icon: const Icon(Icons.ios_share_rounded,
              color: AppColors.textSecondary),
          onPressed: _shareText,
          tooltip: 'Compartir',
        ),
        // PDF
        IconButton(
          icon: _isGeneratingPdf
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.textSecondary,
                  ),
                )
              : const Icon(Icons.picture_as_pdf_rounded,
                  color: AppColors.textSecondary),
          onPressed: _isGeneratingPdf ? null : _generateAndSharePdf,
          tooltip: 'Exportar PDF',
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screenMargin,
        vertical: Spacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.chipBackground,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(AppDimensions.radiusM - 2),
          boxShadow: AppShadows.cardShadowLight,
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorPadding: const EdgeInsets.all(4),
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.textSecondary,
        labelStyle: AppTextStyles.button.copyWith(fontSize: 14),
        dividerColor: Colors.transparent,
        tabs: const [
          Tab(text: 'Informe'),
          Tab(text: 'Transcripción'),
        ],
      ),
    );
  }

  Widget _buildAnalysisTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.screenMargin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cabecera (si existe)
          if (_consultation.headerText != null &&
              _consultation.headerText!.isNotEmpty)
            _buildHeaderSection(),

          // Nombre del Paciente (Editable)
          if (_consultation.patientName != null &&
              _consultation.patientName!.isNotEmpty)
            _buildPatientNameSection(),

          // Card de hallazgos principales
          if (_consultation.confidence != null) _buildHighlightsCard(),

          // Análisis médico completo
          _buildAnalysisCard(),

          // Firma (si existe)
          if (_consultation.signatureText != null &&
              _consultation.signatureText!.isNotEmpty)
            _buildSignatureSection(),

          const SizedBox(height: Spacing.huge),
        ],
      ),
    );
  }

  Widget _buildTranscriptionTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.screenMargin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Info de tipo
          Row(
            children: [
              Icon(
                _consultation.type == ConsultationType.audio
                    ? Icons.mic_rounded
                    : Icons.text_snippet_rounded,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: Spacing.sm),
              Text(
                _consultation.type == ConsultationType.audio
                    ? 'Transcripción de audio'
                    : 'Texto original',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: Spacing.lg),

          // Card de transcripción
          CustomCard(
            enableAnimation: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Texto transcrito',
                        style: AppTextStyles.heading3,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, size: 20),
                      color: AppColors.textTertiary,
                      onPressed: () =>
                          _copyText(_consultation.transcript, 'Transcripción'),
                    ),
                  ],
                ),
                const Divider(height: Spacing.xl),
                SelectableText(
                  _consultation.transcript,
                  style: AppTextStyles.bodyMedium.copyWith(
                    height: 1.6,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: Spacing.huge),
        ],
      ),
    );
  }

  Widget _buildHeaderSection() {
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');

    return Container(
      margin: const EdgeInsets.only(bottom: Spacing.lg),
      padding: const EdgeInsets.all(Spacing.lg),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(
            color: AppColors.primary,
            width: 3,
          ),
        ),
        color: AppColors.primary.withOpacity(0.03),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _consultation.headerText!,
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: Spacing.sm),
          Text(
            dateFormat.format(_consultation.timestamp),
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightsCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: Spacing.lg),
      child: CustomCard(
        enableAnimation: false,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(Spacing.sm),
                  ),
                  child: const Icon(
                    Icons.insights_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: Spacing.md),
                Expanded(
                  child: Text(
                    'Estado del Análisis',
                    style: AppTextStyles.heading3,
                  ),
                ),
                ConfidenceBadge(
                  confidence: _consultation.confidence! * 100,
                ),
              ],
            ),
            const SizedBox(height: Spacing.lg),
            const Divider(height: 1),
            const SizedBox(height: Spacing.lg),

            // Contenido del analysis con HTML parseado
            SelectableText.rich(
              _parseHtmlToTextSpan(_consultation.analysis),
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalysisCard() {
    return CustomCard(
      enableAnimation: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(Spacing.sm),
                ),
                child: const Icon(
                  Icons.assignment_rounded,
                  color: AppColors.success,
                  size: 20,
                ),
              ),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Text(
                  'Informe Radiológico',
                  style: AppTextStyles.heading3,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.copy_rounded, size: 20),
                color: AppColors.textTertiary,
                onPressed: () =>
                    _copyText(_consultation.formattedOutput, 'Informe'),
              ),
            ],
          ),
          const SizedBox(height: Spacing.lg),
          const Divider(height: 1),
          const SizedBox(height: Spacing.lg),

          // Contenido editable o con HTML parseado
          _isEditMode
              ? TextField(
                  controller: _analysisController,
                  maxLines: null,
                  style: AppTextStyles.bodyMedium.copyWith(height: 1.6),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.inputBackground,
                    border: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusM),
                      borderSide:
                          const BorderSide(color: AppColors.primary, width: 2),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusM),
                      borderSide:
                          const BorderSide(color: AppColors.primary, width: 2),
                    ),
                    contentPadding: const EdgeInsets.all(Spacing.lg),
                  ),
                )
              : SelectableText.rich(
                  _parseHtmlToTextSpan(_consultation.formattedOutput),
                  style: AppTextStyles.bodyMedium.copyWith(height: 1.6),
                ),
        ],
      ),
    );
  }

  Widget _buildSignatureSection() {
    return Container(
      margin: const EdgeInsets.only(top: Spacing.lg),
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.lg,
        vertical: Spacing.md,
      ),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.borderLight, width: 1),
        ),
      ),
      child: Row(
        children: [
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _consultation.signatureText!,
                style: AppTextStyles.bodySmall.copyWith(
                  fontStyle: FontStyle.italic,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.right,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomAction() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.screenMargin),
      decoration: BoxDecoration(
        color: AppColors.scaffoldBg,
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: _hasUnsavedChanges
            ? PrimaryButton(
                text: 'Guardar Cambios',
                icon: Icons.save_rounded,
                onPressed: _saveChanges,
              )
            : PrimaryButton(
                text: 'Nueva Consulta',
                icon: Icons.add_rounded,
                onPressed: _navigateToHome,
              ),
      ),
    );
  }

  void _toggleEditMode() {
    HapticFeedback.lightImpact();
    setState(() {
      _isEditMode = !_isEditMode;
      if (!_isEditMode && _hasUnsavedChanges) {
        _showUnsavedChangesDialog();
      }
    });
  }

  void _showUnsavedChangesDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusXXL),
        ),
        title: const Text('Cambios sin guardar'),
        content: Text(
          '¿Deseas guardar los cambios realizados?',
          style:
              AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _analysisController.text =
                    _stripHtmlTags(_consultation.formattedOutput);
                _nameController.text = _consultation.patientName ?? '';
                _hasUnsavedChanges = false;
              });
            },
            child: Text(
              'Descartar',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _saveChanges();
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveChanges() async {
    // El usuario edita el formattedOutput (Informe Radiológico) y el nombre
    final updatedConsultation = _consultation.copyWith(
      formattedOutput: _analysisController.text,
      patientName: _nameController.text.trim().isEmpty ? null : _nameController.text.trim(),
    );

    await context
        .read<ConsultationProvider>()
        .updateConsultation(updatedConsultation);

    setState(() {
      _consultation = updatedConsultation;
      _hasUnsavedChanges = false;
      _isEditMode = false;
    });

    _showSuccessToast(AppStrings.toastAnalysisUpdated);
  }



  Widget _buildPatientNameSection() {
    return Container(
      margin: const EdgeInsets.only(bottom: Spacing.lg),
      child: CustomCard(
        enableAnimation: false,
        padding: const EdgeInsets.symmetric(
          horizontal: Spacing.lg,
          vertical: Spacing.md,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(Spacing.sm),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person_outline_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: Spacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Paciente',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                  _isEditMode
                      ? TextField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(vertical: 4),
                            border: InputBorder.none,
                            hintText: 'Nombre del paciente',
                          ),
                        )
                      : Text(
                          _consultation.patientName!,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _buildFormattedOutput({bool? includeTranscription}) {
    final settings = context.read<SettingsProvider>();
    final shouldIncludeTranscription =
        includeTranscription ?? settings.includeTranscriptionInCopy;
    final buffer = StringBuffer();

    // Incluir cabecera personalizada si existe
    if (_consultation.headerText != null &&
        _consultation.headerText!.isNotEmpty) {
      buffer.writeln(_consultation.headerText);
      buffer.writeln();
    }

    // Incluir nombre del paciente si existe
    if (_consultation.patientName != null &&
        _consultation.patientName!.isNotEmpty) {
      buffer.writeln('PACIENTE: ${_consultation.patientName}');
      buffer.writeln();
    }

    // Incluir fecha y hora si está configurado
    if (settings.headerConfig.includeDatetime) {
      final dateFormatter = DateFormat(settings.headerConfig.dateFormat);
      final dateToUse = settings.headerConfig.datetimeMode ==
              DateTimeMode.manual
          ? (settings.headerConfig.manualDatetime ?? _consultation.timestamp)
          : _consultation.timestamp;
      buffer.writeln('Fecha: ${dateFormatter.format(dateToUse)}');
      buffer.writeln();
    }

    if (shouldIncludeTranscription) {
      buffer.writeln('TRANSCRIPCIÓN:');
      buffer.writeln(_stripHtmlTags(_consultation.transcript));
      buffer.writeln();
    }

    buffer.writeln('INFORME RADIOLÓGICO:');
    buffer.writeln(_stripHtmlTags(_consultation.formattedOutput));

    if (_consultation.signatureText != null) {
      buffer.writeln();
      buffer.writeln(_consultation.signatureText);
    }

    return buffer.toString();
  }

  /// Elimina etiquetas HTML del texto para copiar
  String _stripHtmlTags(String htmlText) {
    return htmlText
        .replaceAll(RegExp(r'<b>|</b>'), '')
        .replaceAll(RegExp(r'<i>|</i>'), '')
        .replaceAll(RegExp(r'<strong>|</strong>'), '')
        .replaceAll(RegExp(r'<em>|</em>'), '')
        .replaceAll(RegExp(r'<br\s*/?>'), '\n')
        .replaceAll(RegExp(r'<[^>]*>'), '');
  }

  /// Parsea texto con etiquetas HTML a TextSpan para mostrar formato
  TextSpan _parseHtmlToTextSpan(String htmlText) {
    final List<InlineSpan> spans = [];
    final RegExp tagRegex =
        RegExp(r'<(b|i|strong|em)>(.*?)</\1>|([^<]+)', dotAll: true);

    final matches = tagRegex.allMatches(htmlText);

    for (final match in matches) {
      if (match.group(1) != null) {
        // Es una etiqueta con formato
        final tag = match.group(1)!;
        final content = match.group(2) ?? '';

        TextStyle style = AppTextStyles.bodyMedium.copyWith(height: 1.6);

        if (tag == 'b' || tag == 'strong') {
          style = style.copyWith(fontWeight: FontWeight.bold);
        } else if (tag == 'i' || tag == 'em') {
          style = style.copyWith(fontStyle: FontStyle.italic);
        }

        spans.add(TextSpan(text: content, style: style));
      } else if (match.group(3) != null) {
        // Es texto normal
        final content = match.group(3)!;
        if (content.isNotEmpty) {
          spans.add(TextSpan(
            text: content,
            style: AppTextStyles.bodyMedium.copyWith(height: 1.6),
          ));
        }
      }
    }

    // Si no hubo coincidencias, devolver el texto sin formato
    if (spans.isEmpty) {
      return TextSpan(
        text: htmlText,
        style: AppTextStyles.bodyMedium.copyWith(height: 1.6),
      );
    }

    return TextSpan(children: spans);
  }

  void _copyAll() {
    final text = _buildFormattedOutput();
    _copyText(text, 'Todo el contenido');
  }

  void _copyText(String text, String label) {
    // Eliminar etiquetas HTML antes de copiar
    final cleanText = _stripHtmlTags(text);
    Clipboard.setData(ClipboardData(text: cleanText));
    HapticFeedback.lightImpact();
    _showSuccessToast('$label copiado al portapapeles');
  }

  Future<void> _shareText() async {
    try {
      final text = _buildFormattedOutput();
      final cleanText = _stripHtmlTags(text);

      // En iOS necesitamos especificar la posición del popup
      final box = context.findRenderObject() as RenderBox?;

      await Share.share(
        cleanText,
        subject: 'Informe Radiológico',
        sharePositionOrigin:
            box != null ? box.localToGlobal(Offset.zero) & box.size : null,
      );
    } catch (e) {
      _showErrorToast('Error al compartir: $e');
    }
  }

  Future<void> _generateAndSharePdf() async {
    setState(() => _isGeneratingPdf = true);

    try {
      // Usar el método mejorado con Printing
      await PdfService.instance.generateAndSharePdf(_consultation);
    } catch (e) {
      _showErrorToast('Error al generar PDF: $e');
    } finally {
      if (mounted) {
        setState(() => _isGeneratingPdf = false);
      }
    }
  }

  void _navigateToHome() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const HomeScreen()),
      (route) => false,
    );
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
