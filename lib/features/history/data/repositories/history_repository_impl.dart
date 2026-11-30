import '../../../../core/models/paginated_result.dart';
import '../../domain/entities/history_entity.dart';
import '../../domain/repositories/history_repository.dart';
import '../datasources/history_local_data_source.dart';
import '../datasources/history_remote_data_source.dart';

class HistoryRepositoryImpl implements HistoryRepository {
  final HistoryRemoteDataSource remoteDataSource;
  final HistoryLocalDataSource localDataSource;

  HistoryRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<void> recordHistory(String songId) async {
    try {
      await remoteDataSource.recordHistory(songId);
    } catch (_) {
      // Allow fallback recording or silent fail on connection loss
      rethrow;
    }
  }

  @override
  Future<List<HistoryEntity>> getHistory({int page = 0, int size = 10}) async {
    final result = await getHistoryPage(page: page, size: size);
    return result.items;
  }

  @override
  Future<PaginatedResult<HistoryEntity>> getHistoryPage({
    int page = 0,
    int size = 10,
  }) async {
    try {
      final result = await remoteDataSource.getHistoryPage(
        page: page,
        size: size,
      );
      if (page == 0 && result.items.isNotEmpty) {
        await localDataSource.cacheHistory(result.items);
      }
      return result.map((item) => item);
    } catch (_) {
      if (page == 0) {
        final cached = await localDataSource.getCachedHistory();
        if (cached.isNotEmpty) {
          final safeSize = size > 0 ? size : PaginatedResult.defaultPageSize;
          return PaginatedResult<HistoryEntity>(
            items: cached,
            page: 0,
            size: safeSize,
            totalElements: cached.length,
            totalPages: (cached.length / safeSize).ceil().clamp(1, 1 << 30),
            isFirst: true,
            isLast: true,
          );
        }
      }
      rethrow;
    }
  }

  @override
  Future<void> clearHistory() async {
    try {
      await remoteDataSource.clearHistory();
    } catch (_) {}
    await localDataSource.clearHistory();
  }

  @override
  Future<void> deleteHistoryItem(String historyId) async {
    try {
      await remoteDataSource.deleteHistoryItem(historyId);
    } catch (_) {}
    await localDataSource.deleteHistoryItem(historyId);
  }
}
