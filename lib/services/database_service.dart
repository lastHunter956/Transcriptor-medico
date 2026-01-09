import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../config/constants.dart';
import '../models/consultation.dart';
import '../models/signature.dart';

/// Servicio para persistencia en SQLite
class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  /// Obtiene la instancia de la base de datos
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB(AppConstants.databaseName);
    return _database!;
  }

  /// Inicializa la base de datos
  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return await openDatabase(
      path,
      version: AppConstants.databaseVersion,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  /// Crea las tablas de la base de datos
  Future<void> _createDB(Database db, int version) async {
    // Tabla de consultas
    await db.execute('''
      CREATE TABLE ${AppConstants.tableConsultations} (
        id TEXT PRIMARY KEY,
        timestamp INTEGER NOT NULL,
        type TEXT NOT NULL,
        audio_path TEXT,
        input_text TEXT,
        transcript TEXT NOT NULL,
        analysis TEXT NOT NULL,
        formatted_output TEXT NOT NULL,
        confidence REAL,
        header_text TEXT,
        signature_text TEXT,
        patient_name TEXT
      )
    ''');

    // Índice para optimizar queries por fecha
    await db.execute('''
      CREATE INDEX idx_consultations_timestamp 
      ON ${AppConstants.tableConsultations} (timestamp DESC)
    ''');

    // Tabla de firmas
    await db.execute('''
      CREATE TABLE ${AppConstants.tableSignatures} (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        content TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        is_default INTEGER DEFAULT 0
      )
    ''');
  }

  /// Actualiza la base de datos cuando cambia la versión
  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Agregar columna patient_name a consultas existentes
      await db.execute('''
        ALTER TABLE ${AppConstants.tableConsultations}
        ADD COLUMN patient_name TEXT
      ''');
    }
  }

  // ==================== MÉTODOS PARA CONSULTAS ====================

  /// Inserta una nueva consulta
  Future<void> insertConsultation(Consultation consultation) async {
    final db = await database;
    await db.insert(
      AppConstants.tableConsultations,
      consultation.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Obtiene todas las consultas ordenadas por fecha descendente
  Future<List<Consultation>> getAllConsultations() async {
    final db = await database;
    final result = await db.query(
      AppConstants.tableConsultations,
      orderBy: 'timestamp DESC',
    );
    return result.map((map) => Consultation.fromMap(map)).toList();
  }

  /// Obtiene una consulta por su ID
  Future<Consultation?> getConsultationById(String id) async {
    final db = await database;
    final result = await db.query(
      AppConstants.tableConsultations,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (result.isEmpty) return null;
    return Consultation.fromMap(result.first);
  }

  /// Actualiza una consulta existente
  Future<void> updateConsultation(Consultation consultation) async {
    final db = await database;
    await db.update(
      AppConstants.tableConsultations,
      consultation.toMap(),
      where: 'id = ?',
      whereArgs: [consultation.id],
    );
  }

  /// Elimina una consulta por su ID
  Future<void> deleteConsultation(String id) async {
    final db = await database;
    await db.delete(
      AppConstants.tableConsultations,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Elimina todas las consultas
  Future<void> deleteAllConsultations() async {
    final db = await database;
    await db.delete(AppConstants.tableConsultations);
  }

  /// Busca consultas por texto en análisis o transcripción
  Future<List<Consultation>> searchConsultations(String query) async {
    final db = await database;
    final searchQuery = '%$query%';
    final result = await db.query(
      AppConstants.tableConsultations,
      where: 'analysis LIKE ? OR transcript LIKE ?',
      whereArgs: [searchQuery, searchQuery],
      orderBy: 'timestamp DESC',
    );
    return result.map((map) => Consultation.fromMap(map)).toList();
  }

  // ==================== MÉTODOS PARA FIRMAS ====================

  /// Inserta una nueva firma
  Future<void> insertSignature(Signature signature) async {
    final db = await database;

    // Si es predeterminada, desmarcar las demás
    if (signature.isDefault) {
      await _clearDefaultSignature(db);
    }

    await db.insert(
      AppConstants.tableSignatures,
      signature.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Obtiene todas las firmas ordenadas por fecha de creación
  Future<List<Signature>> getAllSignatures() async {
    final db = await database;
    final result = await db.query(
      AppConstants.tableSignatures,
      orderBy: 'created_at DESC',
    );
    return result.map((map) => Signature.fromMap(map)).toList();
  }

  /// Obtiene una firma por su ID
  Future<Signature?> getSignatureById(String id) async {
    final db = await database;
    final result = await db.query(
      AppConstants.tableSignatures,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (result.isEmpty) return null;
    return Signature.fromMap(result.first);
  }

  /// Obtiene la firma predeterminada
  Future<Signature?> getDefaultSignature() async {
    final db = await database;
    final result = await db.query(
      AppConstants.tableSignatures,
      where: 'is_default = ?',
      whereArgs: [1],
      limit: 1,
    );
    if (result.isEmpty) return null;
    return Signature.fromMap(result.first);
  }

  /// Actualiza una firma existente
  Future<void> updateSignature(Signature signature) async {
    final db = await database;

    // Si es predeterminada, desmarcar las demás
    if (signature.isDefault) {
      await _clearDefaultSignature(db);
    }

    await db.update(
      AppConstants.tableSignatures,
      signature.toMap(),
      where: 'id = ?',
      whereArgs: [signature.id],
    );
  }

  /// Elimina una firma por su ID
  Future<void> deleteSignature(String id) async {
    final db = await database;
    await db.delete(
      AppConstants.tableSignatures,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Marca una firma como predeterminada
  Future<void> setDefaultSignature(String id) async {
    final db = await database;
    await _clearDefaultSignature(db);
    await db.update(
      AppConstants.tableSignatures,
      {'is_default': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Limpia el flag de predeterminada de todas las firmas
  Future<void> _clearDefaultSignature(Database db) async {
    await db.update(
      AppConstants.tableSignatures,
      {'is_default': 0},
      where: 'is_default = ?',
      whereArgs: [1],
    );
  }

  /// Cierra la base de datos
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
