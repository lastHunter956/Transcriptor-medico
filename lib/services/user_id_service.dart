import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../config/constants.dart';

/// Servicio singleton para gestionar el userId persistente del usuario
/// 
/// Este servicio garantiza que cada instalación de la app tenga un userId único
/// que persiste entre reinicios de la aplicación. El ID solo se regenera si
/// el usuario desinstala la app o limpia los datos de la aplicación.
class UserIdService {
  // Singleton pattern
  UserIdService._();
  static final UserIdService instance = UserIdService._();

  // Cache en memoria del userId
  String? _cachedUserId;

  /// Obtiene el userId actual
  /// 
  /// IMPORTANTE: Este getter solo debe usarse después de llamar a [initialize]
  /// en el main.dart. Si se llama antes, lanzará una excepción.
  String get userId {
    if (_cachedUserId == null) {
      throw StateError(
        'UserIdService no ha sido inicializado. '
        'Asegúrate de llamar a UserIdService.instance.initialize() en main.dart',
      );
    }
    return _cachedUserId!;
  }

  /// Verifica si el servicio ha sido inicializado
  bool get isInitialized => _cachedUserId != null;

  /// Inicializa el servicio
  /// 
  /// Este método debe ser llamado una vez al inicio de la aplicación,
  /// preferiblemente en main.dart antes de runApp().
  /// 
  /// Si es la primera vez que se ejecuta la app, genera un nuevo UUID.
  /// En ejecuciones posteriores, recupera el UUID almacenado.
  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Intentar recuperar el userId existente
      _cachedUserId = prefs.getString(AppConstants.keyUserId);

      // Si no existe, generar uno nuevo y guardarlo
      if (_cachedUserId == null || _cachedUserId!.isEmpty) {
        _cachedUserId = const Uuid().v4();
        await prefs.setString(AppConstants.keyUserId, _cachedUserId!);
        
        debugPrint('🆔 Nuevo userId generado: $_cachedUserId');
      } else {
        debugPrint('🆔 UserId recuperado: $_cachedUserId');
      }
    } catch (e) {
      debugPrint('❌ Error al inicializar UserIdService: $e');
      // En caso de error, generar un ID temporal (no persistente)
      _cachedUserId = const Uuid().v4();
      debugPrint('⚠️ Usando userId temporal: $_cachedUserId');
    }
  }

  /// Regenera el userId (útil para testing o reset manual)
  /// 
  /// ADVERTENCIA: Este método eliminará el userId actual y generará uno nuevo.
  /// Solo debe usarse en casos específicos como testing o cuando el usuario
  /// explícitamente quiera resetear su ID.
  Future<void> regenerateUserId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _cachedUserId = const Uuid().v4();
      await prefs.setString(AppConstants.keyUserId, _cachedUserId!);
      
      debugPrint('🔄 UserId regenerado: $_cachedUserId');
    } catch (e) {
      debugPrint('❌ Error al regenerar userId: $e');
      rethrow;
    }
  }

  /// Elimina el userId almacenado
  /// 
  /// Útil para testing o cuando se quiera limpiar completamente los datos
  Future<void> clearUserId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(AppConstants.keyUserId);
      _cachedUserId = null;
      
      debugPrint('🗑️ UserId eliminado');
    } catch (e) {
      debugPrint('❌ Error al eliminar userId: $e');
      rethrow;
    }
  }
}
