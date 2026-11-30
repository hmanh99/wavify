import 'package:equatable/equatable.dart';
import '../../domain/entities/playlist_entity.dart';

enum PlaylistStatus { initial, loading, loaded, mutating, success, failure }

class PlaylistState extends Equatable {
  final List<PlaylistEntity> playlists;
  final PlaylistEntity? selectedPlaylist;
  final PlaylistStatus status;
  final String? message;
  final String? errorMessage;
  final int playlistsPage;
  final int playlistsPageSize;
  final int? _playlistsTotalPages;
  final int? _playlistsTotalElements;
  final int playlistSongsPage;
  final int playlistSongsPageSize;
  final int? _playlistSongsTotalPages;
  final int? _playlistSongsTotalElements;

  const PlaylistState({
    this.playlists = const [],
    this.selectedPlaylist,
    this.status = PlaylistStatus.initial,
    this.message,
    this.errorMessage,
    this.playlistsPage = 0,
    this.playlistsPageSize = 10,
    int? playlistsTotalPages,
    int? playlistsTotalElements,
    this.playlistSongsPage = 0,
    this.playlistSongsPageSize = 10,
    int? playlistSongsTotalPages,
    int? playlistSongsTotalElements,
  }) : _playlistsTotalPages = playlistsTotalPages,
       _playlistsTotalElements = playlistsTotalElements,
       _playlistSongsTotalPages = playlistSongsTotalPages,
       _playlistSongsTotalElements = playlistSongsTotalElements;

  int get playlistsTotalElements => _playlistsTotalElements ?? playlists.length;

  int get playlistsTotalPages =>
      _playlistsTotalPages ??
      (playlists.isEmpty
          ? 1
          : ((playlists.length + playlistsPageSize - 1) ~/ playlistsPageSize));

  int get playlistSongsTotalElements =>
      _playlistSongsTotalElements ??
      (selectedPlaylist?.songCount ?? selectedPlaylist?.songs.length ?? 0);

  int get playlistSongsTotalPages =>
      _playlistSongsTotalPages ??
      ((selectedPlaylist?.songs.isEmpty ?? true)
          ? 1
          : ((selectedPlaylist!.songs.length + playlistSongsPageSize - 1) ~/
                playlistSongsPageSize));

  bool get isLoading => status == PlaylistStatus.loading;
  bool get isMutating => status == PlaylistStatus.mutating;

  PlaylistState copyWith({
    List<PlaylistEntity>? playlists,
    PlaylistEntity? selectedPlaylist,
    bool clearSelectedPlaylist = false,
    PlaylistStatus? status,
    String? message,
    String? errorMessage,
    int? playlistsPage,
    int? playlistsPageSize,
    int? playlistsTotalPages,
    int? playlistsTotalElements,
    int? playlistSongsPage,
    int? playlistSongsPageSize,
    int? playlistSongsTotalPages,
    int? playlistSongsTotalElements,
  }) {
    final nextPlaylists = playlists ?? this.playlists;
    final nextSelected = clearSelectedPlaylist
        ? null
        : (selectedPlaylist ?? this.selectedPlaylist);
    return PlaylistState(
      playlists: nextPlaylists,
      selectedPlaylist: nextSelected,
      status: status ?? this.status,
      message: message,
      errorMessage: errorMessage,
      playlistsPage: playlistsPage ?? this.playlistsPage,
      playlistsPageSize: playlistsPageSize ?? this.playlistsPageSize,
      playlistsTotalPages: playlistsTotalPages ?? this.playlistsTotalPages,
      playlistsTotalElements:
          playlistsTotalElements ?? this.playlistsTotalElements,
      playlistSongsPage: playlistSongsPage ?? this.playlistSongsPage,
      playlistSongsPageSize:
          playlistSongsPageSize ?? this.playlistSongsPageSize,
      playlistSongsTotalPages:
          playlistSongsTotalPages ?? this.playlistSongsTotalPages,
      playlistSongsTotalElements:
          playlistSongsTotalElements ?? this.playlistSongsTotalElements,
    );
  }

  @override
  List<Object?> get props => [
    playlists,
    selectedPlaylist,
    status,
    message,
    errorMessage,
    playlistsPage,
    playlistsPageSize,
    playlistsTotalPages,
    playlistsTotalElements,
    playlistSongsPage,
    playlistSongsPageSize,
    playlistSongsTotalPages,
    playlistSongsTotalElements,
  ];
}
