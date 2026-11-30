import 'package:equatable/equatable.dart';
import '../../domain/entities/history_entity.dart';

abstract class HistoryState extends Equatable {
  const HistoryState();

  @override
  List<Object?> get props => [];
}

class HistoryInitial extends HistoryState {
  const HistoryInitial();
}

class HistoryLoading extends HistoryState {
  const HistoryLoading();
}

class HistoryLoaded extends HistoryState {
  final List<HistoryEntity> history;
  final int currentPage;
  final int pageSize;
  final int? _totalPages;
  final int? _totalElements;

  const HistoryLoaded(
    this.history, {
    this.currentPage = 0,
    this.pageSize = 10,
    int? totalPages,
    int? totalElements,
  }) : _totalPages = totalPages,
       _totalElements = totalElements;

  int get totalElements => _totalElements ?? history.length;

  int get totalPages =>
      _totalPages ??
      (history.isEmpty ? 1 : ((history.length + pageSize - 1) ~/ pageSize));

  @override
  List<Object?> get props => [
    history,
    currentPage,
    pageSize,
    totalPages,
    totalElements,
  ];
}

class HistoryFailure extends HistoryState {
  final String message;

  const HistoryFailure(this.message);

  @override
  List<Object?> get props => [message];
}
