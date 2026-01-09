import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../config/theme.dart';
import '../config/constants.dart';
import '../models/consultation.dart';
import '../providers/consultation_provider.dart';
import '../services/pdf_service.dart';
import '../widgets/loading_indicator.dart';
import '../widgets/custom_card.dart';
// custom_button no necesario aquí
import 'result_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: _buildAppBar(),
      body: Consumer<ConsultationProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: LoadingIndicator());
          }

          if (provider.isEmpty) {
            return _buildEmptyState();
          }

          return _buildConsultationsList(provider);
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
      title: AnimatedSwitcher(
        duration: AppAnimations.fast,
        child: _isSearching
            ? _buildSearchField()
            : Text(
                'Historial',
                key: const ValueKey('title'),
                style: AppTextStyles.heading2,
              ),
      ),
      actions: [
        IconButton(
          icon: Icon(
            _isSearching ? Icons.close_rounded : Icons.search_rounded,
            color: AppColors.textSecondary,
          ),
          onPressed: _toggleSearch,
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert_rounded,
              color: AppColors.textSecondary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusL),
          ),
          position: PopupMenuPosition.under,
          onSelected: _handleMenuAction,
          itemBuilder: (context) => [
            _buildPopupMenuItem(
              value: 'export',
              icon: Icons.file_download_outlined,
              text: 'Exportar todo',
              color: AppColors.textSecondary,
            ),
            _buildPopupMenuItem(
              value: 'clear',
              icon: Icons.delete_outline_rounded,
              text: 'Limpiar historial',
              color: AppColors.error,
            ),
          ],
        ),
      ],
    );
  }

  PopupMenuItem<String> _buildPopupMenuItem({
    required String value,
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: Spacing.md),
          Text(
            text,
            style: AppTextStyles.bodyMedium.copyWith(color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return Container(
      key: const ValueKey('search'),
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.chipBackground,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: TextField(
        controller: _searchController,
        focusNode: _searchFocusNode,
        style: AppTextStyles.bodyMedium,
        decoration: InputDecoration(
          hintText: 'Buscar en historial...',
          hintStyle: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textTertiary,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: AppColors.textTertiary,
            size: 20,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: Spacing.md,
            vertical: Spacing.sm,
          ),
        ),
        onChanged: (value) {
          context.read<ConsultationProvider>().setSearchQuery(value);
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.screenMargin),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: AppColors.chipBackground,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.history_rounded,
                size: 56,
                color: AppColors.textTertiary.withOpacity(0.5),
              ),
            ),
            const SizedBox(height: Spacing.xl),
            Text(
              'Sin consultas',
              style: AppTextStyles.heading3.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: Spacing.sm),
            Text(
              'Tus consultas médicas aparecerán aquí',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textTertiary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConsultationsList(ConsultationProvider provider) {
    return RefreshIndicator(
      onRefresh: () => provider.refresh(),
      color: AppColors.primary,
      child: ListView.builder(
        padding: const EdgeInsets.all(AppDimensions.screenMargin),
        itemCount: provider.consultations.length + 1, // +1 para el header
        itemBuilder: (context, index) {
          if (index == 0) {
            return _buildHeader(provider);
          }
          final consultation = provider.consultations[index - 1];
          return _buildConsultationCard(consultation, index - 1);
        },
      ),
    );
  }

  Widget _buildHeader(ConsultationProvider provider) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.lg),
      child: Row(
        children: [
          Text(
            '${provider.consultations.length} consulta${provider.consultations.length != 1 ? 's' : ''}',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
          const Spacer(),
          // Filtro Interactivo
          PopupMenuButton<dynamic>(
            position: PopupMenuPosition.under,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusL),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: Spacing.md,
                vertical: Spacing.xs,
              ),
              decoration: BoxDecoration(
                color: AppColors.chipBackground,
                borderRadius: BorderRadius.circular(AppDimensions.radiusS),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.sort_rounded,
                    size: 14,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: Spacing.xs),
                  Text(
                    _getFilterLabel(provider),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            itemBuilder: (context) => [
              // Sección de Ordenamiento
              const PopupMenuItem(
                enabled: false,
                height: 32,
                child: Text('ORDENAR POR', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
              ),
              CheckedPopupMenuItem<ConsultationSort>(
                value: ConsultationSort.newest,
                checked: provider.sort == ConsultationSort.newest,
                padding: EdgeInsets.zero,
                child: const Text('Más recientes'),
              ),
              CheckedPopupMenuItem<ConsultationSort>(
                value: ConsultationSort.oldest,
                checked: provider.sort == ConsultationSort.oldest,
                padding: EdgeInsets.zero,
                child: const Text('Más antiguos'),
              ),
              const PopupMenuDivider(),
              // Sección de Tipo
              const PopupMenuItem(
                enabled: false,
                height: 32,
                child: Text('FILTRAR POR', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
              ),
               CheckedPopupMenuItem<ConsultationFilter>(
                value: ConsultationFilter.all,
                checked: provider.filter == ConsultationFilter.all,
                padding: EdgeInsets.zero,
                child: const Text('Todos'),
              ),
              CheckedPopupMenuItem<ConsultationFilter>(
                value: ConsultationFilter.audio,
                checked: provider.filter == ConsultationFilter.audio,
                padding: EdgeInsets.zero,
                child: const Text('Solo Audio'),
              ),
              CheckedPopupMenuItem<ConsultationFilter>(
                value: ConsultationFilter.text,
                checked: provider.filter == ConsultationFilter.text,
                padding: EdgeInsets.zero,
                child: const Text('Solo Texto'),
              ),
            ],
            onSelected: (value) {
              if (value is ConsultationSort) {
                provider.setSort(value);
              } else if (value is ConsultationFilter) {
                provider.setFilter(value);
              }
            },
          ),
        ],
      ),
    );
  }


  String _getFilterLabel(ConsultationProvider provider) {
    if (provider.filter == ConsultationFilter.all) return 'Todos';
    if (provider.filter == ConsultationFilter.audio) return 'Audio';
    if (provider.filter == ConsultationFilter.text) return 'Texto';
    return 'Filtros';
  }

  Widget _buildConsultationCard(Consultation consultation, int index) {
    // Usar locale español 'es'
    final dateFormat = DateFormat('dd MMM yyyy', 'es');
    final timeFormat = DateFormat('HH:mm a', 'es');

    // Determinar si mostrar nombre del paciente o preview del informe
    final bool hasPatientName = consultation.patientName != null && 
                                 consultation.patientName!.isNotEmpty;
    
    final String displayText;
    if (hasPatientName) {
      // Mostrar nombre del paciente
      displayText = consultation.patientName!;
    } else {
      // Mostrar preview del informe (lógica existente)
      final rawPreview = consultation.formattedOutput.isNotEmpty
          ? consultation.formattedOutput
          : consultation.analysis;
      final cleanPreview = rawPreview
          .replaceAll(RegExp(r'<[^>]*>'), '') // Eliminar etiquetas HTML
          .replaceAll(RegExp(r'[#*]'), '') // Eliminar markdown
          .replaceAll(RegExp(r'\s+'), ' ') // Normalizar espacios
          .trim();
      displayText = cleanPreview.length > AppConstants.historyPreviewMaxChars
          ? '${cleanPreview.substring(0, AppConstants.historyPreviewMaxChars)}...'
          : cleanPreview;
    }

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 200 + (index * 50).clamp(0, 300)),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: child,
          ),
        );
      },
      child: Dismissible(
        key: Key(consultation.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: Spacing.xl),
          margin: const EdgeInsets.only(bottom: Spacing.md),
          decoration: BoxDecoration(
            color: AppColors.error,
            borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
          ),
          child: const Icon(
            Icons.delete_outline_rounded,
            color: Colors.white,
            size: 28,
          ),
        ),
        confirmDismiss: (direction) => _confirmDelete(consultation),
        onDismissed: (direction) => _deleteConsultation(consultation),
        child: Container(
          margin: const EdgeInsets.only(bottom: Spacing.md),
          child: CustomCard(
            enableAnimation: false,
            onTap: () => _openConsultation(consultation),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icono con indicador de tipo
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(Spacing.md),
                  ),
                  child: Icon(
                    consultation.type == ConsultationType.audio
                        ? Icons.mic_rounded
                        : Icons.text_snippet_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: Spacing.md),

                // Contenido
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              dateFormat.format(consultation.timestamp),
                              style: AppTextStyles.bodySmall.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            timeFormat.format(consultation.timestamp),
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                      const SizedBox(height: Spacing.xs),

                      // Nombre del paciente o preview del informe
                      Row(
                        children: [
                          if (hasPatientName) ...[
                            Icon(
                              Icons.person_outline_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: Spacing.xs),
                          ],
                          Expanded(
                            child: Text(
                              displayText,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: hasPatientName 
                                    ? AppColors.textPrimary 
                                    : AppColors.textSecondary,
                                fontWeight: hasPatientName 
                                    ? FontWeight.w600 
                                    : FontWeight.normal,
                                height: 1.4,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: Spacing.sm),

                      // Tags
                      Row(
                        children: [
                          _buildTag(
                            consultation.type == ConsultationType.audio
                                ? 'Audio'
                                : 'Texto',
                            AppColors.primary,
                          ),
                          if (consultation.confidence != null) ...[
                            const SizedBox(width: Spacing.sm),
                            _buildTag(
                              '${(consultation.confidence! * 100).toInt()}%',
                              AppColors.success,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                // Chevron
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textTertiary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(Spacing.xs),
      ),
      child: Text(
        text,
        style: AppTextStyles.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w500,
          fontSize: 11,
        ),
      ),
    );
  }

  void _toggleSearch() {
    HapticFeedback.lightImpact();
    setState(() {
      _isSearching = !_isSearching;
      if (_isSearching) {
        Future.delayed(AppAnimations.fast, () {
          _searchFocusNode.requestFocus();
        });
      } else {
        _searchController.clear();
        context.read<ConsultationProvider>().clearSearch();
      }
    });
  }

  void _handleMenuAction(String action) {
    HapticFeedback.lightImpact();
    switch (action) {
      case 'export':
        _exportAll();
        break;
      case 'clear':
        _confirmClearHistory();
        break;
    }
  }

  Future<void> _exportAll() async {
    final provider = context.read<ConsultationProvider>();
    if (provider.consultations.isEmpty) {
      _showErrorToast('No hay consultas para exportar');
      return;
    }

    // Mostrar indicador de carga
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
    );

    try {
      // Usar el método mejorado con Printing
      await PdfService.instance.generateAndShareHistoryPdf(
        provider.consultations,
      );

      // Cerrar el indicador de carga
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    } catch (e) {
      // Cerrar el indicador de carga si está abierto
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      _showErrorToast('Error al exportar historial: $e');
    }
  }

  void _confirmClearHistory() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusXXL),
        ),
        title: Text(
          '¿Limpiar historial?',
          style: AppTextStyles.heading3,
        ),
        content: Text(
          'Se eliminarán todas las consultas del historial. Esta acción no se puede deshacer.',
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
            onPressed: () {
              Navigator.pop(context);
              _clearHistory();
            },
            child: Text(
              'Eliminar',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _clearHistory() async {
    await context.read<ConsultationProvider>().deleteAllConsultations();
    _showSuccessToast('Historial eliminado');
  }

  Future<bool> _confirmDelete(Consultation consultation) async {
    HapticFeedback.mediumImpact();
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusXXL),
            ),
            title: Text(
              '¿Eliminar consulta?',
              style: AppTextStyles.heading3,
            ),
            content: Text(
              'Esta consulta se eliminará permanentemente.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  'Cancelar',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  'Eliminar',
                  style: TextStyle(color: AppColors.error),
                ),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _deleteConsultation(Consultation consultation) {
    context.read<ConsultationProvider>().deleteConsultation(consultation.id);
    _showSuccessToast('Consulta eliminada');
  }

  void _openConsultation(Consultation consultation) {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ResultScreen(consultation: consultation),
      ),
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
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: AppColors.error,
      textColor: Colors.white,
    );
  }
}
