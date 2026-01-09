/// Constantes de la aplicación
class AppConstants {
  // API - Webhook de producción
  static const String baseApiUrl = 'https://n8n-practica.jesus-martinez.me';
  static const String webhookPath = '/webhook/transcriptor_medico';
  static const String defaultApiUrl = '$baseApiUrl$webhookPath';
  static const Duration apiTimeout = Duration(minutes: 5);
  static const int maxRetries = 3;
  static const List<int> retryDelaysSeconds = [2, 4, 8];

  // Audio
  static const int minRecordingDurationSeconds = 5;
  static const int maxRecordingDurationMinutes = 30;
  static const int maxRecordingDurationSeconds =
      maxRecordingDurationMinutes * 60;

  // Formatos de audio soportados
  static const List<String> supportedAudioFormats = [
    'mp3',
    'wav',
    'm4a',
    'ogg',
    'aac',
  ];

  // Base de datos
  static const String databaseName = 'transcriptor_medico.db';
  static const int databaseVersion = 2;

  // Tablas
  static const String tableConsultations = 'consultations';
  static const String tableSignatures = 'signatures';

  // SharedPreferences keys
  static const String keyUserId = 'persistent_user_id';
  static const String keyHeaderConfig = 'header_config';
  static const String keySignatureEnabled = 'signature_enabled';
  static const String keySelectedSignatureId = 'selected_signature_id';
  static const String keyPreviewAudioEnabled = 'preview_audio_enabled';
  static const String keyApiUrl = 'api_url';
  static const String keyRecordingQuality = 'recording_quality';
  static const String keyAskForPatientName = 'ask_for_patient_name';

  // Formatos de fecha
  static const String dateFormatDMY = 'dd/MM/yyyy HH:mm';
  static const String dateFormatMDY = 'MM/dd/yyyy hh:mm a';
  static const String dateFormatISO = 'yyyy-MM-dd HH:mm';

  // Calidad de grabación
  static const String qualityHigh = 'alta';
  static const String qualityMedium = 'media';
  static const String qualityLow = 'baja';

  // Limpieza de caché
  static const int cacheMaxAgeDays = 30;

  // Historial
  static const int historyPreviewMaxChars = 60;
  static const int historyPreviewMaxLines = 2;
}

/// Mensajes de la aplicación en español
class AppStrings {
  // General
  static const String appTitle = 'Transcripción Médica';
  static const String cancel = 'Cancelar';
  static const String save = 'Guardar';
  static const String delete = 'Eliminar';
  static const String edit = 'Editar';
  static const String retry = 'Reintentar';
  static const String back = 'Volver';
  static const String confirm = 'Confirmar';
  static const String accept = 'Aceptar';
  static const String close = 'Cerrar';
  static const String loading = 'Cargando...';
  static const String success = 'Éxito';
  static const String error = 'Error';

  // Títulos de pantalla
  static const String homeTitle = 'MediScribe';
  static const String homeQuestion = '¿Cómo deseas crear el informe?';
  static const String recordAudio = 'Grabar Audio';
  static const String selectAudio = 'Seleccionar Audio';
  static const String writeText = 'Escribir Texto';

  // Recording
  static const String tapToRecord = 'Toca para grabar';
  static const String recording = 'Grabando...';
  static const String recordingLimits = 'Mín: 5 seg | Máx: 30 min';
  static const String audioRecorded = 'Audio grabado';
  static const String preview = 'Previsualizar';
  static const String analyze = 'Analizar';
  static const String recordingTooShort =
      'La grabación debe ser de al menos 5 segundos';
  static const String microphonePermissionTitle = 'Permiso de micrófono';
  static const String microphonePermissionMessage =
      'Necesitamos acceso al micrófono para grabar tus notas médicas. '
      'Por favor, activa el permiso en la configuración del dispositivo.';
  static const String goToSettings = 'Ir a Configuración';

  // Processing
  static const String uploadingAudio = 'Subiendo audio...';
  static const String transcribing = 'Transcribiendo...';
  static const String analyzing = 'Analizando con IA...';
  static const String preparing = 'Preparando...';

  // Result
  static const String result = 'Resultado';
  static const String transcription = 'Transcripción';
  static const String medicalAnalysis = 'Análisis Médico';
  static const String newConsultation = 'Nueva Consulta';
  static const String saveChanges = 'Guardar Cambios';
  static const String copiedToClipboard = 'Copiado al portapapeles';
  static const String confidence = 'Confianza';

  // History
  static const String history = 'Historial';
  static const String noConsultations = 'No hay consultas guardadas';
  static const String noConsultationsSubtitle =
      'Crea tu primera consulta médica';
  static const String exportAll = 'Exportar todo';
  static const String clearHistory = 'Limpiar historial';
  static const String deleteConfirmTitle = '¿Estás seguro?';
  static const String deleteConfirmMessage =
      'Esta acción no se puede deshacer.';

  // Settings
  static const String settings = 'Configuración';
  static const String documentPersonalization = 'Personalización de Documento';
  static const String customHeader = 'Cabecera Personalizada';
  static const String headerPlaceholder =
      'Dr. Juan Pérez\nMedicina General\nCédula: 12345678';
  static const String includeDatetime = 'Incluir fecha y hora';
  static const String dateFormat = 'Formato de fecha';
  static const String automaticTime = 'Hora automática';
  static const String manualTime = 'Hora manual';
  static const String selectDatetime = 'Seleccionar fecha/hora';
  static const String customSignature = 'Firma Personalizada';
  static const String selectSignature = 'Seleccionar firma';
  static const String manageSignatures = 'Administrar firmas';
  static const String audioConfig = 'Configuración de Audio';
  static const String previewBeforeSend = 'Previsualizar audio antes de enviar';
  static const String previewSubtitle =
      'Reproduce el audio antes de procesarlo';
  static const String recordingQuality = 'Calidad de grabación';
  static const String general = 'General';
  static const String apiUrl = 'URL de API';
  static const String notConfigured = 'No configurada';
  static const String clearCache = 'Limpiar caché';
  static const String clearCacheSubtitle = 'Elimina audios y datos temporales';
  static const String version = 'Versión';
  static const String testConnection = 'Probar conexión';
  static const String connectionSuccess = 'Conexión exitosa';
  static const String connectionFailed = 'Error de conexión';

  // Signatures Manager
  static const String mySignatures = 'Mis Firmas';
  static const String noSignatures = 'No hay firmas guardadas';
  static const String signatureName = 'Nombre de la firma';
  static const String signatureNamePlaceholder = 'Ej: Firma Principal';
  static const String signatureContent = 'Contenido';
  static const String signatureContentPlaceholder =
      '---\nDr. Juan Pérez\nMedicina General';
  static const String setAsDefault = 'Marcar como predeterminada';
  static const String createSignature = 'Crear Firma';
  static const String editSignature = 'Editar Firma';

  // Errors
  static const String errorNoConnection =
      'Sin conexión a internet. Verifica tu conexión e intenta de nuevo.';
  static const String errorTimeout =
      'La solicitud tardó demasiado. Por favor, intenta de nuevo.';
  static const String errorServer =
      'Error del servidor. Por favor, intenta más tarde.';
  static const String errorInvalidFormat =
      'Formato de archivo no válido. Usa mp3, wav, m4a u ogg.';
  static const String errorGeneral =
      'Ocurrió un error inesperado. Por favor, intenta de nuevo.';
  static const String errorApiNotConfigured =
      'La URL de la API no está configurada. Ve a Configuración para establecerla.';
  static const String errorEmptyText = 'El texto no puede estar vacío.';
  static const String errorEmptyName = 'El nombre no puede estar vacío.';
  static const String errorFileNotFound =
      'No se encontró el archivo seleccionado.';
  static const String errorStoragePermission =
      'Se necesita permiso de almacenamiento para seleccionar archivos.';

  // Toasts
  static const String toastSaved = 'Guardado correctamente';
  static const String toastDeleted = 'Eliminado correctamente';
  static const String toastCacheCleared = 'Caché limpiada correctamente';
  static const String toastAnalysisUpdated = 'Análisis actualizado';
}
