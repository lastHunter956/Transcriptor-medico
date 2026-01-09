/// Modelo que representa la respuesta de la API
class ApiResponse {
  final bool success;
  final String userId;
  final String transcript;
  final String analysis;
  final String formattedOutput;
  final double? confidence;
  final ApiMetadata? metadata;
  final ApiError? apiError;
  final bool isLimitReached;
  final String? limitMessage;

  const ApiResponse({
    required this.success,
    required this.userId,
    this.transcript = '',
    this.analysis = '',
    this.formattedOutput = '',
    this.confidence,
    this.metadata,
    this.apiError,
    this.isLimitReached = false,
    this.limitMessage,
  });

  /// Crea un objeto ApiResponse desde JSON exitoso
  /// Maneja múltiples formatos de respuesta de n8n
  factory ApiResponse.fromJson(Map<String, dynamic> json) {
    // 1. Verificar PRIMERO si es respuesta de límite alcanzado
    // Esto maneja tanto el formato exitoso (lista) como el error 429 con mensaje de límite
    final bool limitReached = json['alcanzado_limite'] == true ||
        json['limitReached'] == true ||
        json['reachedLimit'] == true ||
        (json['error'] != null &&
            json['error'].toString().toLowerCase().contains('límite'));

    if (limitReached) {
      String message = json['mensaje']?.toString() ??
          json['message']?.toString() ??
          json['error']?.toString() ??
          'Límite alcanzado';

      // Intentar enriquecer el mensaje con datos si existen (para el formato de error 429)
      if (json['data'] != null && json['data'] is Map) {
        try {
          final data = json['data'];
          // Limpiar el "=" que a veces viene de n8n (ej: "=15")
          String cleanId(dynamic val) => val?.toString().replaceAll('=', '') ?? '';
          
          final current = cleanId(data['totalInformes'] ?? data['total_actual']);
          final max = cleanId(data['limiteMaximo'] ?? data['limite_maximo']);
          
          if (current.isNotEmpty && max.isNotEmpty) {
            // Si el mensaje ya no tiene los números, agregarlos
            if (!message.contains('($current/$max)')) {
               message = '$message ($current/$max)';
            }
          }
        } catch (e) {
          // Ignorar errores de formateo
        }
      }

      return ApiResponse.limitReached(
        userId: json['userId']?.toString() ?? 
               (json['data'] != null ? json['data']['userId']?.toString().replaceAll('=', '') : '') ?? 
               '',
        message: message,
      );
    }

    // 2. Si no es límite, verificar si hay otros errores
    if (json['success'] == false || json['error'] != null) {
      return ApiResponse(
        success: false,
        userId: json['userId']?.toString() ?? '',
        apiError: ApiError.fromJson(json),
      );
    }

    // Extraer datos con múltiples nombres posibles
    final userId =
        json['userId']?.toString() ?? json['user_id']?.toString() ?? '';

    final transcript = json['transcript']?.toString() ??
        json['transcription']?.toString() ??
        json['transcripcion']?.toString() ??
        json['text']?.toString() ??
        '';

    final analysis = json['analysis']?.toString() ??
        json['analisis']?.toString() ??
        json['output']?.toString() ??
        json['result']?.toString() ??
        json['response']?.toString() ??
        '';

    final formattedOutput = json['formattedOutput']?.toString() ??
        json['formatted_output']?.toString() ??
        json['formatted']?.toString() ??
        '';

    // Parsear confidence de forma segura
    double? confidence;
    final confValue = json['confidence'] ?? json['confianza'];
    if (confValue != null) {
      if (confValue is num) {
        confidence = confValue.toDouble();
      } else if (confValue is String) {
        confidence = double.tryParse(confValue);
      }
    }

    // Parsear metadata si existe
    ApiMetadata? metadata;
    if (json['metadata'] != null && json['metadata'] is Map) {
      metadata = ApiMetadata.fromJson(json['metadata'] as Map<String, dynamic>);
    }

    return ApiResponse(
      success: true,
      userId: userId,
      transcript: transcript,
      analysis: analysis.isNotEmpty ? analysis : _extractAnalysisFromJson(json),
      formattedOutput: formattedOutput.isNotEmpty ? formattedOutput : analysis,
      confidence: confidence,
      metadata: metadata,
    );
  }

  /// Intenta extraer el análisis de cualquier campo del JSON
  static String _extractAnalysisFromJson(Map<String, dynamic> json) {
    // Buscar cualquier campo con contenido de texto largo
    for (final entry in json.entries) {
      if (entry.value is String && (entry.value as String).length > 50) {
        return entry.value as String;
      }
    }
    // Si no hay campos largos, devolver el JSON como string
    return json.toString();
  }

  /// Crea una respuesta de error
  factory ApiResponse.error(String message, {String? userId}) {
    return ApiResponse(
      success: false,
      userId: userId ?? '',
      apiError: ApiError(
        error: 'LOCAL_ERROR',
        message: message,
      ),

    );
  }

  /// Crea una respuesta de límite alcanzado
  factory ApiResponse.limitReached({
    required String userId,
    required String message,
  }) {
    return ApiResponse(
      success: true, // Es éxito en el sentido de que el server respondió bien
      userId: userId,
      isLimitReached: true,
      limitMessage: message,
    );
  }

  /// Crea una respuesta exitosa
  factory ApiResponse.success({
    required String userId,
    required String transcript,
    required String analysis,
    required String formattedOutput,
    double? confidence,
    ApiMetadata? metadata,
  }) {
    return ApiResponse(
      success: true,
      userId: userId,
      transcript: transcript,
      analysis: analysis,
      formattedOutput: formattedOutput,
      confidence: confidence,
      metadata: metadata,
    );
  }

  /// Obtiene el mensaje de error si existe
  String? get error => apiError?.message;

  @override
  String toString() {
    return 'ApiResponse(success: $success, userId: $userId, error: ${apiError?.message})';
  }
}

/// Metadata de la respuesta de la API
class ApiMetadata {
  final String? especialidad;
  final List<String>? hallazgos;
  final List<String>? opinion;
  final List<String>? recomendaciones;
  final String? timestamp;
  final int? processingAttempts;

  const ApiMetadata({
    this.especialidad,
    this.hallazgos,
    this.opinion,
    this.recomendaciones,
    this.timestamp,
    this.processingAttempts,
  });

  factory ApiMetadata.fromJson(Map<String, dynamic> json) {
    return ApiMetadata(
      especialidad: json['especialidad'] as String?,
      hallazgos: (json['hallazgos'] as List?)?.cast<String>(),
      opinion: (json['opinion'] as List?)?.cast<String>(),
      recomendaciones: (json['recomendaciones'] as List?)?.cast<String>(),
      timestamp: json['timestamp'] as String?,
      processingAttempts: json['processingAttempts'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'especialidad': especialidad,
      'hallazgos': hallazgos,
      'opinion': opinion,
      'recomendaciones': recomendaciones,
      'timestamp': timestamp,
      'processingAttempts': processingAttempts,
    };
  }
}

/// Modelo de error de la API
class ApiError {
  final String error;
  final String message;
  final Map<String, dynamic>? details;

  const ApiError({
    required this.error,
    required this.message,
    this.details,
  });

  factory ApiError.fromJson(Map<String, dynamic> json) {
    return ApiError(
      error: json['error'] as String? ?? 'UNKNOWN_ERROR',
      message: json['message'] as String? ?? 'Error desconocido',
      details: json['details'] as Map<String, dynamic>?,
    );
  }
}

/// Tipo de error de la API
enum ApiErrorType {
  network,
  timeout,
  server,
  validation,
  unknown,
}

/// Excepción personalizada de la API
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final ApiErrorType type;
  final dynamic details;

  const ApiException({
    required this.message,
    this.statusCode,
    this.type = ApiErrorType.unknown,
    this.details,
  });

  @override
  String toString() => message;
}
