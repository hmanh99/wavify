import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/clear_history_usecase.dart';
import '../../domain/usecases/delete_history_item_usecase.dart';
import '../../domain/usecases/get_history_usecase.dart';
import '../../domain/usecases/record_history_usecase.dart';
import 'history_event.dart';
import 'history_state.dart';

class HistoryBloc extends Bloc<HistoryEvent, HistoryState> {
  final GetHistoryUseCase getHistoryUseCase;
  final RecordHistoryUseCase recordHistoryUseCase;
  final ClearHistoryUseCase clearHistoryUseCase;
  final DeleteHistoryItemUseCase? deleteHistoryItemUseCase;

  HistoryBloc({
    required this.getHistoryUseCase,
    required this.recordHistoryUseCase,
    required this.clearHistoryUseCase,
    this.deleteHistoryItemUseCase,
  }) : super(const HistoryInitial()) {
    on<HistoryLoadRequested>(_onLoadRequested);
    on<HistoryRecordRequested>(_onRecordRequested);
    on<HistoryClearRequested>(_onClearRequested);
    on<HistorySessionCleared>(_onSessionCleared);
    on<HistoryDeleteItemRequested>(_onDeleteItemRequested);
  }

  Future<void> _onLoadRequested(
    HistoryLoadRequested event,
    Emitter<HistoryState> emit,
  ) async {
    if (!event.isRefresh) {
      emit(const HistoryLoading());
    }

    try {
      final result = await getHistoryUseCase.getPage(
        page: event.page,
        size: event.size,
      );
      emit(
        HistoryLoaded(
          result.items,
          currentPage: result.page,
          pageSize: result.size,
          totalPages: result.totalPages,
          totalElements: result.totalElements,
        ),
      );
    } catch (e) {
      if (!(event.isRefresh && state is HistoryLoaded)) {
        emit(HistoryFailure(e.toString().replaceAll('Exception: ', '')));
      }
    } finally {
      if (event.completer != null && !event.completer!.isCompleted) {
        event.completer!.complete();
      }
    }
  }

  Future<void> _onRecordRequested(
    HistoryRecordRequested event,
    Emitter<HistoryState> emit,
  ) async {
    try {
      await recordHistoryUseCase(event.songId);
    } catch (_) {}
  }

  Future<void> _onClearRequested(
    HistoryClearRequested event,
    Emitter<HistoryState> emit,
  ) async {
    try {
      await clearHistoryUseCase();
      emit(const HistoryLoaded([]));
    } catch (e) {
      emit(HistoryFailure(e.toString().replaceAll('Exception: ', '')));
    }
  }

  void _onSessionCleared(
    HistorySessionCleared event,
    Emitter<HistoryState> emit,
  ) {
    emit(const HistoryInitial());
  }

  Future<void> _onDeleteItemRequested(
    HistoryDeleteItemRequested event,
    Emitter<HistoryState> emit,
  ) async {
    if (state is! HistoryLoaded) return;
    final current = state as HistoryLoaded;
    final currentList = current.history;
    final updatedList = currentList
        .where((h) => h.id != event.historyId)
        .toList();
    final nextTotal = (current.totalElements - 1).clamp(0, 1 << 30);
    final nextTotalPages = nextTotal == 0
        ? 1
        : (nextTotal / current.pageSize).ceil();

    emit(
      HistoryLoaded(
        updatedList,
        currentPage: current.currentPage,
        pageSize: current.pageSize,
        totalPages: nextTotalPages,
        totalElements: nextTotal,
      ),
    );

    try {
      if (deleteHistoryItemUseCase != null) {
        await deleteHistoryItemUseCase!(event.historyId);
      }
      if (current.totalPages > 1 ||
          (updatedList.isEmpty && current.currentPage > 0)) {
        final targetPage = (updatedList.isEmpty && current.currentPage > 0)
            ? current.currentPage - 1
            : current.currentPage;
        final result = await getHistoryUseCase.getPage(
          page: targetPage,
          size: current.pageSize,
        );
        emit(
          HistoryLoaded(
            result.items,
            currentPage: result.page,
            pageSize: result.size,
            totalPages: result.totalPages,
            totalElements: result.totalElements,
          ),
        );
      }
    } catch (_) {}
  }
}
