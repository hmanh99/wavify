import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/delete_song_usecase.dart';
import '../../domain/usecases/get_my_songs_usecase.dart';
import '../../domain/usecases/update_song_usecase.dart';
import '../../domain/usecases/upload_song_usecase.dart';
import 'upload_event.dart';
import 'upload_state.dart';

class UploadBloc extends Bloc<UploadEvent, UploadState> {
  final UploadSongUseCase uploadSongUseCase;
  final UpdateSongUseCase updateSongUseCase;
  final DeleteSongUseCase deleteSongUseCase;
  final GetMySongsUseCase getMySongsUseCase;

  UploadBloc({
    required this.uploadSongUseCase,
    required this.updateSongUseCase,
    required this.deleteSongUseCase,
    required this.getMySongsUseCase,
  }) : super(const UploadInitial()) {
    on<UploadSongSubmitted>(_onUploadSong);
    on<UploadProgressUpdated>(_onUploadProgress);
    on<LoadMySongsRequested>(_onLoadMySongs);
    on<UpdateSongSubmitted>(_onUpdateSong);
    on<DeleteSongRequested>(_onDeleteSong);
  }

  Future<void> _onUploadSong(
    UploadSongSubmitted event,
    Emitter<UploadState> emit,
  ) async {
    if (event.title.trim().isEmpty) {
      emit(
        UploadFailure(
          'Tiêu đề bài hát không được để trống',
          songs: state.songs,
          currentPage: state.currentPage,
          pageSize: state.pageSize,
          totalPages: state.totalPages,
          totalElements: state.totalElements,
        ),
      );
      return;
    }

    if ((event.audioPath == null || event.audioPath!.isEmpty) &&
        (event.audioBytes == null || event.audioBytes!.isEmpty)) {
      emit(
        UploadFailure(
          'Vui lòng chọn tệp âm thanh (MP3/WAV)',
          songs: state.songs,
          currentPage: state.currentPage,
          pageSize: state.pageSize,
          totalPages: state.totalPages,
          totalElements: state.totalElements,
        ),
      );
      return;
    }

    emit(
      UploadInProgress(
        0.05,
        songs: state.songs,
        currentPage: state.currentPage,
        pageSize: state.pageSize,
        totalPages: state.totalPages,
        totalElements: state.totalElements,
      ),
    );

    try {
      final uploadedSong = await uploadSongUseCase(
        title: event.title.trim(),
        artist: event.artist.trim(),
        album: event.album?.trim(),
        visibility: event.visibility,
        audioPath: event.audioPath,
        audioBytes: event.audioBytes,
        audioFileName: event.audioFileName,
        coverPath: event.coverPath,
        coverBytes: event.coverBytes,
        coverFileName: event.coverFileName,
        onSendProgress: (sent, total) {
          if (total > 0 && !isClosed) {
            add(UploadProgressUpdated((sent / total).clamp(0.0, 1.0)));
          }
        },
      );

      final alreadyPresent = state.songs.any((s) => s.id == uploadedSong.id);
      final updatedList = [
        uploadedSong,
        ...state.songs.where((s) => s.id != uploadedSong.id),
      ].take(state.pageSize).toList();
      final nextTotal = alreadyPresent
          ? state.totalElements
          : state.totalElements + 1;
      final nextTotalPages = nextTotal == 0
          ? 1
          : ((nextTotal + state.pageSize - 1) ~/ state.pageSize);
      emit(
        UploadSuccess(
          uploadedSong,
          'Tải lên bài hát thành công!',
          songs: updatedList,
          currentPage: state.currentPage,
          pageSize: state.pageSize,
          totalPages: nextTotalPages,
          totalElements: nextTotal,
        ),
      );
      emit(
        MySongsLoaded(
          updatedList,
          currentPage: state.currentPage,
          pageSize: state.pageSize,
          totalPages: nextTotalPages,
          totalElements: nextTotal,
        ),
      );
    } catch (e) {
      emit(
        UploadFailure(
          _cleanError(e),
          songs: state.songs,
          currentPage: state.currentPage,
          pageSize: state.pageSize,
          totalPages: state.totalPages,
          totalElements: state.totalElements,
        ),
      );
    }
  }

  void _onUploadProgress(
    UploadProgressUpdated event,
    Emitter<UploadState> emit,
  ) {
    if (state is UploadInProgress) {
      emit(
        UploadInProgress(
          event.progress,
          songs: state.songs,
          currentPage: state.currentPage,
          pageSize: state.pageSize,
          totalPages: state.totalPages,
          totalElements: state.totalElements,
        ),
      );
    }
  }

  Future<void> _onLoadMySongs(
    LoadMySongsRequested event,
    Emitter<UploadState> emit,
  ) async {
    emit(
      MySongsLoading(
        songs: state.songs,
        currentPage: event.page,
        pageSize: event.size,
        totalPages: state.totalPages,
        totalElements: state.totalElements,
      ),
    );
    try {
      final result = await getMySongsUseCase.getPage(
        page: event.page,
        size: event.size,
      );
      emit(
        MySongsLoaded(
          result.items,
          currentPage: result.page,
          pageSize: result.size,
          totalPages: result.totalPages,
          totalElements: result.totalElements,
        ),
      );
    } catch (e) {
      emit(
        UploadFailure(
          _cleanError(e),
          songs: state.songs,
          currentPage: state.currentPage,
          pageSize: state.pageSize,
          totalPages: state.totalPages,
          totalElements: state.totalElements,
        ),
      );
    }
  }

  Future<void> _onUpdateSong(
    UpdateSongSubmitted event,
    Emitter<UploadState> emit,
  ) async {
    if (event.title.trim().isEmpty) {
      emit(
        UploadFailure(
          'Tiêu đề bài hát không được để trống',
          songs: state.songs,
          currentPage: state.currentPage,
          pageSize: state.pageSize,
          totalPages: state.totalPages,
          totalElements: state.totalElements,
        ),
      );
      return;
    }

    emit(
      MySongsLoading(
        songs: state.songs,
        currentPage: state.currentPage,
        pageSize: state.pageSize,
        totalPages: state.totalPages,
        totalElements: state.totalElements,
      ),
    );

    try {
      final updated = await updateSongUseCase(
        songId: event.songId,
        title: event.title.trim(),
        artist: event.artist.trim(),
        album: event.album?.trim(),
        visibility: event.visibility,
      );

      final hasSong = state.songs.any((s) => s.id == updated.id);
      final updatedList = hasSong
          ? state.songs.map((s) => s.id == updated.id ? updated : s).toList()
          : [updated, ...state.songs];
      final nextTotal = hasSong ? state.totalElements : state.totalElements + 1;
      emit(
        SongOperationSuccess(
          'Cập nhật bài hát thành công!',
          songs: updatedList,
          currentPage: state.currentPage,
          pageSize: state.pageSize,
          totalPages: state.totalPages,
          totalElements: nextTotal,
        ),
      );
      emit(
        MySongsLoaded(
          updatedList,
          currentPage: state.currentPage,
          pageSize: state.pageSize,
          totalPages: state.totalPages,
          totalElements: nextTotal,
        ),
      );
    } catch (e) {
      emit(
        UploadFailure(
          _cleanError(e),
          songs: state.songs,
          currentPage: state.currentPage,
          pageSize: state.pageSize,
          totalPages: state.totalPages,
          totalElements: state.totalElements,
        ),
      );
    }
  }

  Future<void> _onDeleteSong(
    DeleteSongRequested event,
    Emitter<UploadState> emit,
  ) async {
    emit(
      MySongsLoading(
        songs: state.songs,
        currentPage: state.currentPage,
        pageSize: state.pageSize,
        totalPages: state.totalPages,
        totalElements: state.totalElements,
      ),
    );

    try {
      await deleteSongUseCase(event.songId);
      final updatedList = state.songs.where((s) => s.id != event.songId).toList();
      final nextTotal = (state.totalElements - 1).clamp(0, 1 << 30);
      final nextTotalPages = nextTotal == 0
          ? 1
          : ((nextTotal + state.pageSize - 1) ~/ state.pageSize);
      emit(
        SongOperationSuccess(
          'Đã xóa bài hát thành công!',
          songs: updatedList,
          currentPage: state.currentPage,
          pageSize: state.pageSize,
          totalPages: nextTotalPages,
          totalElements: nextTotal,
        ),
      );
      if (updatedList.isEmpty && state.currentPage > 0) {
        final targetPage = (state.currentPage - 1).clamp(0, nextTotalPages - 1);
        final refreshed = await getMySongsUseCase.getPage(
          page: targetPage,
          size: state.pageSize,
        );
        emit(
          MySongsLoaded(
            refreshed.items,
            currentPage: refreshed.page,
            pageSize: refreshed.size,
            totalPages: refreshed.totalPages,
            totalElements: refreshed.totalElements,
          ),
        );
      } else {
        emit(
          MySongsLoaded(
            updatedList,
            currentPage: state.currentPage,
            pageSize: state.pageSize,
            totalPages: nextTotalPages,
            totalElements: nextTotal,
          ),
        );
      }
    } catch (e) {
      emit(
        UploadFailure(
          _cleanError(e),
          songs: state.songs,
          currentPage: state.currentPage,
          pageSize: state.pageSize,
          totalPages: state.totalPages,
          totalElements: state.totalElements,
        ),
      );
    }
  }

  String _cleanError(dynamic error) {
    final str = error.toString();
    if (str.startsWith('Exception: ')) {
      return str.substring('Exception: '.length);
    }
    return str;
  }
}
