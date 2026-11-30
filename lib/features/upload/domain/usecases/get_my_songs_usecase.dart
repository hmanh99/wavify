import '../../../../core/models/paginated_result.dart';
import '../entities/song_entity.dart';
import '../repositories/song_repository.dart';

class GetMySongsUseCase {
  final SongRepository repository;

  GetMySongsUseCase(this.repository);

  Future<List<SongEntity>> call() {
    return repository.getMySongs();
  }

  Future<PaginatedResult<SongEntity>> getPage({int page = 0, int size = 10}) {
    return repository.getMySongsPage(page: page, size: size);
  }
}

