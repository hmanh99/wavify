import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/entities/saved_playback_state.dart';
import '../models/song_model.dart';

abstract class ListenLocalDataSource {
  Future<void> savePlaybackState(SavedPlaybackState state);
  Future<SavedPlaybackState?> loadPlaybackState();
  Future<void> clearPlaybackState();
}

class ListenLocalDataSourceImpl implements ListenLocalDataSource {
  static const String _storageKey = 'wavify_last_playback_state';

  final FlutterSecureStorage? secureStorage;
  SavedPlaybackState? _inMemoryCache;

  ListenLocalDataSourceImpl({this.secureStorage});

  @override
  Future<void> savePlaybackState(SavedPlaybackState state) async {
    _inMemoryCache = state;
    if (secureStorage == null) return;

    try {
      final payload = {
        'playlist': state.playlist
            .map((song) => SongModel.fromEntity(song).toMap())
            .toList(),
        'currentIndex': state.currentIndex,
        'positionMs': state.position.inMilliseconds,
        'totalDurationMs': state.totalDuration.inMilliseconds,
        'isShuffle': state.isShuffle,
        'isRepeat': state.isRepeat,
      };
      await secureStorage!.write(
        key: _storageKey,
        value: jsonEncode(payload),
      );
    } catch (_) {}
  }

  @override
  Future<SavedPlaybackState?> loadPlaybackState() async {
    if (_inMemoryCache != null) {
      return _inMemoryCache;
    }
    if (secureStorage == null) return null;

    try {
      final raw = await secureStorage!.read(key: _storageKey);
      if (raw == null || raw.trim().isEmpty) return null;

      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;

      final rawPlaylist = decoded['playlist'];
      if (rawPlaylist is! List || rawPlaylist.isEmpty) return null;

      final playlist = rawPlaylist
          .whereType<Map>()
          .map((item) => SongModel.fromPayload(item))
          .toList();
      if (playlist.isEmpty) return null;

      final rawIndex = (decoded['currentIndex'] as num?)?.toInt() ?? 0;
      final currentIndex = rawIndex.clamp(0, playlist.length - 1);
      final rawPosMs = (decoded['positionMs'] as num?)?.toInt() ?? 0;
      final rawDurMs = (decoded['totalDurationMs'] as num?)?.toInt() ?? 0;

      final restored = SavedPlaybackState(
        playlist: playlist,
        currentIndex: currentIndex,
        position: Duration(milliseconds: rawPosMs > 0 ? rawPosMs : 0),
        totalDuration: Duration(milliseconds: rawDurMs > 0 ? rawDurMs : 0),
        isShuffle: decoded['isShuffle'] == true,
        isRepeat: decoded['isRepeat'] == true,
      );
      _inMemoryCache = restored;
      return restored;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> clearPlaybackState() async {
    _inMemoryCache = null;
    if (secureStorage == null) return;

    try {
      await secureStorage!.delete(key: _storageKey);
    } catch (_) {}
  }
}
