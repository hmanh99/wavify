import 'dart:async';

import 'package:equatable/equatable.dart';

abstract class HistoryEvent extends Equatable {
  const HistoryEvent();

  @override
  List<Object?> get props => [];
}

class HistoryLoadRequested extends HistoryEvent {
  final bool isRefresh;
  final Completer<void>? completer;
  final int page;
  final int size;

  const HistoryLoadRequested({
    this.isRefresh = false,
    this.completer,
    this.page = 0,
    this.size = 10,
  });

  @override
  List<Object?> get props => [isRefresh, page, size];
}

class HistoryRecordRequested extends HistoryEvent {
  final String songId;

  const HistoryRecordRequested(this.songId);

  @override
  List<Object?> get props => [songId];
}

class HistoryClearRequested extends HistoryEvent {
  const HistoryClearRequested();
}

class HistorySessionCleared extends HistoryEvent {
  const HistorySessionCleared();
}

class HistoryDeleteItemRequested extends HistoryEvent {
  final String historyId;

  const HistoryDeleteItemRequested(this.historyId);

  @override
  List<Object?> get props => [historyId];
}
