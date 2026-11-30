import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/playback_bridge.dart';
import '../../data/datasources/audio_player_service.dart';
import '../../data/datasources/listen_local_data_source.dart';
import '../../data/models/song_model.dart';
import '../../data/repositories/listen_repository_impl.dart';
import '../../domain/entities/saved_playback_state.dart';
import '../../domain/repositories/listen_repository.dart';
import '../../domain/usecases/pause_song_usecase.dart';
import '../../domain/usecases/play_song_usecase.dart';
import '../../domain/usecases/record_listen_history_usecase.dart';
import '../../domain/usecases/resume_song_usecase.dart';
import '../../domain/usecases/seek_song_usecase.dart';
import '../../domain/usecases/stop_song_usecase.dart';
import 'player_event.dart';
import 'player_state.dart';

export '../../../../core/services/playback_bridge.dart' show TrackListenCallback;

class _PlayerStatusUpdated extends PlayerEvent {
  final AudioPlayerStatus status;
  const _PlayerStatusUpdated(this.status);

  @override
  List<Object?> get props => [status];
}

class _PlayerPositionUpdated extends PlayerEvent {
  final Duration position;
  const _PlayerPositionUpdated(this.position);

  @override
  List<Object?> get props => [position];
}

class _PlayerDurationUpdated extends PlayerEvent {
  final Duration duration;
  const _PlayerDurationUpdated(this.duration);

  @override
  List<Object?> get props => [duration];
}

class _PlayerTrackCompleted extends PlayerEvent {
  const _PlayerTrackCompleted();
}

typedef ToggleFavoriteSongCallback = Future<void> Function(
  SongModel song,
  bool targetFavorite,
);

class PlayerBloc extends Bloc<PlayerEvent, PlayerState> implements PlaybackBridge {
  final ListenRepository repository;
  final PlaySongUseCase playSongUseCase;
  final PauseSongUseCase pauseSongUseCase;
  final ResumeSongUseCase resumeSongUseCase;
  final StopSongUseCase stopSongUseCase;
  final SeekSongUseCase seekSongUseCase;
  final RecordListenHistoryUseCase recordListenHistoryUseCase;
  final AudioPlayerService? audioPlayerService;
  final TrackListenCallback? onRecordHistory;
  final ToggleFavoriteSongCallback? onToggleFavoriteSong;
  final Random _random = Random();
  final ValueNotifier<Set<String>> _favouriteSongIdsNotifier = ValueNotifier(const {});

  StreamSubscription<AudioPlayerStatus>? _statusSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<void>? _completeSub;

  bool _hasRecordedCurrentTrack = false;
  bool _advancedForCurrentTrack = false;
  int _lastSavedPositionSec = -1;
  int _pendingPlayRequests = 0;
  int _pendingRestoreRequests = 0;

  bool get hasPendingPlayback =>
      _pendingPlayRequests > 0 || _pendingRestoreRequests > 0;

  PlayerBloc._({
    required this.repository,
    required this.playSongUseCase,
    required this.pauseSongUseCase,
    required this.resumeSongUseCase,
    required this.stopSongUseCase,
    required this.seekSongUseCase,
    required this.recordListenHistoryUseCase,
    this.audioPlayerService,
    this.onRecordHistory,
    this.onToggleFavoriteSong,
  }) : super(const PlayerState()) {
    _registerEventHandlers();
    _initSubscriptions();
  }

  factory PlayerBloc({
    ListenRepository? repository,
    PlaySongUseCase? playSongUseCase,
    PauseSongUseCase? pauseSongUseCase,
    ResumeSongUseCase? resumeSongUseCase,
    StopSongUseCase? stopSongUseCase,
    SeekSongUseCase? seekSongUseCase,
    RecordListenHistoryUseCase? recordListenHistoryUseCase,
    AudioPlayerService? audioPlayerService,
    ListenLocalDataSource? localDataSource,
    TrackListenCallback? onRecordHistory,
    ToggleFavoriteSongCallback? onToggleFavoriteSong,
  }) {
    final ListenRepository resolvedRepo = repository ??
        (audioPlayerService != null
            ? ListenRepositoryImpl(
                audioPlayerService: audioPlayerService,
                localDataSource: localDataSource,
                onRecordHistory: onRecordHistory,
              )
            : throw ArgumentError('Either repository or audioPlayerService must be provided'));

    return PlayerBloc._(
      repository: resolvedRepo,
      playSongUseCase: playSongUseCase ?? PlaySongUseCase(resolvedRepo),
      pauseSongUseCase: pauseSongUseCase ?? PauseSongUseCase(resolvedRepo),
      resumeSongUseCase: resumeSongUseCase ?? ResumeSongUseCase(resolvedRepo),
      stopSongUseCase: stopSongUseCase ?? StopSongUseCase(resolvedRepo),
      seekSongUseCase: seekSongUseCase ?? SeekSongUseCase(resolvedRepo),
      recordListenHistoryUseCase:
          recordListenHistoryUseCase ?? RecordListenHistoryUseCase(resolvedRepo),
      audioPlayerService: audioPlayerService,
      onRecordHistory: onRecordHistory,
      onToggleFavoriteSong: onToggleFavoriteSong,
    );
  }

  @override
  Set<String> get favouriteSongIds => state.favouriteSongIds;

  @override
  ValueListenable<Set<String>> get favouriteSongIdsListenable => _favouriteSongIdsNotifier;

  @override
  void add(PlayerEvent event) {
    if (event is PlayerPlayPlaylistRequested || event is PlayerPlaySongRequested) {
      _pendingPlayRequests++;
    } else if (event is PlayerInitQueueRequested && event.playlist.isEmpty) {
      _pendingRestoreRequests++;
    }
    super.add(event);
  }

  @override
  void playPlaylist(List<Map<String, dynamic>> playlist, {int initialIndex = 0}) {
    add(PlayerPlayPlaylistRequested(playlist: playlist, initialIndex: initialIndex));
  }

  void _registerEventHandlers() {
    on<PlayerInitQueueRequested>(_onInitQueue);
    on<PlayerPlaySongRequested>(_onPlaySong);
    on<PlayerPlayPlaylistRequested>(_onPlayPlaylist);
    on<PlayerPlayPauseToggled>(_onPlayPauseToggled);
    on<PlayerNextRequested>(_onNextRequested);
    on<PlayerPreviousRequested>(_onPreviousRequested);
    on<PlayerSeekRequested>(_onSeekRequested);
    on<PlayerSelectIndexRequested>(_onSelectIndexRequested);
    on<PlayerShuffleToggled>(_onShuffleToggled);
    on<PlayerRepeatToggled>(_onRepeatToggled);
    on<PlayerFavoriteToggled>(_onFavoriteToggled);
    on<PlayerFavoritesSynced>(_onFavoritesSynced);
    on<PlayerPersistStateRequested>(_onPersistStateRequested);
    on<PlayerSessionCleared>(_onSessionCleared);

    on<_PlayerStatusUpdated>(_onStatusUpdated);
    on<_PlayerPositionUpdated>(_onPositionUpdated);
    on<_PlayerDurationUpdated>(_onDurationUpdated);
    on<_PlayerTrackCompleted>(_onTrackCompleted);
  }

  void _initSubscriptions() {
    _statusSub = repository.statusStream.listen((status) {
      add(_PlayerStatusUpdated(status));
    });
    _positionSub = repository.positionStream.listen((position) {
      add(_PlayerPositionUpdated(position));
    });
    _durationSub = repository.durationStream.listen((duration) {
      add(_PlayerDurationUpdated(duration));
    });
    _completeSub = repository.completeStream.listen((_) {
      add(const _PlayerTrackCompleted());
    });
  }

  Future<void> _onInitQueue(
    PlayerInitQueueRequested event,
    Emitter<PlayerState> emit,
  ) async {
    final songs = event.playlist.map(SongModel.fromPayload).toList();
    if (songs.isEmpty) {
      try {
        if (state.playlist.isNotEmpty) {
          return;
        }
        emit(state.copyWith(isRestoring: true));
        final saved = await repository.loadPlaybackState();
        if (saved != null && saved.playlist.isNotEmpty) {
          final restoredSongs = saved.playlist.map(SongModel.fromEntity).toList();
          final targetIndex =
              saved.currentIndex.clamp(0, restoredSongs.length - 1);
          final currentSong = restoredSongs[targetIndex];
          final totalDuration = saved.totalDuration > Duration.zero
              ? saved.totalDuration
              : currentSong.duration;
          final clampedPosition = saved.position < Duration.zero
              ? Duration.zero
              : (totalDuration > Duration.zero && saved.position > totalDuration
                  ? totalDuration
                  : saved.position);
          final favIds = Set<String>.from(state.favouriteSongIds)
            ..addAll(restoredSongs.where((s) => s.isFavourite).map((s) => s.id));

          _favouriteSongIdsNotifier.value = favIds;
          _lastSavedPositionSec = clampedPosition.inSeconds;

          emit(state.copyWith(
            playlist: restoredSongs,
            currentIndex: targetIndex,
            currentPosition: clampedPosition,
            totalDuration: totalDuration,
            isPlaying: false,
            status: AudioPlayerStatus.initial,
            isShuffle: saved.isShuffle,
            isRepeat: saved.isRepeat,
            isRestoring: false,
            favouriteSongIds: favIds,
          ));
          return;
        }

        emit(state.copyWith(
          playlist: const [],
          currentIndex: 0,
          currentPosition: Duration.zero,
          totalDuration: Duration.zero,
          isPlaying: false,
          isRestoring: false,
        ));
      } finally {
        _pendingRestoreRequests =
            (_pendingRestoreRequests - 1).clamp(0, 1000000);
      }
      return;
    }

    final targetIndex = event.initialIndex.clamp(0, songs.length - 1);
    final favIds = Set<String>.from(state.favouriteSongIds)
      ..addAll(songs.where((s) => s.isFavourite).map((s) => s.id));

    _favouriteSongIdsNotifier.value = favIds;
    _lastSavedPositionSec = 0;

    final nextState = state.copyWith(
      playlist: songs,
      currentIndex: targetIndex,
      currentPosition: Duration.zero,
      totalDuration: songs[targetIndex].duration,
      isPlaying: false,
      isRestoring: false,
      favouriteSongIds: favIds,
    );
    emit(nextState);
    _schedulePersistState(nextState);
  }

  Future<void> _onPlaySong(
    PlayerPlaySongRequested event,
    Emitter<PlayerState> emit,
  ) async {
    try {
      final song = SongModel.fromPayload(event.song);
      final existingIdx = state.playlist.indexWhere((s) => s.id == song.id);
      if (existingIdx >= 0) {
        await _playAtIndex(state.playlist, existingIdx, emit);
      } else {
        await _playAtIndex([song], 0, emit);
      }
    } finally {
      _pendingPlayRequests = (_pendingPlayRequests - 1).clamp(0, 1000000);
    }
  }

  Future<void> _onPlayPlaylist(
    PlayerPlayPlaylistRequested event,
    Emitter<PlayerState> emit,
  ) async {
    try {
      final songs = event.playlist.map(SongModel.fromPayload).toList();
      if (songs.isEmpty) return;

      final targetIndex = event.initialIndex.clamp(0, songs.length - 1);
      await _playAtIndex(songs, targetIndex, emit);
    } finally {
      _pendingPlayRequests = (_pendingPlayRequests - 1).clamp(0, 1000000);
    }
  }

  Future<void> _playAtIndex(
    List<SongModel> playlist,
    int index,
    Emitter<PlayerState> emit, {
    Duration initialPosition = Duration.zero,
  }) async {
    if (playlist.isEmpty || index < 0 || index >= playlist.length) return;

    _hasRecordedCurrentTrack = false;
    _advancedForCurrentTrack = false;

    final song = playlist[index];
    final effectiveDuration =
        (initialPosition > Duration.zero &&
                state.currentIndex == index &&
                state.totalDuration > Duration.zero)
            ? state.totalDuration
            : song.duration;
    final resumePosition = (effectiveDuration > Duration.zero &&
            initialPosition >= effectiveDuration)
        ? Duration.zero
        : (initialPosition < Duration.zero ? Duration.zero : initialPosition);

    final favIds = Set<String>.from(state.favouriteSongIds)
      ..addAll(playlist.where((s) => s.isFavourite).map((s) => s.id));

    _favouriteSongIdsNotifier.value = favIds;
    _lastSavedPositionSec = resumePosition.inSeconds;

    final nextState = state.copyWith(
      playlist: playlist,
      currentIndex: index,
      currentPosition: resumePosition,
      totalDuration: effectiveDuration,
      isPlaying: true,
      status: AudioPlayerStatus.playing,
      favouriteSongIds: favIds,
    );
    emit(nextState);
    _schedulePersistState(nextState);

    await playSongUseCase(
      song.fileUrl,
      fallbackDuration: effectiveDuration,
    );
    if (resumePosition > Duration.zero) {
      await seekSongUseCase(resumePosition);
      emit(state.copyWith(currentPosition: resumePosition));
    }
  }

  Future<void> _onPlayPauseToggled(
    PlayerPlayPauseToggled event,
    Emitter<PlayerState> emit,
  ) async {
    if (state.currentSong == null) return;

    if (state.isPlaying) {
      await pauseSongUseCase();
      final nextState = state.copyWith(
        isPlaying: false,
        status: AudioPlayerStatus.paused,
      );
      emit(nextState);
      _schedulePersistState(nextState);
    } else {
      if (repository.currentStatus == AudioPlayerStatus.paused) {
        await resumeSongUseCase();
        final nextState = state.copyWith(
          isPlaying: true,
          status: AudioPlayerStatus.playing,
        );
        emit(nextState);
        _schedulePersistState(nextState);
      } else {
        await _playAtIndex(
          state.playlist,
          state.currentIndex,
          emit,
          initialPosition: state.currentPosition,
        );
      }
    }
  }

  int _resolveNextIndex() {
    if (state.playlist.length <= 1) return 0;
    if (state.isShuffle) {
      int next = _random.nextInt(state.playlist.length);
      while (next == state.currentIndex) {
        next = _random.nextInt(state.playlist.length);
      }
      return next;
    }
    return (state.currentIndex + 1) % state.playlist.length;
  }

  Future<void> _onNextRequested(
    PlayerNextRequested event,
    Emitter<PlayerState> emit,
  ) async {
    if (state.playlist.isEmpty) return;
    final nextIndex = _resolveNextIndex();
    await _playAtIndex(state.playlist, nextIndex, emit);
  }

  Future<void> _onPreviousRequested(
    PlayerPreviousRequested event,
    Emitter<PlayerState> emit,
  ) async {
    if (state.playlist.isEmpty) return;
    final prevIndex =
        (state.currentIndex - 1 + state.playlist.length) % state.playlist.length;
    await _playAtIndex(state.playlist, prevIndex, emit);
  }

  Future<void> _onSeekRequested(
    PlayerSeekRequested event,
    Emitter<PlayerState> emit,
  ) async {
    await seekSongUseCase(event.position);
    _lastSavedPositionSec = event.position.inSeconds;
    final nextState = state.copyWith(currentPosition: event.position);
    emit(nextState);
    _schedulePersistState(nextState);
  }

  Future<void> _onSelectIndexRequested(
    PlayerSelectIndexRequested event,
    Emitter<PlayerState> emit,
  ) async {
    if (event.index < 0 || event.index >= state.playlist.length) return;
    await _playAtIndex(state.playlist, event.index, emit);
  }

  void _onShuffleToggled(
    PlayerShuffleToggled event,
    Emitter<PlayerState> emit,
  ) {
    final nextState = state.copyWith(isShuffle: !state.isShuffle);
    emit(nextState);
    _schedulePersistState(nextState);
  }

  void _onRepeatToggled(
    PlayerRepeatToggled event,
    Emitter<PlayerState> emit,
  ) {
    final nextState = state.copyWith(isRepeat: !state.isRepeat);
    emit(nextState);
    _schedulePersistState(nextState);
  }

  void _onFavoriteToggled(
    PlayerFavoriteToggled event,
    Emitter<PlayerState> emit,
  ) {
    final song = state.currentSong;
    if (song == null) return;

    final updatedFavs = Set<String>.from(state.favouriteSongIds);
    final bool targetFavorite;
    if (updatedFavs.contains(song.id)) {
      updatedFavs.remove(song.id);
      targetFavorite = false;
    } else {
      updatedFavs.add(song.id);
      targetFavorite = true;
    }

    _favouriteSongIdsNotifier.value = updatedFavs;
    final nextState = state.copyWith(favouriteSongIds: updatedFavs);
    emit(nextState);
    _schedulePersistState(nextState);

    if (onToggleFavoriteSong != null && song.id.isNotEmpty) {
      unawaited(
        onToggleFavoriteSong!(song, targetFavorite).catchError((_) {}),
      );
    }
  }

  void _onFavoritesSynced(
    PlayerFavoritesSynced event,
    Emitter<PlayerState> emit,
  ) {
    final synced = Set<String>.from(event.favouriteSongIds);
    _favouriteSongIdsNotifier.value = synced;
    final nextState = state.copyWith(favouriteSongIds: synced);
    emit(nextState);
    _schedulePersistState(nextState);
  }

  Future<void> _onPersistStateRequested(
    PlayerPersistStateRequested event,
    Emitter<PlayerState> emit,
  ) async {
    await _persistState(state);
  }

  Future<void> _onSessionCleared(
    PlayerSessionCleared event,
    Emitter<PlayerState> emit,
  ) async {
    if (state.isPlaying || repository.currentStatus == AudioPlayerStatus.paused) {
      await stopSongUseCase();
    }
    _hasRecordedCurrentTrack = false;
    _advancedForCurrentTrack = false;
    _lastSavedPositionSec = -1;
    _favouriteSongIdsNotifier.value = const {};
    emit(const PlayerState());
    await repository.clearPlaybackState();
  }

  void _onStatusUpdated(
    _PlayerStatusUpdated event,
    Emitter<PlayerState> emit,
  ) {
    final nextState = state.copyWith(
      status: event.status,
      isPlaying: event.status == AudioPlayerStatus.playing,
    );
    emit(nextState);
    if (event.status == AudioPlayerStatus.paused ||
        event.status == AudioPlayerStatus.stopped ||
        event.status == AudioPlayerStatus.completed) {
      _schedulePersistState(nextState);
    }
  }

  Future<void> _onPositionUpdated(
    _PlayerPositionUpdated event,
    Emitter<PlayerState> emit,
  ) async {
    final pos = event.position;
    final nextState = state.copyWith(currentPosition: pos);
    emit(nextState);

    if (nextState.playlist.isNotEmpty &&
        (_lastSavedPositionSec < 0 ||
            (pos.inSeconds - _lastSavedPositionSec).abs() >= 3)) {
      _lastSavedPositionSec = pos.inSeconds;
      _schedulePersistState(nextState);
    }

    final currentSong = state.currentSong;
    if (!_hasRecordedCurrentTrack &&
        pos.inSeconds >= 15 &&
        currentSong != null &&
        currentSong.id.isNotEmpty) {
      _hasRecordedCurrentTrack = true;
      unawaited(recordListenHistoryUseCase(currentSong.id).catchError((_) {}));
    }

    if (state.isPlaying &&
        state.totalDuration > Duration.zero &&
        pos >= state.totalDuration &&
        !_advancedForCurrentTrack) {
      _advancedForCurrentTrack = true;
      await _advanceOnComplete(emit);
    }
  }

  void _onDurationUpdated(
    _PlayerDurationUpdated event,
    Emitter<PlayerState> emit,
  ) {
    if (event.duration > Duration.zero) {
      emit(state.copyWith(totalDuration: event.duration));
    }
  }

  Future<void> _onTrackCompleted(
    _PlayerTrackCompleted event,
    Emitter<PlayerState> emit,
  ) async {
    if (_advancedForCurrentTrack) return;
    _advancedForCurrentTrack = true;
    await _advanceOnComplete(emit);
  }

  Future<void> _advanceOnComplete(Emitter<PlayerState> emit) async {
    if (state.playlist.isEmpty) return;
    if (state.isRepeat) {
      await _playAtIndex(state.playlist, state.currentIndex, emit);
    } else {
      final nextIndex = _resolveNextIndex();
      await _playAtIndex(state.playlist, nextIndex, emit);
    }
  }

  void _schedulePersistState(PlayerState targetState) {
    if (targetState.playlist.isEmpty) return;
    unawaited(_persistState(targetState).catchError((_) {}));
  }

  Future<void> _persistState(PlayerState targetState) async {
    if (targetState.playlist.isEmpty) return;
    final songsWithFavs = targetState.playlist
        .map(
          (song) => song.copyWith(
            isFavourite: targetState.favouriteSongIds.contains(song.id),
          ),
        )
        .toList();
    await repository.savePlaybackState(
      SavedPlaybackState(
        playlist: songsWithFavs,
        currentIndex: targetState.currentIndex.clamp(0, songsWithFavs.length - 1),
        position: targetState.currentPosition,
        totalDuration: targetState.totalDuration,
        isShuffle: targetState.isShuffle,
        isRepeat: targetState.isRepeat,
      ),
    );
  }

  @override
  Future<void> close() async {
    if (state.playlist.isNotEmpty) {
      await _persistState(state).catchError((_) {});
    }
    await _statusSub?.cancel();
    await _positionSub?.cancel();
    await _durationSub?.cancel();
    await _completeSub?.cancel();
    _favouriteSongIdsNotifier.dispose();
    return super.close();
  }
}
