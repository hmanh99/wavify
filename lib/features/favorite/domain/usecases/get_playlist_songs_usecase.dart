import '../../../../core/models/paginated_result.dart';
import '../entities/song_entity.dart';
import '../repositories/playlist_repository.dart';

class GetPlaylistSongsUseCase {
  final PlaylistRepository repository;

  GetPlaylistSongsUseCase(this.repository);

  Future<PaginatedResult<SongEntity>> call(
    String playlistId, {
    int page = 0,
    int size = 10,
  }) {
    return repository.getPlaylistSongsPage(playlistId, page: page, size: size);
  }
}
