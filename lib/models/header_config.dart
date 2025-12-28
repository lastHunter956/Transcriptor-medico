import 'dart:convert';

/// Modo de fecha/hora para la cabecera
enum DateTimeMode { automatic, manual }

/// Modelo de configuración de cabecera personalizada
class HeaderConfig {
  final bool enabled;
  final String content;
  final bool includeDatetime;
  final DateTimeMode datetimeMode;
  final String dateFormat;
  final DateTime? manualDatetime;

  const HeaderConfig({
    this.enabled = false,
    this.content = '',
    this.includeDatetime = false,
    this.datetimeMode = DateTimeMode.automatic,
    this.dateFormat = 'dd/MM/yyyy HH:mm',
    this.manualDatetime,
  });

  /// Crea una copia del objeto con los campos modificados
  HeaderConfig copyWith({
    bool? enabled,
    String? content,
    bool? includeDatetime,
    DateTimeMode? datetimeMode,
    String? dateFormat,
    DateTime? manualDatetime,
    bool clearManualDatetime = false,
  }) {
    return HeaderConfig(
      enabled: enabled ?? this.enabled,
      content: content ?? this.content,
      includeDatetime: includeDatetime ?? this.includeDatetime,
      datetimeMode: datetimeMode ?? this.datetimeMode,
      dateFormat: dateFormat ?? this.dateFormat,
      manualDatetime: clearManualDatetime
          ? null
          : (manualDatetime ?? this.manualDatetime),
    );
  }

  /// Convierte a JSON para SharedPreferences
  String toJson() {
    return jsonEncode({
      'enabled': enabled,
      'content': content,
      'includeDatetime': includeDatetime,
      'datetimeMode': datetimeMode.name,
      'dateFormat': dateFormat,
      'manualDatetime': manualDatetime?.millisecondsSinceEpoch,
    });
  }

  /// Crea un objeto HeaderConfig desde JSON
  factory HeaderConfig.fromJson(String json) {
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return HeaderConfig(
        enabled: map['enabled'] as bool? ?? false,
        content: map['content'] as String? ?? '',
        includeDatetime: map['includeDatetime'] as bool? ?? false,
        datetimeMode: DateTimeMode.values.firstWhere(
          (e) => e.name == map['datetimeMode'],
          orElse: () => DateTimeMode.automatic,
        ),
        dateFormat: map['dateFormat'] as String? ?? 'dd/MM/yyyy HH:mm',
        manualDatetime: map['manualDatetime'] != null
            ? DateTime.fromMillisecondsSinceEpoch(map['manualDatetime'] as int)
            : null,
      );
    } catch (e) {
      return const HeaderConfig();
    }
  }

  /// Configuración por defecto
  static const HeaderConfig defaultConfig = HeaderConfig();

  @override
  String toString() {
    return 'HeaderConfig(enabled: $enabled, content: $content, includeDatetime: $includeDatetime)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is HeaderConfig &&
        other.enabled == enabled &&
        other.content == content &&
        other.includeDatetime == includeDatetime &&
        other.datetimeMode == datetimeMode &&
        other.dateFormat == dateFormat &&
        other.manualDatetime == manualDatetime;
  }

  @override
  int get hashCode {
    return Object.hash(
      enabled,
      content,
      includeDatetime,
      datetimeMode,
      dateFormat,
      manualDatetime,
    );
  }
}
