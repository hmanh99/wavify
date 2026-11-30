import '../../../../core/models/paginated_result.dart';
import '../entities/playlist_entity.dart';
import '../repositories/playlist_repository.dart';

class SearchPublicPlaylistsUseCase {
  final PlaylistRepository repository;

  SearchPublicPlaylistsUseCase(this.repository);

  Future<List<PlaylistEntity>> call({
    String? keyword,
    int page = 0,
    int size = 10,
  }) {
    return repository.searchPublicPlaylists(
      keyword: keyword,
      page: page,
      size: size,
    );
  }

  Future<PaginatedResult<PlaylistEntity>> getPage({
    String? keyword,
    int page = 0,
    int size = 10,
  }) {
    return repository.searchPublicPlaylistsPage(
      keyword: keyword,
      page: page,
      size: size,
    );
  }
}
