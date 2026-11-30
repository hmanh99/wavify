import 'package:equatable/equatable.dart';
import '../../domain/entities/song_entity.dart';

abstract class UploadState extends Equatable {
  final List<SongEntity> songs;
  final int currentPage;
  final int pageSize;
  final int? _totalPages;
  final int? _totalElements;

  const UploadState({
    this.songs = const [],
    this.currentPage = 0,
    this.pageSize = 10,
    int? totalPages,
    int? totalElements,
  }) : _totalPages = totalPages,
       _totalElements = totalElements;

  int get totalElements => _totalElements ?? songs.length;

  int get totalPages =>
      _totalPages ??
      (songs.isEmpty ? 1 : ((songs.length + pageSize - 1) ~/ pageSize));

  @override
  List<Object?> get props => [
    songs,
    currentPage,
    pageSize,
    totalPages,
    totalElements,
  ];
}

class UploadInitial extends UploadState {
  const UploadInitial({
    super.songs,
    super.currentPage,
    super.pageSize,
    super.totalPages,
    super.totalElements,
  });
}

class UploadInProgress extends UploadState {
  final double progress;

  const UploadInProgress(
    this.progress, {
    super.songs,
    super.currentPage,
    super.pageSize,
    super.totalPages,
    super.totalElements,
  });

  @override
  List<Object?> get props => [
    progress,
    songs,
    currentPage,
    pageSize,
    totalPages,
    totalElements,
  ];
}

class UploadSuccess extends UploadState {
  final SongEntity song;
  final String message;

  const UploadSuccess(
    this.song,
    this.message, {
    super.songs,
    super.currentPage,
    super.pageSize,
    super.totalPages,
    super.totalElements,
  });

  @override
  List<Object?> get props => [
    song,
    message,
    songs,
    currentPage,
    pageSize,
    totalPages,
    totalElements,
  ];
}

class MySongsLoading extends UploadState {
  const MySongsLoading({
    super.songs,
    super.currentPage,
    super.pageSize,
    super.totalPages,
    super.totalElements,
  });
}

class MySongsLoaded extends UploadState {
  const MySongsLoaded(
    List<SongEntity> songs, {
    super.currentPage,
    super.pageSize,
    super.totalPages,
    super.totalElements,
  }) : super(songs: songs);
}

class SongOperationSuccess extends UploadState {
  final String message;

  const SongOperationSuccess(
    this.message, {
    super.songs,
    super.currentPage,
    super.pageSize,
    super.totalPages,
    super.totalElements,
  });

  @override
  List<Object?> get props => [
    message,
    songs,
    currentPage,
    pageSize,
    totalPages,
    totalElements,
  ];
}

class UploadFailure extends UploadState {
  final String message;

  const UploadFailure(
    this.message, {
    super.songs,
    super.currentPage,
    super.pageSize,
    super.totalPages,
    super.totalElements,
  });

  @override
  List<Object?> get props => [
    message,
    songs,
    currentPage,
    pageSize,
    totalPages,
    totalElements,
  ];
}
