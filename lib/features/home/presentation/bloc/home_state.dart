import 'package:equatable/equatable.dart';
import '../../domain/entities/song_entity.dart';

abstract class HomeState extends Equatable {
  const HomeState();

  @override
  List<Object?> get props => [];
}

class HomeInitial extends HomeState {
  const HomeInitial();
}

class HomeLoading extends HomeState {
  const HomeLoading();
}

class HomeLoaded extends HomeState {
  final List<SongEntity> allSongs;
  final List<SongEntity> filteredSongs;
  final List<SongEntity> recommendedSongs;
  final String searchQuery;
  final int currentPage;
  final int pageSize;
  final int? _totalPages;
  final int? _totalElements;

  const HomeLoaded({
    required this.allSongs,
    required this.filteredSongs,
    List<SongEntity>? recommendedSongs,
    this.searchQuery = '',
    this.currentPage = 0,
    this.pageSize = 10,
    int? totalPages,
    int? totalElements,
  }) : recommendedSongs = recommendedSongs ?? allSongs,
       _totalPages = totalPages,
       _totalElements = totalElements;

  int get totalElements => _totalElements ?? allSongs.length;

  int get totalPages =>
      _totalPages ??
      (allSongs.isEmpty ? 1 : ((allSongs.length + pageSize - 1) ~/ pageSize));

  bool get isSearching => searchQuery.trim().isNotEmpty;

  @override
  List<Object?> get props => [
    allSongs,
    filteredSongs,
    recommendedSongs,
    searchQuery,
    currentPage,
    pageSize,
    totalPages,
    totalElements,
  ];
}

class HomeFailure extends HomeState {
  final String message;
  final List<SongEntity>? cachedSongs;

  const HomeFailure(this.message, {this.cachedSongs});

  @override
  List<Object?> get props => [message, cachedSongs];
}
