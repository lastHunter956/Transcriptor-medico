import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/constants.dart';
import '../models/header_config.dart';
import '../models/signature.dart';
import '../services/database_service.dart';
import '../services/api_service.dart';

/// Provider para manejar la configuración de la aplicación
class SettingsProvider extends ChangeNotifier {
  // Estado interno
  HeaderConfig _headerConfig = const HeaderConfig();
  bool _signatureEnabled = false;
  Signature? _selectedSignature;
  List<Signature> _signatures = [];
  bool _previewAudioEnabled = false;
  String _apiUrl = '';
  String _recordingQuality = AppConstants.qualityHigh;
  bool _isLoading = true;
  bool _includeTranscriptionInCopy = false;
  bool _askForPatientName = false;

  // Getters
  HeaderConfig get headerConfig => _headerConfig;
  bool get signatureEnabled => _signatureEnabled;
  Signature? get selectedSignature => _selectedSignature;
  List<Signature> get signatures => _signatures;
  bool get previewAudioEnabled => _previewAudioEnabled;
  String get apiUrl => _apiUrl;
  String get recordingQuality => _recordingQuality;
  bool get isLoading => _isLoading;
  bool get includeTranscriptionInCopy => _includeTranscriptionInCopy;
  bool get askForPatientName => _askForPatientName;

  SettingsProvider() {
    _initSettings();
  }

  /// Inicializa la configuración
  Future<void> _initSettings() async {
    _isLoading = true;
    notifyListeners();

    await loadSettings();
    await loadSignatures();

    _isLoading = false;
    notifyListeners();
  }

  // ==================== MÉTODOS DE HEADER ====================

  /// Activa/desactiva la cabecera personalizada
  void toggleHeader(bool enabled) {
    _headerConfig = _headerConfig.copyWith(enabled: enabled);
    _saveSettings();
    notifyListeners();
  }

  /// Actualiza el contenido de la cabecera
  void updateHeaderContent(String content) {
    _headerConfig = _headerConfig.copyWith(content: content);
    _saveSettings();
    notifyListeners();
  }

  /// Activa/desactiva la inclusión de fecha/hora
  void toggleDatetime(bool include) {
    _headerConfig = _headerConfig.copyWith(includeDatetime: include);
    _saveSettings();
    notifyListeners();
  }

  /// Actualiza el modo de fecha/hora (automático/manual)
  void updateDatetimeMode(DateTimeMode mode) {
    _headerConfig = _headerConfig.copyWith(datetimeMode: mode);
    _saveSettings();
    notifyListeners();
  }

  /// Actualiza el formato de fecha
  void updateDateFormat(String format) {
    _headerConfig = _headerConfig.copyWith(dateFormat: format);
    _saveSettings();
    notifyListeners();
  }

  /// Actualiza la fecha/hora manual
  void updateManualDatetime(DateTime? datetime) {
    _headerConfig = _headerConfig.copyWith(
      manualDatetime: datetime,
      clearManualDatetime: datetime == null,
    );
    _saveSettings();
    notifyListeners();
  }

  // ==================== MÉTODOS DE FIRMA ====================

  /// Activa/desactiva la firma personalizada
  void toggleSignature(bool enabled) {
    _signatureEnabled = enabled;
    _saveSettings();
    notifyListeners();
  }

  /// Selecciona una firma
  void selectSignature(Signature? signature) {
    _selectedSignature = signature;
    _saveSettings();
    notifyListeners();
  }

  /// Carga las firmas desde la base de datos
  Future<void> loadSignatures() async {
    _signatures = await DatabaseService.instance.getAllSignatures();

    // Cargar la firma predeterminada si no hay una seleccionada
    if (_selectedSignature == null && _signatureEnabled) {
      _selectedSignature = await DatabaseService.instance.getDefaultSignature();
    }

    notifyListeners();
  }

  /// Agrega una nueva firma
  Future<void> addSignature(Signature signature) async {
    await DatabaseService.instance.insertSignature(signature);
    await loadSignatures();

    // Si es la primera firma, seleccionarla automáticamente
    if (_signatures.length == 1) {
      selectSignature(signature);
    }
  }

  /// Actualiza una firma existente
  Future<void> updateSignature(Signature signature) async {
    await DatabaseService.instance.updateSignature(signature);
    await loadSignatures();

    // Actualizar la firma seleccionada si es la misma
    if (_selectedSignature?.id == signature.id) {
      _selectedSignature = signature;
      notifyListeners();
    }
  }

  /// Elimina una firma
  Future<void> deleteSignature(String id) async {
    await DatabaseService.instance.deleteSignature(id);

    // Si era la seleccionada, deseleccionar
    if (_selectedSignature?.id == id) {
      _selectedSignature = null;
    }

    await loadSignatures();
  }

  /// Marca una firma como predeterminada
  Future<void> setDefaultSignature(String id) async {
    await DatabaseService.instance.setDefaultSignature(id);
    await loadSignatures();
  }

  // ==================== MÉTODOS GENERALES ====================

  /// Activa/desactiva la previsualización de audio
  void togglePreviewAudio(bool enabled) {
    _previewAudioEnabled = enabled;
    _saveSettings();
    notifyListeners();
  }

  /// Activa/desactiva incluir transcripción al copiar todo
  void toggleIncludeTranscriptionInCopy(bool enabled) {
    _includeTranscriptionInCopy = enabled;
    _saveSettings();
    notifyListeners();
  }

  /// Actualiza la URL de la API
  void updateApiUrl(String url) {
    _apiUrl = url.trim();
    ApiService.instance.setBaseUrl(_apiUrl);
    _saveSettings();
    notifyListeners();
  }

  /// Actualiza la calidad de grabación
  void updateRecordingQuality(String quality) {
    _recordingQuality = quality;
    _saveSettings();
    notifyListeners();
  }

  /// Activa/desactiva solicitar nombre del paciente
  void toggleAskForPatientName(bool enabled) {
    _askForPatientName = enabled;
    _saveSettings();
    notifyListeners();
  }

  // ==================== PERSISTENCIA ====================

  /// Guarda la configuración en SharedPreferences
  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(AppConstants.keyHeaderConfig, _headerConfig.toJson());
    await prefs.setBool(AppConstants.keySignatureEnabled, _signatureEnabled);
    await prefs.setString(
      AppConstants.keySelectedSignatureId,
      _selectedSignature?.id ?? '',
    );
    await prefs.setBool(
        AppConstants.keyPreviewAudioEnabled, _previewAudioEnabled);
    await prefs.setBool(
        'include_transcription_in_copy', _includeTranscriptionInCopy);
    await prefs.setString(AppConstants.keyApiUrl, _apiUrl);
    await prefs.setString(AppConstants.keyRecordingQuality, _recordingQuality);
    await prefs.setBool(AppConstants.keyAskForPatientName, _askForPatientName);
  }

  /// Carga la configuración desde SharedPreferences
  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    // Header config
    final headerJson = prefs.getString(AppConstants.keyHeaderConfig);
    if (headerJson != null) {
      _headerConfig = HeaderConfig.fromJson(headerJson);
    }

    // Signature settings
    _signatureEnabled =
        prefs.getBool(AppConstants.keySignatureEnabled) ?? false;

    final selectedSignatureId =
        prefs.getString(AppConstants.keySelectedSignatureId);
    if (selectedSignatureId != null && selectedSignatureId.isNotEmpty) {
      _selectedSignature =
          await DatabaseService.instance.getSignatureById(selectedSignatureId);
    }

    // General settings
    _previewAudioEnabled =
        prefs.getBool(AppConstants.keyPreviewAudioEnabled) ?? false;
    _includeTranscriptionInCopy =
        prefs.getBool('include_transcription_in_copy') ?? false;
    _apiUrl = prefs.getString(AppConstants.keyApiUrl) ?? '';
    _recordingQuality = prefs.getString(AppConstants.keyRecordingQuality) ??
        AppConstants.qualityHigh;
    _askForPatientName =
        prefs.getBool(AppConstants.keyAskForPatientName) ?? false;

    // Configurar API service - SIEMPRE configurar, incluso si está vacío
    // para que use la URL por defecto
    ApiService.instance.setBaseUrl(_apiUrl);

    notifyListeners();
  }

  /// Obtiene el texto de firma para usar en la consulta
  String? getSignatureText() {
    if (!_signatureEnabled || _selectedSignature == null) {
      return null;
    }
    return _selectedSignature!.content;
  }

  /// Obtiene el texto de cabecera para usar en la consulta
  String? getHeaderText() {
    if (!_headerConfig.enabled || _headerConfig.content.isEmpty) {
      return null;
    }
    return _headerConfig.content;
  }
}
