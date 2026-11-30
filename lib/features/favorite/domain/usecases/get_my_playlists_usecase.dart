import '../../../../core/models/paginated_result.dart';
import '../entities/playlist_entity.dart';
import '../repositories/playlist_repository.dart';

class GetMyPlaylistsUseCase {
  final PlaylistRepository repository;

  GetMyPlaylistsUseCase(this.repository);

  Future<List<PlaylistEntity>> call() async {
    return await repository.getMyPlaylists();
  }

  Future<PaginatedResult<PlaylistEntity>> getPage({
    int page = 0,
    int size = 10,
  }) async {
    return await repository.getMyPlaylistsPage(page: page, size: size);
  }
}

