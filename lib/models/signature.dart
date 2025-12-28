import 'package:uuid/uuid.dart';

/// Modelo que representa una firma médica
class Signature {
  final String id;
  final String name;
  final String content;
  final DateTime createdAt;
  final bool isDefault;

  Signature({
    String? id,
    required this.name,
    required this.content,
    DateTime? createdAt,
    this.isDefault = false,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now();

  /// Crea una copia del objeto con los campos modificados
  Signature copyWith({
    String? id,
    String? name,
    String? content,
    DateTime? createdAt,
    bool? isDefault,
  }) {
    return Signature(
      id: id ?? this.id,
      name: name ?? this.name,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  /// Convierte a Map para persistencia en SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'content': content,
      'created_at': createdAt.millisecondsSinceEpoch,
      'is_default': isDefault ? 1 : 0,
    };
  }

  /// Crea un objeto Signature desde un Map de SQLite
  factory Signature.fromMap(Map<String, dynamic> map) {
    return Signature(
      id: map['id'] as String,
      name: map['name'] as String,
      content: map['content'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      isDefault: (map['is_default'] as int) == 1,
    );
  }

  @override
  String toString() {
    return 'Signature(id: $id, name: $name, isDefault: $isDefault)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Signature && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
