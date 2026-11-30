import 'package:equatable/equatable.dart';

import 'player_song_entity.dart';

class SavedPlaybackState extends Equatable {
  final List<PlayerSongEntity> playlist;
  final int currentIndex;
  final Duration position;
  final Duration totalDuration;
  final bool isShuffle;
  final bool isRepeat;

  const SavedPlaybackState({
    required this.playlist,
    this.currentIndex = 0,
    this.position = Duration.zero,
    this.totalDuration = Duration.zero,
    this.isShuffle = false,
    this.isRepeat = false,
  });

  @override
  List<Object?> get props => [
        playlist,
        currentIndex,
        position,
        totalDuration,
        isShuffle,
        isRepeat,
      ];
}
