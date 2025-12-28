import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';

import '../config/constants.dart';

/// Estado de la grabación
enum RecordingState {
  idle,
  recording,
  paused,
  stopped,
}

/// Estado de reproducción
enum PlaybackState {
  idle,
  playing,
  paused,
  stopped,
}

/// Servicio para grabar y reproducir audio
class AudioService {
  static final AudioService instance = AudioService._init();

  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();

  RecordingState _recordingState = RecordingState.idle;
  PlaybackState _playbackState = PlaybackState.idle;

  Timer? _durationTimer;
  Duration _currentDuration = Duration.zero;
  String? _currentRecordingPath;

  // Stream controllers
  final _durationController = StreamController<Duration>.broadcast();
  final _recordingStateController =
      StreamController<RecordingState>.broadcast();
  final _playbackStateController = StreamController<PlaybackState>.broadcast();
  final _amplitudeController = StreamController<double>.broadcast();

  AudioService._init() {
    _setupPlayerListeners();
  }

  // Getters
  RecordingState get recordingState => _recordingState;
  PlaybackState get playbackState => _playbackState;
  Duration get currentDuration => _currentDuration;
  String? get currentRecordingPath => _currentRecordingPath;

  // Streams
  Stream<Duration> get durationStream => _durationController.stream;
  Stream<RecordingState> get recordingStateStream =>
      _recordingStateController.stream;
  Stream<PlaybackState> get playbackStateStream =>
      _playbackStateController.stream;
  Stream<double> get amplitudeStream => _amplitudeController.stream;

  /// Configura los listeners del reproductor
  void _setupPlayerListeners() {
    _player.onPlayerStateChanged.listen((state) {
      switch (state) {
        case PlayerState.playing:
          _setPlaybackState(PlaybackState.playing);
          break;
        case PlayerState.paused:
          _setPlaybackState(PlaybackState.paused);
          break;
        case PlayerState.stopped:
        case PlayerState.completed:
          _setPlaybackState(PlaybackState.stopped);
          break;
        case PlayerState.disposed:
          _setPlaybackState(PlaybackState.idle);
          break;
      }
    });
  }

  /// Obtiene la calidad de grabación según la configuración
  AudioEncoder _getEncoder(String quality) {
    switch (quality) {
      case AppConstants.qualityHigh:
        return AudioEncoder.aacLc;
      case AppConstants.qualityMedium:
        return AudioEncoder.aacEld;
      case AppConstants.qualityLow:
        return AudioEncoder.aacHe;
      default:
        return AudioEncoder.aacLc;
    }
  }

  /// Obtiene el bitrate según la calidad
  int _getBitRate(String quality) {
    switch (quality) {
      case AppConstants.qualityHigh:
        return 128000;
      case AppConstants.qualityMedium:
        return 64000;
      case AppConstants.qualityLow:
        return 32000;
      default:
        return 128000;
    }
  }

  /// Verifica si el micrófono tiene permisos
  Future<bool> hasPermission() async {
    return await _recorder.hasPermission();
  }

  /// Obtiene el directorio de grabaciones
  Future<String> _getRecordingsDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final recordingsDir = Directory('${appDir.path}/audios');

    if (!await recordingsDir.exists()) {
      await recordingsDir.create(recursive: true);
    }

    return recordingsDir.path;
  }

  /// Genera una ruta única para la grabación
  Future<String> _generateRecordingPath() async {
    final dir = await _getRecordingsDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return '$dir/recording_$timestamp.m4a';
  }

  /// Inicia la grabación
  Future<void> startRecording(
      {String quality = AppConstants.qualityHigh}) async {
    if (_recordingState == RecordingState.recording) return;

    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) {
      throw Exception('No hay permisos de micrófono');
    }

    _currentRecordingPath = await _generateRecordingPath();
    _currentDuration = Duration.zero;

    await _recorder.start(
      RecordConfig(
        encoder: _getEncoder(quality),
        bitRate: _getBitRate(quality),
        sampleRate: 44100,
      ),
      path: _currentRecordingPath!,
    );

    _setRecordingState(RecordingState.recording);
    _startDurationTimer();
    _startAmplitudeMonitor();
  }

  /// Detiene la grabación
  Future<String?> stopRecording() async {
    if (_recordingState != RecordingState.recording) return null;

    _stopDurationTimer();
    final path = await _recorder.stop();
    _setRecordingState(RecordingState.stopped);

    // Validar duración mínima
    if (_currentDuration.inSeconds < AppConstants.minRecordingDurationSeconds) {
      // Eliminar archivo si es muy corto
      if (path != null) {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      }
      throw Exception(AppStrings.recordingTooShort);
    }

    return path;
  }

  /// Cancela la grabación actual
  Future<void> cancelRecording() async {
    if (_recordingState != RecordingState.recording) return;

    _stopDurationTimer();
    await _recorder.stop();
    _setRecordingState(RecordingState.idle);

    // Eliminar archivo temporal
    if (_currentRecordingPath != null) {
      final file = File(_currentRecordingPath!);
      if (await file.exists()) {
        await file.delete();
      }
    }
    _currentRecordingPath = null;
    _currentDuration = Duration.zero;
  }

  /// Inicia el timer de duración
  void _startDurationTimer() {
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _currentDuration += const Duration(seconds: 1);
      _durationController.add(_currentDuration);

      // Auto-detener al llegar al límite
      if (_currentDuration.inSeconds >=
          AppConstants.maxRecordingDurationSeconds) {
        stopRecording();
      }
    });
  }

  /// Detiene el timer de duración
  void _stopDurationTimer() {
    _durationTimer?.cancel();
    _durationTimer = null;
  }

  /// Inicia el monitoreo de amplitud para el waveform
  void _startAmplitudeMonitor() {
    Timer.periodic(const Duration(milliseconds: 100), (timer) async {
      if (_recordingState != RecordingState.recording) {
        timer.cancel();
        return;
      }

      try {
        final amplitude = await _recorder.getAmplitude();
        // Normalizar el valor de amplitud (dBFS a 0-1)
        final normalized = (amplitude.current + 60) / 60;
        _amplitudeController.add(normalized.clamp(0.0, 1.0));
      } catch (e) {
        // Ignorar errores de amplitud
      }
    });
  }

  /// Actualiza el estado de grabación
  void _setRecordingState(RecordingState state) {
    _recordingState = state;
    _recordingStateController.add(state);
  }

  /// Actualiza el estado de reproducción
  void _setPlaybackState(PlaybackState state) {
    _playbackState = state;
    _playbackStateController.add(state);
  }

  /// Reproduce un archivo de audio
  Future<void> playAudio(String path) async {
    await _player.play(DeviceFileSource(path));
  }

  /// Pausa la reproducción
  Future<void> pauseAudio() async {
    await _player.pause();
  }

  /// Reanuda la reproducción
  Future<void> resumeAudio() async {
    await _player.resume();
  }

  /// Detiene la reproducción
  Future<void> stopAudio() async {
    await _player.stop();
  }

  /// Obtiene la duración de un archivo de audio
  Future<Duration?> getAudioDuration(String path) async {
    try {
      await _player.setSource(DeviceFileSource(path));
      return await _player.getDuration();
    } catch (e) {
      return null;
    }
  }

  /// Resetea el servicio a estado inicial
  void reset() {
    _currentDuration = Duration.zero;
    _currentRecordingPath = null;
    _setRecordingState(RecordingState.idle);
  }

  /// Limpia archivos de audio antiguos (más de 30 días)
  Future<int> cleanOldAudioFiles() async {
    final dir = await _getRecordingsDirectory();
    final directory = Directory(dir);

    if (!await directory.exists()) return 0;

    final now = DateTime.now();
    final maxAge = Duration(days: AppConstants.cacheMaxAgeDays);
    int deletedCount = 0;

    await for (final entity in directory.list()) {
      if (entity is File) {
        final stat = await entity.stat();
        final age = now.difference(stat.modified);

        if (age > maxAge) {
          await entity.delete();
          deletedCount++;
        }
      }
    }

    return deletedCount;
  }

  /// Guarda un archivo seleccionado en el directorio de la app
  Future<String> saveSelectedFile(File sourceFile) async {
    final dir = await _getRecordingsDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final extension = sourceFile.path.split('.').last;
    final destPath = '$dir/selected_$timestamp.$extension';

    await sourceFile.copy(destPath);
    return destPath;
  }

  /// Libera recursos
  void dispose() {
    _stopDurationTimer();
    _recorder.dispose();
    _player.dispose();
    _durationController.close();
    _recordingStateController.close();
    _playbackStateController.close();
    _amplitudeController.close();
  }
}
