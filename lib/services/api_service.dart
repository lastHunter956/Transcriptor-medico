import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:mime/mime.dart';

import '../config/constants.dart';
import '../models/api_response.dart';

/// Servicio para comunicación con la API de n8n
class ApiService {
  static final ApiService instance = ApiService._init();

  late Dio _dio;
  String _apiUrl = AppConstants.defaultApiUrl;

  ApiService._init() {
    _dio = Dio(
      BaseOptions(
        connectTimeout: AppConstants.apiTimeout,
        receiveTimeout: AppConstants.apiTimeout,
        sendTimeout: const Duration(minutes: 3),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        validateStatus: (status) => status != null && status < 500,
      ),
    );

    // Agregar interceptor de logging en modo debug
    if (kDebugMode) {
      _dio.interceptors.add(LogInterceptor(
        requestHeader: true,
        requestBody: true,
        responseHeader: true,
        responseBody: true,
        error: true,
        logPrint: (obj) => debugPrint('🌐 API: $obj'),
      ));
    }
  }

  /// Configura la URL de la API
  void setBaseUrl(String url) {
    if (url.isEmpty) {
      _apiUrl = AppConstants.defaultApiUrl;
    } else {
      _apiUrl = url.trim();
      if (_apiUrl.endsWith('/')) {
        _apiUrl = _apiUrl.substring(0, _apiUrl.length - 1);
      }
    }
    debugPrint('📡 API configurada: $_apiUrl');
  }

  /// URL actual de la API
  String get currentUrl => _apiUrl;

  /// Verifica si la API está configurada
  bool get isConfigured => _apiUrl.isNotEmpty;

  /// URL completa del webhook
  String get fullWebhookUrl => _apiUrl;

  /// Prueba la conexión con la API
  Future<bool> testConnection() async {
    try {
      debugPrint('🔗 Probando conexión a: $_apiUrl');

      final response = await _dio.post(
        _apiUrl,
        data: jsonEncode({
          'userId': 'test_connection_${DateTime.now().millisecondsSinceEpoch}',
          'type': 'text',
          'text': 'Test de conexión desde la app',
        }),
        options: Options(
          receiveTimeout: const Duration(seconds: 20),
        ),
      );

      debugPrint('✅ Test conexión - Status: ${response.statusCode}');
      debugPrint('✅ Test conexión - Data: ${response.data}');

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('❌ Error de conexión: $e');
      return false;
    }
  }

  /// Envía un archivo de audio para transcripción
  Future<ApiResponse> sendAudio({
    required File audioFile,
    required String userId,
  }) async {
    debugPrint('═══════════════════════════════════════════');
    debugPrint('🎵 ENVIANDO AUDIO');
    debugPrint('📍 URL: $_apiUrl');
    debugPrint('📁 Archivo: ${audioFile.path}');
    debugPrint('👤 UserId: $userId');

    try {
      // Verificar que el archivo existe
      if (!await audioFile.exists()) {
        debugPrint('❌ El archivo no existe');
        return ApiResponse.error(
          'El archivo de audio no existe',
          userId: userId,
        );
      }

      // Leer archivo y convertir a base64
      final bytes = await audioFile.readAsBytes();
      final base64Audio = base64Encode(bytes);

      // Obtener MIME type
      final mimeType = lookupMimeType(audioFile.path) ?? 'audio/m4a';

      debugPrint('📊 Tamaño: ${(bytes.length / 1024).toStringAsFixed(2)} KB');
      debugPrint('📝 MIME Type: $mimeType');

      // Construir el body exactamente como espera la API
      final body = {
        'userId': userId,
        'type': 'audio',
        'audioBase64': 'data:$mimeType;base64,$base64Audio',
      };

      debugPrint('📤 Enviando request...');

      final response = await _dio.post(
        _apiUrl,
        data: jsonEncode(body),
      );

      debugPrint('📥 Response Status: ${response.statusCode}');
      debugPrint('📥 Response Data: ${response.data}');

      return _processResponse(response, userId);
    } catch (e, stackTrace) {
      debugPrint('❌ Error enviando audio: $e');
      debugPrint('📚 Stack: $stackTrace');

      if (e is DioException) {
        return _handleDioError(e, userId);
      }

      return ApiResponse.error(
        'Error al procesar el archivo de audio: $e',
        userId: userId,
      );
    }
  }

  /// Envía texto para análisis
  Future<ApiResponse> sendText({
    required String text,
    required String userId,
  }) async {
    debugPrint('═══════════════════════════════════════════');
    debugPrint('📝 ENVIANDO TEXTO');
    debugPrint('📍 URL: $_apiUrl');
    debugPrint('👤 UserId: $userId');
    debugPrint(
        '📄 Texto (primeros 100 chars): ${text.substring(0, text.length > 100 ? 100 : text.length)}...');

    try {
      // Construir el body exactamente como espera la API
      final body = {
        'userId': userId,
        'type': 'text',
        'text': text,
      };

      debugPrint('📤 Enviando request...');
      debugPrint('📤 Body: ${jsonEncode(body)}');

      final response = await _dio.post(
        _apiUrl,
        data: jsonEncode(body),
      );

      debugPrint('📥 Response Status: ${response.statusCode}');
      debugPrint('📥 Response Data: ${response.data}');

      return _processResponse(response, userId);
    } catch (e, stackTrace) {
      debugPrint('❌ Error enviando texto: $e');
      debugPrint('📚 Stack: $stackTrace');

      if (e is DioException) {
        return _handleDioError(e, userId);
      }

      return ApiResponse.error(
        'Error al enviar el texto: $e',
        userId: userId,
      );
    }
  }

  /// Procesa la respuesta de la API
  ApiResponse _processResponse(Response response, String userId) {
    debugPrint('🔄 Procesando respuesta...');

    if (response.statusCode == 200) {
      final data = response.data;

      Map<String, dynamic> jsonData;
      if (data is List) {
        // Caso especial: El webhook retorna una lista cuando se alcanza el límite
        if (data.isNotEmpty && data.first is Map) {
          jsonData = data.first as Map<String, dynamic>;
          debugPrint('⚠️ Respuesta es una Lista, usando primer elemento: $jsonData');
        } else {
          debugPrint('⚠️ Respuesta es una Lista vacía o inválida');
          return ApiResponse.error(
            'Formato de respuesta inválido (Lista)',
            userId: userId,
          );
        }
      } else if (data is String) {
        try {
          final decoded = jsonDecode(data);
          if (decoded is List && decoded.isNotEmpty) {
             jsonData = decoded.first as Map<String, dynamic>;
          } else if (decoded is Map<String, dynamic>) {
             jsonData = decoded;
          } else {
             throw FormatException('Formato no soportado');
          }
        } catch (e) {
          // Si no es JSON, crear respuesta con el texto como análisis
          debugPrint('⚠️ Respuesta no es JSON, usando como texto: $data');
          return ApiResponse(
            success: true,
            userId: userId,
            transcript: '',
            analysis: data,
            formattedOutput: data,
          );
        }
      } else if (data is Map<String, dynamic>) {
        jsonData = data;
      } else {
        debugPrint('⚠️ Tipo de respuesta inesperado: ${data.runtimeType}');
        return ApiResponse.error(
          'Respuesta inesperada del servidor',
          userId: userId,
        );
      }

      debugPrint('✅ Respuesta JSON parseada correctamente');

      // Intentar crear ApiResponse desde el JSON
      try {
        final apiResponse = ApiResponse.fromJson(jsonData);
        if (apiResponse.success) {
          debugPrint('✅ ApiResponse creado exitosamente');
          return apiResponse;
        } else {
          debugPrint('⚠️ API retornó error: ${apiResponse.error}');
          return apiResponse;
        }
      } catch (e) {
        debugPrint(
            '⚠️ Error parseando ApiResponse, creando respuesta manual: $e');
        // Si el JSON no tiene el formato esperado, extraer lo que podamos
        return ApiResponse(
          success: true,
          userId: userId,
          transcript: jsonData['transcript']?.toString() ??
              jsonData['transcription']?.toString() ??
              '',
          analysis: jsonData['analysis']?.toString() ??
              jsonData['output']?.toString() ??
              jsonData.toString(),
          formattedOutput: jsonData['formatted_output']?.toString() ??
              jsonData['formattedOutput']?.toString() ??
              '',
          confidence: _parseDouble(jsonData['confidence']),
        );
      }
    }



    // Manejar errores HTTP específicos para límite de uso
    if (response.statusCode == 429) {
      debugPrint('⚠️ HTTP 429 detectado: Posible límite alcanzado');
      // Intentar parsear el body incluso si es 429
      try {
        if (response.data != null) {
          // Reutilizar la lógica de procesamiento para ver si es un mensaje de límite
          // Simulamos un status 200 para usar el parser de JSON
          response.statusCode = 200; 
          return _processResponse(response, userId);
        }
      } catch (e) {
        debugPrint('❌ Error parseando body de 429: $e');
      }
      
      return ApiResponse.limitReached(
        userId: userId,
        message: 'Límite de solicitudes alcanzado. Por favor espera un momento.',
      );
    }

    // Manejar otros errores HTTP
    debugPrint('❌ Error HTTP: ${response.statusCode}');
    return ApiResponse.error(
      _getErrorMessage(response.statusCode),
      userId: userId,
    );
  }

  double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  /// Maneja errores de Dio
  ApiResponse _handleDioError(DioException error, String userId) {
    debugPrint('🔥 DioException Type: ${error.type}');
    debugPrint('🔥 DioException Message: ${error.message}');
    debugPrint('🔥 DioException Error: ${error.error}');

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        return ApiResponse.error(
          'Tiempo de conexión agotado. Verifica tu conexión a internet.',
          userId: userId,
        );

      case DioExceptionType.sendTimeout:
        return ApiResponse.error(
          'El envío tardó demasiado. El archivo puede ser muy grande.',
          userId: userId,
        );

      case DioExceptionType.receiveTimeout:
        return ApiResponse.error(
          'El servidor tardó demasiado en responder. Intenta de nuevo.',
          userId: userId,
        );

      case DioExceptionType.connectionError:
        return ApiResponse.error(
          'No se pudo conectar al servidor. Verifica tu conexión a internet y la URL de la API.',
          userId: userId,
        );

      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        return ApiResponse.error(
          _getErrorMessage(statusCode),
          userId: userId,
        );

      case DioExceptionType.cancel:
        return ApiResponse.error(
          'La solicitud fue cancelada.',
          userId: userId,
        );

      case DioExceptionType.badCertificate:
        return ApiResponse.error(
          'Error de certificado SSL. Verifica la URL de la API.',
          userId: userId,
        );

      case DioExceptionType.unknown:
        return ApiResponse.error(
          'Error de conexión: ${error.message ?? 'Error desconocido'}',
          userId: userId,
        );
    }
  }

  /// Obtiene mensaje de error según código HTTP
  String _getErrorMessage(int? statusCode) {
    switch (statusCode) {
      case 400:
        return 'Solicitud inválida. Verifica los datos enviados.';
      case 401:
      case 403:
        return 'Error de autenticación. Verifica la configuración de la API.';
      case 404:
        return 'Endpoint no encontrado. Verifica la URL: $_apiUrl';
      case 413:
        return 'El archivo es demasiado grande. Intenta con un audio más corto.';
      case 429:
        return 'Demasiadas solicitudes. Por favor, espera un momento.';
      case 500:
        return 'Error interno del servidor. Intenta más tarde.';
      case 502:
        return 'El servidor no está disponible (502). Verifica que n8n esté funcionando.';
      case 503:
        return 'Servicio no disponible. El servidor puede estar en mantenimiento.';
      default:
        return 'Error del servidor ($statusCode). Intenta más tarde.';
    }
  }
}
