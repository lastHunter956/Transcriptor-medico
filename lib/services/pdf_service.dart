import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/consultation.dart';

/// Servicio para generar documentos PDF
class PdfService {
  static final PdfService instance = PdfService._init();

  PdfService._init();

  /// Elimina etiquetas HTML y limpia caracteres especiales del texto
  String _stripHtmlTags(String? htmlText) {
    if (htmlText == null || htmlText.isEmpty) return '';

    String cleaned = htmlText
        // Eliminar etiquetas HTML comunes
        .replaceAll(RegExp(r'<b>|</b>'), '')
        .replaceAll(RegExp(r'<i>|</i>'), '')
        .replaceAll(RegExp(r'<strong>|</strong>'), '')
        .replaceAll(RegExp(r'<em>|</em>'), '')
        .replaceAll(RegExp(r'<br\s*/?>'), '\n')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        // Convertir viñetas Unicode a guiones simples
        .replaceAll('•', '-')
        .replaceAll('▪', '-')
        .replaceAll('▸', '-')
        .replaceAll('►', '-')
        .replaceAll('◦', '-')
        .replaceAll('‣', '-')
        .replaceAll('⁃', '-')
        // Limpiar caracteres problemáticos de codificación
        .replaceAll('Ã', '')
        .replaceAll('Â', '')
        .replaceAll('â€¢', '-')
        .replaceAll('â€"', '-')
        .replaceAll('â€"', '-')
        .replaceAll('â€™', "'")
        .replaceAll('â€œ', '"')
        .replaceAll('â€', '"')
        // Limpiar entidades HTML
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        // Limpiar espacios múltiples y líneas en blanco excesivas
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n');

    return cleaned.trim();
  }

  /// Genera un PDF a partir de una consulta médica
  Future<File> generatePdf(Consultation consultation) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => [
          // Cabecera personalizada
          if (consultation.headerText != null &&
              consultation.headerText!.isNotEmpty)
            _buildHeader(consultation),

          // Fecha de la consulta
          _buildDateSection(consultation),

          pw.SizedBox(height: 20),

          // Sección de Informe Radiológico (formattedOutput)
          _buildSection(
            title: 'Informe Radiológico',
            content: _stripHtmlTags(consultation.formattedOutput),
          ),

          // Confianza (si está disponible)
          if (consultation.confidence != null)
            pw.Container(
              margin: const pw.EdgeInsets.only(top: 10),
              child: pw.Text(
                'Confianza: ${(consultation.confidence! * 100).toStringAsFixed(1)}%',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontStyle: pw.FontStyle.italic,
                  color: PdfColors.grey600,
                ),
              ),
            ),

          pw.SizedBox(height: 30),

          // Firma personalizada
          if (consultation.signatureText != null &&
              consultation.signatureText!.isNotEmpty)
            _buildSignature(consultation.signatureText!),
        ],
      ),
    );

    // Guardar el archivo
    final outputDir = await getTemporaryDirectory();
    final file = File('${outputDir.path}/consulta_${consultation.id}.pdf');
    await file.writeAsBytes(await pdf.save());

    return file;
  }

  /// Construye la sección de cabecera
  pw.Widget _buildHeader(Consultation consultation) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.only(bottom: 15),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(
            color: PdfColors.grey300,
            width: 1,
          ),
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            consultation.headerText!,
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey800,
            ),
          ),
        ],
      ),
    );
  }

  /// Construye la sección de fecha
  pw.Widget _buildDateSection(Consultation consultation) {
    final dateFormatter = DateFormat('dd/MM/yyyy HH:mm');

    return pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(top: 10),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Fecha: ${dateFormatter.format(consultation.timestamp)}',
            style: pw.TextStyle(
              fontSize: 10,
              color: PdfColors.grey600,
            ),
          ),
          pw.Text(
            'Tipo: ${consultation.type == ConsultationType.audio ? 'Audio' : 'Texto'}',
            style: pw.TextStyle(
              fontSize: 10,
              color: PdfColors.grey600,
            ),
          ),
        ],
      ),
    );
  }

  /// Construye una sección con título y contenido
  pw.Widget _buildSection({
    required String title,
    required String content,
  }) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('#FF6B35'),
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Text(
            content,
            style: const pw.TextStyle(
              fontSize: 11,
              lineSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  /// Construye la sección de firma
  pw.Widget _buildSignature(String signatureText) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.only(top: 20),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(
            color: PdfColors.grey300,
            width: 1,
          ),
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.SizedBox(height: 15),
          pw.Text(
            signatureText,
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(
              fontSize: 10,
              fontStyle: pw.FontStyle.italic,
              color: PdfColors.grey700,
            ),
          ),
        ],
      ),
    );
  }

  /// Genera un PDF con múltiples consultas (para exportar historial)
  Future<File> generateHistoryPdf(List<Consultation> consultations) async {
    final pdf = pw.Document();

    // Página de portada
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => pw.Center(
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.Text(
                'Historial de Informes Radiológicos',
                style: pw.TextStyle(
                  fontSize: 28,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#FF6B35'),
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Text(
                'Total de consultas: ${consultations.length}',
                style: const pw.TextStyle(fontSize: 14),
              ),
              pw.SizedBox(height: 10),
              pw.Text(
                'Generado el: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
                style: pw.TextStyle(
                  fontSize: 12,
                  color: PdfColors.grey600,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    // Páginas con consultas
    for (final consultation in consultations) {
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          build: (context) => [
            _buildDateSection(consultation),
            pw.SizedBox(height: 20),
            _buildSection(
              title: 'Informe Radiológico',
              content: _stripHtmlTags(consultation.formattedOutput),
            ),
            pw.SizedBox(height: 30),
            pw.Divider(),
          ],
        ),
      );
    }

    // Guardar el archivo
    final outputDir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final file = File('${outputDir.path}/historial_$timestamp.pdf');
    await file.writeAsBytes(await pdf.save());

    return file;
  }

  /// Genera un PDF y lo comparte directamente usando Printing (mejor soporte iOS)
  Future<void> generateAndSharePdf(Consultation consultation) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => [
          if (consultation.headerText != null &&
              consultation.headerText!.isNotEmpty)
            _buildHeader(consultation),
          _buildDateSection(consultation),
          pw.SizedBox(height: 20),
          _buildSection(
            title: 'Informe Radiológico',
            content: _stripHtmlTags(consultation.formattedOutput),
          ),
          if (consultation.confidence != null)
            pw.Container(
              margin: const pw.EdgeInsets.only(top: 10),
              child: pw.Text(
                'Confianza: ${(consultation.confidence! * 100).toStringAsFixed(1)}%',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontStyle: pw.FontStyle.italic,
                  color: PdfColors.grey600,
                ),
              ),
            ),
          pw.SizedBox(height: 30),
          if (consultation.signatureText != null &&
              consultation.signatureText!.isNotEmpty)
            _buildSignature(consultation.signatureText!),
        ],
      ),
    );

    // Usar Printing para compartir (mejor soporte en iOS)
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename:
          'informe_${DateFormat('yyyyMMdd_HHmm').format(consultation.timestamp)}.pdf',
    );
  }

  /// Genera un PDF del historial y lo comparte usando Printing
  Future<void> generateAndShareHistoryPdf(
      List<Consultation> consultations) async {
    final pdf = pw.Document();

    // Página de portada
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => pw.Center(
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.Text(
                'Historial de Informes Radiológicos',
                style: pw.TextStyle(
                  fontSize: 28,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#FF6B35'),
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Text(
                'Total de consultas: ${consultations.length}',
                style: const pw.TextStyle(fontSize: 14),
              ),
              pw.SizedBox(height: 10),
              pw.Text(
                'Generado el: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
                style: pw.TextStyle(
                  fontSize: 12,
                  color: PdfColors.grey600,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    // Páginas con consultas
    for (final consultation in consultations) {
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          build: (context) => [
            _buildDateSection(consultation),
            pw.SizedBox(height: 20),
            _buildSection(
              title: 'Informe Radiológico',
              content: _stripHtmlTags(consultation.formattedOutput),
            ),
            pw.SizedBox(height: 30),
            pw.Divider(),
          ],
        ),
      );
    }

    // Usar Printing para compartir
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename:
          'historial_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.pdf',
    );
  }
}
