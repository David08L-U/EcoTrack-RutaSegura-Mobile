import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Servicio multimedia encargado de reproducir el audio local de alerta
/// desde `assets/audio/` usando `audioplayers` y liberar recursos en `dispose()`.
class AlertAudioService {
  /// Ruta relativa al prefijo por defecto (`assets/`) de `audioplayers`.
  static const String impactAlertAsset = 'audio/impact_alert.wav';

  final AudioPlayer? _injectedPlayer;
  AudioPlayer? _player;
  StreamSubscription<PlayerState>? _playerStateSubscription;
  StreamSubscription<void>? _playerCompleteSubscription;
  bool _isPlaying = false;
  bool _isDisposed = false;

  VoidCallback? _onPlaybackChanged;

  AlertAudioService({AudioPlayer? player}) : _injectedPlayer = player;

  bool get isPlaying => _isPlaying;

  void setOnPlaybackChanged(VoidCallback? callback) {
    _onPlaybackChanged = callback;
  }

  AudioPlayer _ensurePlayer() {
    if (_player != null) return _player!;

    final player = _injectedPlayer ?? AudioPlayer();
    _player = player;

    _playerStateSubscription = player.onPlayerStateChanged.listen(
      (state) {
        final playing = state == PlayerState.playing;
        if (_isPlaying != playing) {
          _isPlaying = playing;
          _onPlaybackChanged?.call();
        }
      },
      onError: (_) {},
    );

    _playerCompleteSubscription = player.onPlayerComplete.listen(
      (_) {
        if (_isPlaying) {
          _isPlaying = false;
          _onPlaybackChanged?.call();
        }
      },
      onError: (_) {},
    );

    return player;
  }

  /// Reproduce el sonido local `assets/audio/impact_alert.wav` al dispararse
  /// una alerta de impacto.
  Future<void> playImpactAlert() async {
    if (_isDisposed) return;

    try {
      final player = _ensurePlayer();
      await player.stop();
      await player.play(AssetSource(impactAlertAsset));
    } catch (_) {
      // Evita fallos en entornos sin backend de audio nativo (ej. tests).
    }
  }

  /// Detiene inmediatamente la reproducción de la alerta sonora.
  Future<void> stop() async {
    if (_isDisposed || _player == null) return;

    try {
      await _player!.stop();
    } catch (_) {
      // Ignora errores de canal cuando no hay plataforma de audio activa.
    } finally {
      if (_isPlaying) {
        _isPlaying = false;
        _onPlaybackChanged?.call();
      }
    }
  }

  /// Cancela todas las suscripciones de audio y libera el reproductor.
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    _onPlaybackChanged = null;

    await _playerStateSubscription?.cancel();
    _playerStateSubscription = null;

    await _playerCompleteSubscription?.cancel();
    _playerCompleteSubscription = null;

    final player = _player;
    _player = null;
    if (player != null) {
      try {
        await player.stop();
      } catch (_) {}
      try {
        await player.dispose();
      } catch (_) {}
    }
  }
}
