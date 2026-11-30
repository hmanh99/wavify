import 'package:equatable/equatable.dart';
import '../../domain/entities/song_entity.dart';

abstract class PlaylistEvent extends Equatable {
  const PlaylistEvent();

  @override
  List<Object?> get props => [];
}

class LoadPlaylistsRequested extends PlaylistEvent {
  final int page;
  final int size;

  const LoadPlaylistsRequested({this.page = 0, this.size = 10});

  @override
  List<Object?> get props => [page, size];
}

class RefreshPlaylistsRequested extends PlaylistEvent {
  final int? page;
  final int? size;

  const RefreshPlaylistsRequested({this.page, this.size});

  @override
  List<Object?> get props => [page, size];
}

class LoadPlaylistDetailRequested extends PlaylistEvent {
  final String playlistId;
  final int page;
  final int size;

  const LoadPlaylistDetailRequested(
    this.playlistId, {
    this.page = 0,
    this.size = 10,
  });

  @override
  List<Object?> get props => [playlistId, page, size];
}

class LoadPlaylistSongsPageRequested extends PlaylistEvent {
  final String playlistId;
  final int page;
  final int size;

  const LoadPlaylistSongsPageRequested(
    this.playlistId, {
    this.page = 0,
    this.size = 10,
  });

  @override
  List<Object?> get props => [playlistId, page, size];
}

class CreatePlaylistSubmitted extends PlaylistEvent {
  final String name;
  final String? description;
  final String? coverUrl;
  final String visibility;

  const CreatePlaylistSubmitted({
    required this.name,
    this.description,
    this.coverUrl,
    this.visibility = 'PUBLIC',
  });

  @override
  List<Object?> get props => [name, description, coverUrl, visibility];
}

class UpdatePlaylistSubmitted extends PlaylistEvent {
  final String playlistId;
  final String name;
  final String? description;
  final String? coverUrl;
  final String? visibility;

  const UpdatePlaylistSubmitted({
    required this.playlistId,
    required this.name,
    this.description,
    this.coverUrl,
    this.visibility,
  });

  @override
  List<Object?> get props => [playlistId, name, description, coverUrl, visibility];
}

class DeletePlaylistRequested extends PlaylistEvent {
  final String playlistId;

  const DeletePlaylistRequested(this.playlistId);

  @override
  List<Object?> get props => [playlistId];
}

class AddSongToPlaylistRequested extends PlaylistEvent {
  final String playlistId;
  final String songId;
  final SongEntity? song;

  const AddSongToPlaylistRequested({
    required this.playlistId,
    required this.songId,
    this.song,
  });

  @override
  List<Object?> get props => [playlistId, songId, song];
}

class AddSongsToPlaylistRequested extends PlaylistEvent {
  final String playlistId;
  final List<String> songIds;
  final List<SongEntity>? songs;

  const AddSongsToPlaylistRequested({
    required this.playlistId,
    required this.songIds,
    this.songs,
  });

  @override
  List<Object?> get props => [playlistId, songIds, songs];
}

class RemoveSongFromPlaylistRequested extends PlaylistEvent {
  final String playlistId;
  final String songId;

  const RemoveSongFromPlaylistRequested({
    required this.playlistId,
    required this.songId,
  });

  @override
  List<Object?> get props => [playlistId, songId];
}

class ReorderPlaylistSongsRequested extends PlaylistEvent {
  final String playlistId;
  final int oldIndex;
  final int newIndex;

  const ReorderPlaylistSongsRequested({
    required this.playlistId,
    required this.oldIndex,
    required this.newIndex,
  });

  @override
  List<Object?> get props => [playlistId, oldIndex, newIndex];
}

