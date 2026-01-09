import 'package:flutter/foundation.dart';

import '../models/consultation.dart';
import '../services/database_service.dart';

enum ConsultationFilter { all, audio, text }
enum ConsultationSort { newest, oldest }

/// Provider para manejar el historial de consultas
class ConsultationProvider extends ChangeNotifier {
  List<Consultation> _consultations = [];
  bool _isLoading = false;
  String _searchQuery = '';
  ConsultationFilter _filter = ConsultationFilter.all;
  ConsultationSort _sort = ConsultationSort.newest;

  // Getters
  List<Consultation> get consultations => _filteredConsultations;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  bool get isEmpty => _consultations.isEmpty;
  ConsultationFilter get filter => _filter;
  ConsultationSort get sort => _sort;

  /// Retorna las consultas filtradas por búsqueda, tipo y orden
  List<Consultation> get _filteredConsultations {
    List<Consultation> result = List.from(_consultations);

    // 1. Aplicar búsqueda
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      result = result.where((c) {
        final matchesContent = c.analysis.toLowerCase().contains(query) ||
            c.transcript.toLowerCase().contains(query);
        final matchesPatient = c.patientName?.toLowerCase().contains(query) ?? false;
        return matchesContent || matchesPatient;
      }).toList();
    }

    // 2. Aplicar filtro por tipo
    if (_filter != ConsultationFilter.all) {
      result = result.where((c) {
        if (_filter == ConsultationFilter.audio) {
          return c.type == ConsultationType.audio;
        } else {
          return c.type == ConsultationType.text;
        }
      }).toList();
    }

    // 3. Aplicar ordenamiento
    result.sort((a, b) {
      if (_sort == ConsultationSort.newest) {
        return b.timestamp.compareTo(a.timestamp);
      } else {
        return a.timestamp.compareTo(b.timestamp);
      }
    });

    return result;
  }

  ConsultationProvider() {
    loadConsultations();
  }

  /// Carga todas las consultas de la base de datos
  Future<void> loadConsultations() async {
    _isLoading = true;
    notifyListeners();

    try {
      _consultations = await DatabaseService.instance.getAllConsultations();
    } catch (e) {
      debugPrint('Error cargando consultas: $e');
      _consultations = [];
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Agrega una nueva consulta
  Future<void> addConsultation(Consultation consultation) async {
    try {
      await DatabaseService.instance.insertConsultation(consultation);
      _consultations.insert(0, consultation);
      notifyListeners();
    } catch (e) {
      debugPrint('Error agregando consulta: $e');
      rethrow;
    }
  }

  /// Actualiza una consulta existente
  Future<void> updateConsultation(Consultation consultation) async {
    try {
      await DatabaseService.instance.updateConsultation(consultation);

      final index = _consultations.indexWhere((c) => c.id == consultation.id);
      if (index != -1) {
        _consultations[index] = consultation;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error actualizando consulta: $e');
      rethrow;
    }
  }

  /// Elimina una consulta
  Future<void> deleteConsultation(String id) async {
    try {
      await DatabaseService.instance.deleteConsultation(id);
      _consultations.removeWhere((c) => c.id == id);
      notifyListeners();
    } catch (e) {
      debugPrint('Error eliminando consulta: $e');
      rethrow;
    }
  }

  /// Elimina todas las consultas
  Future<void> deleteAllConsultations() async {
    try {
      await DatabaseService.instance.deleteAllConsultations();
      _consultations.clear();
      notifyListeners();
    } catch (e) {
      debugPrint('Error eliminando todas las consultas: $e');
      rethrow;
    }
  }

  /// Actualiza el query de búsqueda
  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  /// Limpia la búsqueda
  void clearSearch() {
    _searchQuery = '';
    notifyListeners();
  }

  /// Cambia el filtro de tipo
  void setFilter(ConsultationFilter filter) {
    _filter = filter;
    notifyListeners();
  }

  /// Cambia el ordenamiento
  void setSort(ConsultationSort sort) {
    _sort = sort;
    notifyListeners();
  }

  /// Obtiene una consulta por ID
  Consultation? getConsultationById(String id) {
    try {
      return _consultations.firstWhere((c) => c.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Refresca las consultas
  Future<void> refresh() async {
    await loadConsultations();
  }
}
