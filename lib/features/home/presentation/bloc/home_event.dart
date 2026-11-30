import 'dart:async';

import 'package:equatable/equatable.dart';

abstract class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object?> get props => [];
}

class HomeLoadSongsRequested extends HomeEvent {
  final int page;
  final int size;

  const HomeLoadSongsRequested({this.page = 0, this.size = 10});

  @override
  List<Object?> get props => [page, size];
}

class HomeRefreshRequested extends HomeEvent {
  final Completer<void>? completer;
  final int? page;
  final int? size;

  const HomeRefreshRequested({this.completer, this.page, this.size});
}

class HomeSearchQueryChanged extends HomeEvent {
  final String query;

  const HomeSearchQueryChanged(this.query);

  @override
  List<Object?> get props => [query];
}

class HomeShuffleRecommendationsRequested extends HomeEvent {
  const HomeShuffleRecommendationsRequested();
}
