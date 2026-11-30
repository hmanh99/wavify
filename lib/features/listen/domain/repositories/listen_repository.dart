import '../entities/audio_player_status.dart';
import '../entities/saved_playback_state.dart';

abstract class ListenRepository {
  Stream<AudioPlayerStatus> get statusStream;
  Stream<Duration> get positionStream;
  Stream<Duration> get durationStream;
  Stream<void> get completeStream;

  AudioPlayerStatus get currentStatus;
  Duration get currentPosition;
  Duration get currentDuration;

  Future<void> play(String? url, {Duration? fallbackDuration});
  Future<void> pause();
  Future<void> resume();
  Future<void> stop();
  Future<void> seek(Duration newPosition);
  Future<void> setVolume(double volume);
  Future<void> recordListenHistory(String songId);
  Future<void> savePlaybackState(SavedPlaybackState state);
  Future<SavedPlaybackState?> loadPlaybackState();
  Future<void> clearPlaybackState();
  Future<void> dispose();
}
