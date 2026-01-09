import 'package:uuid/uuid.dart';

/// Tipo de consulta médica
enum ConsultationType { audio, text }

/// Modelo que representa una consulta médica
class Consultation {
  final String id;
  final DateTime timestamp;
  final ConsultationType type;
  final String? audioPath;
  final String? inputText;
  final String transcript;
  final String analysis;
  final String formattedOutput;
  final double? confidence;
  final String? headerText;
  final String? signatureText;
  final String? patientName;

  Consultation({
    String? id,
    DateTime? timestamp,
    required this.type,
    this.audioPath,
    this.inputText,
    required this.transcript,
    required this.analysis,
    required this.formattedOutput,
    this.confidence,
    this.headerText,
    this.signatureText,
    this.patientName,
  }) : id = id ?? const Uuid().v4(),
       timestamp = timestamp ?? DateTime.now();

  /// Crea una copia del objeto con los campos modificados
  Consultation copyWith({
    String? id,
    DateTime? timestamp,
    ConsultationType? type,
    String? audioPath,
    String? inputText,
    String? transcript,
    String? analysis,
    String? formattedOutput,
    double? confidence,
    String? headerText,
    String? signatureText,
    String? patientName,
  }) {
    return Consultation(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      type: type ?? this.type,
      audioPath: audioPath ?? this.audioPath,
      inputText: inputText ?? this.inputText,
      transcript: transcript ?? this.transcript,
      analysis: analysis ?? this.analysis,
      formattedOutput: formattedOutput ?? this.formattedOutput,
      confidence: confidence ?? this.confidence,
      headerText: headerText ?? this.headerText,
      signatureText: signatureText ?? this.signatureText,
      patientName: patientName ?? this.patientName,
    );
  }

  /// Convierte a Map para persistencia en SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'type': type.name,
      'audio_path': audioPath,
      'input_text': inputText,
      'transcript': transcript,
      'analysis': analysis,
      'formatted_output': formattedOutput,
      'confidence': confidence,
      'header_text': headerText,
      'signature_text': signatureText,
      'patient_name': patientName,
    };
  }

  /// Crea un objeto Consultation desde un Map de SQLite
  factory Consultation.fromMap(Map<String, dynamic> map) {
    return Consultation(
      id: map['id'] as String,
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      type: ConsultationType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => ConsultationType.text,
      ),
      audioPath: map['audio_path'] as String?,
      inputText: map['input_text'] as String?,
      transcript: map['transcript'] as String,
      analysis: map['analysis'] as String,
      formattedOutput: map['formatted_output'] as String,
      confidence: map['confidence'] as double?,
      headerText: map['header_text'] as String?,
      signatureText: map['signature_text'] as String?,
      patientName: map['patient_name'] as String?,
    );
  }

  @override
  String toString() {
    return 'Consultation(id: $id, type: $type, timestamp: $timestamp)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Consultation && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
