import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wavify/core/models/paginated_result.dart';
import 'package:wavify/core/router/app_router.dart';
import 'package:wavify/core/di/service_locator.dart';
import 'package:wavify/core/theme/app_theme.dart';
import 'package:wavify/core/widgets/app_pagination_bar.dart';
import 'package:wavify/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wavify/features/upload/data/datasources/song_remote_data_source.dart';
import 'package:wavify/features/upload/data/models/song_creation_request_model.dart';
import 'package:wavify/features/upload/data/models/song_response_model.dart';
import 'package:wavify/features/upload/data/models/song_update_request_model.dart';
import 'package:wavify/features/upload/domain/entities/song_entity.dart';
import 'package:wavify/features/upload/domain/repositories/song_repository.dart';
import 'package:wavify/features/upload/domain/usecases/delete_song_usecase.dart';
import 'package:wavify/features/upload/domain/usecases/get_my_songs_usecase.dart';
import 'package:wavify/features/upload/domain/usecases/update_song_usecase.dart';
import 'package:wavify/features/upload/domain/usecases/upload_song_usecase.dart';
import 'package:wavify/features/upload/presentation/bloc/upload_bloc.dart';
import 'package:wavify/features/upload/presentation/bloc/upload_event.dart';
import 'package:wavify/features/upload/presentation/bloc/upload_state.dart';
import 'package:wavify/features/upload/presentation/pages/upload_music_page.dart';
import 'package:wavify/features/upload/presentation/widgets/my_songs_list_view.dart';

class MockSongRepository implements SongRepository {
  final List<SongEntity> storedSongs = [
    const SongEntity(
      id: 'song-1',
      title: 'Echoes of Dawn',
      artist: 'Sarwar Jahan',
      album: 'Golden Sky',
      durationSec: 215,
      fileUrl: 'https://cloudinary.com/audio/echoes.mp3',
      coverUrl: 'https://cloudinary.com/image/echoes.jpg',
      visibility: 'PUBLIC',
    ),
  ];

  bool deleteCalled = false;
  bool updateCalled = false;
  bool uploadCalled = false;

  @override
  Future<SongEntity> uploadSong({
    required String title,
    required String artist,
    String? album,
    required String visibility,
    String? audioPath,
    Uint8List? audioBytes,
    String? audioFileName,
    String? coverPath,
    Uint8List? coverBytes,
    String? coverFileName,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    uploadCalled = true;
    onSendProgress?.call(100, 100);
    final newSong = SongEntity(
      id: 'song-new-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      artist: artist,
      album: album,
      durationSec: 180,
      fileUrl: 'https://cloudinary.com/audio/new.mp3',
      coverUrl: 'https://cloudinary.com/image/new.jpg',
      visibility: visibility,
    );
    storedSongs.insert(0, newSong);
    return newSong;
  }

  @override
  Future<SongEntity> updateSong({
    required String songId,
    required String title,
    required String artist,
    String? album,
    required String visibility,
  }) async {
    updateCalled = true;
    final index = storedSongs.indexWhere((s) => s.id == songId);
    final updated = SongEntity(
      id: songId,
      title: title,
      artist: artist,
      album: album,
      fileUrl: index != -1 ? storedSongs[index].fileUrl : '',
      coverUrl: index != -1 ? storedSongs[index].coverUrl : '',
      visibility: visibility,
    );
    if (index != -1) {
      storedSongs[index] = updated;
    }
    return updated;
  }

  @override
  Future<void> deleteSong(String songId) async {
    deleteCalled = true;
    storedSongs.removeWhere((s) => s.id == songId);
  }

  @override
  Future<List<SongEntity>> getMySongs() async {
    return List.from(storedSongs);
  }

  @override
  Future<PaginatedResult<SongEntity>> getMySongsPage({
    int page = 0,
    int size = 10,
  }) async {
    final totalElements = storedSongs.length;
    final totalPages = totalElements == 0 ? 1 : (totalElements / size).ceil();
    final safePage = page.clamp(0, totalPages - 1);
    final start = safePage * size;
    final end = (start + size).clamp(0, totalElements);
    final items = start < totalElements
        ? storedSongs.sublist(start, end)
        : <SongEntity>[];
    return PaginatedResult<SongEntity>(
      items: items,
      page: safePage,
      size: size,
      totalElements: totalElements,
      totalPages: totalPages,
      isFirst: safePage == 0,
      isLast: safePage >= totalPages - 1,
    );
  }
}

class _MockUploadHttpAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;
  _MockUploadHttpAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  setUp(() async {
    await sl.reset();
    await initAuthDependencies();
    await initUploadDependencies();

    // Use MockSongRepository for testing
    if (sl.isRegistered<SongRepository>()) {
      sl.unregister<SongRepository>();
    }
    sl.registerLazySingleton<SongRepository>(() => MockSongRepository());

    if (sl.isRegistered<UploadBloc>()) {
      sl.unregister<UploadBloc>();
    }
    sl.registerFactory<UploadBloc>(
      () => UploadBloc(
        uploadSongUseCase: sl<UploadSongUseCase>(),
        updateSongUseCase: sl<UpdateSongUseCase>(),
        deleteSongUseCase: sl<DeleteSongUseCase>(),
        getMySongsUseCase: sl<GetMySongsUseCase>(),
      ),
    );
  });

  group('Song Models & Requests Serialization Tests', () {
    test('SongResponseModel parses Spring Boot ApiResponse result map', () {
      final json = {
        'code': 200,
        'message': 'Upload song success',
        'result': {
          'id': 'uuid-1234',
          'title': 'Neon Nights',
          'artist': 'Cyberpunk Artist',
          'album': 'Future 2077',
          'durationSec': 240,
          'fileUrl': 'https://cloudinary.com/wavify/songs/neon.mp3',
          'coverUrl': 'https://cloudinary.com/wavify/covers/neon.jpg',
          'uploaderId': 'user-999',
          'visibility': 'PUBLIC',
          'status': 'READY',
          'createdAt': '2026-11-08T10:00:00Z',
        }
      };

      final song = SongResponseModel.fromJson(json);
      expect(song.id, 'uuid-1234');
      expect(song.title, 'Neon Nights');
      expect(song.artist, 'Cyberpunk Artist');
      expect(song.album, 'Future 2077');
      expect(song.durationSec, 240);
      expect(song.fileUrl, contains('neon.mp3'));
      expect(song.coverUrl, contains('neon.jpg'));
      expect(song.visibility, 'PUBLIC');
      expect(song.isPublic, isTrue);
      expect(song.status, 'READY');
      expect(song.createdAt, isNotNull);
    });

    test('SongCreationRequestModel and SongUpdateRequestModel toJson format correctly', () {
      const createReq = SongCreationRequestModel(
        title: 'Track A',
        artist: 'Artist A',
        album: 'Album A',
        visibility: 'PUBLIC',
      );
      final createJson = createReq.toJson();
      expect(createJson['title'], 'Track A');
      expect(createJson['artist'], 'Artist A');
      expect(createJson['album'], 'Album A');
      expect(createJson['visibility'], 'PUBLIC');

      const updateReq = SongUpdateRequestModel(
        title: 'Track Updated',
        artist: 'Artist Updated',
        visibility: 'PRIVATE',
      );
      final updateJson = updateReq.toJson();
      expect(updateJson['title'], 'Track Updated');
      expect(updateJson['artist'], 'Artist Updated');
      expect(updateJson['visibility'], 'PRIVATE');
      expect(updateJson.containsKey('album'), isFalse);
    });
  });

  group('UploadBloc Unit Tests (Upload, Update, Delete, MySongs)', () {
    late MockSongRepository mockRepo;
    late UploadSongUseCase uploadUseCase;
    late UpdateSongUseCase updateUseCase;
    late DeleteSongUseCase deleteUseCase;
    late GetMySongsUseCase getMySongsUseCase;
    late UploadBloc bloc;

    setUp(() {
      mockRepo = MockSongRepository();
      uploadUseCase = UploadSongUseCase(mockRepo);
      updateUseCase = UpdateSongUseCase(mockRepo);
      deleteUseCase = DeleteSongUseCase(mockRepo);
      getMySongsUseCase = GetMySongsUseCase(mockRepo);

      bloc = UploadBloc(
        uploadSongUseCase: uploadUseCase,
        updateSongUseCase: updateUseCase,
        deleteSongUseCase: deleteUseCase,
        getMySongsUseCase: getMySongsUseCase,
      );
    });

    tearDown(() {
      bloc.close();
    });

    test('LoadMySongsRequested fetches songs from repository', () async {
      bloc.add(const LoadMySongsRequested());

      await expectLater(
        bloc.stream,
        emitsInOrder([
          const MySongsLoading(),
          MySongsLoaded(mockRepo.storedSongs),
        ]),
      );
    });

    test('UploadSongSubmitted validates empty title', () async {
      bloc.add(
        const UploadSongSubmitted(
          title: '',
          artist: 'Sarwar',
          visibility: 'PUBLIC',
          audioPath: '/dummy/song.mp3',
        ),
      );

      await expectLater(
        bloc.stream,
        emits(const UploadFailure('Tiêu đề bài hát không được để trống')),
      );
    });

    test('UploadSongSubmitted successfully uploads and prepends song', () async {
      bloc.add(
        UploadSongSubmitted(
          title: 'New Track 2026',
          artist: 'Sarwar',
          album: 'Single',
          visibility: 'PUBLIC',
          audioBytes: Uint8List.fromList([1, 2, 3]),
          audioFileName: 'track.mp3',
        ),
      );

      await expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<UploadState>((s) => s is UploadInProgress),
          predicate<UploadState>((s) => s is UploadSuccess && s.song.title == 'New Track 2026'),
          predicate<UploadState>((s) => s is MySongsLoaded && s.songs.first.title == 'New Track 2026'),
        ]),
      );
      expect(mockRepo.uploadCalled, isTrue);
    });

    test('UpdateSongSubmitted calls updateSong and updates list', () async {
      bloc.emit(MySongsLoaded(List.from(mockRepo.storedSongs)));
      bloc.add(
        const UpdateSongSubmitted(
          songId: 'song-1',
          title: 'Echoes of Dawn (Remastered)',
          artist: 'Sarwar Jahan',
          visibility: 'PRIVATE',
        ),
      );

      await expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<UploadState>((s) => s is MySongsLoading),
          predicate<UploadState>((s) => s is SongOperationSuccess),
          predicate<UploadState>((s) =>
              s is MySongsLoaded && s.songs.any((s) => s.title == 'Echoes of Dawn (Remastered)')),
        ]),
      );
      expect(mockRepo.updateCalled, isTrue);
    });

    test('DeleteSongRequested calls deleteSong and removes from list', () async {
      bloc.add(const DeleteSongRequested('song-1'));

      await expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<UploadState>((s) => s is MySongsLoading),
          predicate<UploadState>((s) => s is SongOperationSuccess && s.message.contains('Đã xóa')),
          predicate<UploadState>((s) => s is MySongsLoaded && s.songs.isEmpty),
        ]),
      );
      expect(mockRepo.deleteCalled, isTrue);
    });
  });

  group('Upload Music Route & Page Widget Tests', () {
    test('AppRouter contains upload route constant', () {
      expect(AppRouter.upload, '/upload');
    });

    testWidgets('UploadMusicPage renders audio picker, inputs and submit button',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const UploadMusicPage(),
        ),
      );
      await tester.pump();

      expect(find.text('Đăng tải bài hát'), findsOneWidget);
      expect(find.text('Audio File'), findsOneWidget);
      expect(find.text('Nhấn để chọn file'), findsOneWidget);
      expect(find.text('Thông tin bài hát'), findsOneWidget);
      expect(find.text('Tiêu đề'), findsOneWidget);
      expect(find.text('Nghệ sĩ'), findsOneWidget);
      expect(find.text('Hiển thị'), findsOneWidget);
      expect(find.text('Public'), findsOneWidget);
      expect(find.text('Private'), findsOneWidget);
      expect(find.text('Đăng bài hát'), findsOneWidget);
    });

    testWidgets('AppRouter can navigate to /upload via router', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        BlocProvider<AuthBloc>(
          create: (_) => sl<AuthBloc>(),
          child: MaterialApp.router(
            routerConfig: AppRouter.router,
          ),
        ),
      );
      await tester.pump();

      AppRouter.router.go(AppRouter.upload);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(UploadMusicPage), findsOneWidget);
    });

    testWidgets('My Songs tab aligns list from top to bottom instead of centering vertically',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const UploadMusicPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to My Songs tab
      await tester.tap(find.text('Bài hát của tôi'));
      await tester.pumpAndSettle();

      final tabBarViewRect = tester.getRect(find.byType(TabBarView));
      final firstSongRect = tester.getRect(find.text('Echoes of Dawn'));

      // Song list should start near the top of TabBarView, not vertically centered
      expect(firstSongRect.top - tabBarViewRect.top, lessThan(100));
    });

    testWidgets('MySongsListView paginates 10 songs per page on the frontend',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      List<SongEntity> buildSongs(int count) {
        return List.generate(
          count,
          (i) => SongEntity(
            id: 'song-${i + 1}',
            title: 'Song ${i + 1}',
            artist: 'Artist ${i + 1}',
            durationSec: 180,
            fileUrl: 'https://example.com/${i + 1}.mp3',
            visibility: 'PUBLIC',
          ),
        );
      }

      // 10 songs -> 1 page, no pagination bar
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: MySongsListView(songs: buildSongs(10)),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Song 1'), findsOneWidget);
      expect(find.text('Song 10'), findsOneWidget);
      expect(find.byTooltip('Trang sau'), findsNothing);

      // 25 songs -> 3 pages (10, 10, 5)
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: MySongsListView(songs: buildSongs(25)),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Song 1'), findsOneWidget);
      expect(find.text('Song 10'), findsOneWidget);
      expect(find.text('Song 11'), findsNothing);
      expect(find.text('1-10 / 25 bài hát'), findsOneWidget);

      // Go to page 2
      final nextBtn = find.byTooltip('Trang sau');
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(find.text('Song 1'), findsNothing);
      expect(find.text('Song 11'), findsOneWidget);
      expect(find.text('Song 20'), findsOneWidget);
      expect(find.text('Song 21'), findsNothing);
      expect(find.text('11-20 / 25 bài hát'), findsOneWidget);

      // Go to page 3
      await tester.ensureVisible(find.text('3'));
      await tester.tap(find.text('3'));
      await tester.pumpAndSettle();

      expect(find.text('Song 21'), findsOneWidget);
      expect(find.text('Song 25'), findsOneWidget);
      expect(find.text('21-25 / 25 bài hát'), findsOneWidget);

      // Shrinking list clamps page back to valid last page (e.g. 15 songs -> page 2)
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: MySongsListView(songs: buildSongs(15)),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Song 11'), findsOneWidget);
      expect(find.text('Song 15'), findsOneWidget);
      expect(find.text('11-15 / 15 bài hát'), findsOneWidget);
    });

    test('SongRemoteDataSource parses /songs/my-songs Spring Page<SongResponse>', () async {
      final dio = Dio();
      Map<String, dynamic>? capturedQuery;
      String? capturedPath;
      dio.httpClientAdapter = _MockUploadHttpAdapter((options) async {
        capturedPath = options.path;
        capturedQuery = options.queryParameters;
        return ResponseBody.fromString(
          jsonEncode({
            'code': 200,
            'message': 'Success',
            'result': {
              'content': [
                {
                  'id': 'my-11',
                  'title': 'Track 11',
                  'artist': 'Artist 11',
                  'durationSec': 195,
                  'fileUrl': 'https://example.com/11.mp3',
                  'visibility': 'PUBLIC',
                },
              ],
              'number': 1,
              'size': 10,
              'totalElements': 11,
              'totalPages': 2,
              'first': false,
              'last': true,
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final ds = SongRemoteDataSourceImpl(dio: dio);
      final result = await ds.getMySongsPage(page: 1);

      expect(capturedPath, '/api/v1/songs/my-songs');
      expect(capturedQuery?['page'], 1);
      expect(capturedQuery?['size'], 10);
      expect(result.page, 1);
      expect(result.size, 10);
      expect(result.totalElements, 11);
      expect(result.totalPages, 2);
      expect(result.items.length, 1);
      expect(result.items.first.id, 'my-11');
    });

    test('UploadBloc loads requested page and tracks server pagination state', () async {
      final repo = MockSongRepository();
      repo.storedSongs.clear();
      repo.storedSongs.addAll(
        List.generate(
          15,
          (i) => SongEntity(
            id: 's-${i + 1}',
            title: 'Uploaded ${i + 1}',
            artist: 'Artist',
            durationSec: 180,
            fileUrl: 'https://example.com/${i + 1}.mp3',
          ),
        ),
      );
      final bloc = UploadBloc(
        uploadSongUseCase: UploadSongUseCase(repo),
        updateSongUseCase: UpdateSongUseCase(repo),
        deleteSongUseCase: DeleteSongUseCase(repo),
        getMySongsUseCase: GetMySongsUseCase(repo),
      );
      addTearDown(bloc.close);

      bloc.add(const LoadMySongsRequested(page: 1));
      await expectLater(
        bloc.stream,
        emitsThrough(
          predicate<UploadState>(
            (s) =>
                s is MySongsLoaded &&
                s.currentPage == 1 &&
                s.pageSize == 10 &&
                s.totalPages == 2 &&
                s.totalElements == 15 &&
                s.songs.length == 5 &&
                s.songs.first.title == 'Uploaded 11',
          ),
        ),
      );
    });

    testWidgets('AppPaginationBar renders << < 1 2 ... n > >> and supports first, last, and jump to any page', (tester) async {
      int currentPage = 1;

      Widget buildBar() {
        return StatefulBuilder(
          builder: (context, setState) {
            return MaterialApp(
              theme: AppTheme.darkTheme,
              home: Scaffold(
                body: Center(
                  child: AppPaginationBar(
                    currentPage: currentPage,
                    totalPages: 10,
                    startItem: (currentPage - 1) * 10 + 1,
                    endItem: currentPage * 10,
                    totalItems: 100,
                    onPageChanged: (page) {
                      setState(() => currentPage = page);
                    },
                  ),
                ),
              ),
            );
          },
        );
      }

      await tester.pumpWidget(buildBar());
      await tester.pumpAndSettle();

      // Page 1 shows << < 1 2 ... 10 > >> horizontally without wrapping inside AppCard
      expect(find.byTooltip('Trang đầu'), findsOneWidget);
      expect(find.byTooltip('Trang trước'), findsOneWidget);
      expect(find.byTooltip('Trang sau'), findsOneWidget);
      expect(find.byTooltip('Trang cuối'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('...'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      expect(find.text('Trang 1/10'), findsOneWidget);
      expect(
        tester.getCenter(find.text('1')).dy,
        tester.getCenter(find.text('2')).dy,
      );
      expect(
        tester.getCenter(find.text('2')).dy,
        tester.getCenter(find.text('10')).dy,
      );

      // Go to last page (10)
      await tester.tap(find.byTooltip('Trang cuối'));
      await tester.pumpAndSettle();
      expect(currentPage, 10);
      expect(find.text('Trang 10/10'), findsOneWidget);

      // Go to previous page (9)
      await tester.tap(find.byTooltip('Trang trước'));
      await tester.pumpAndSettle();
      expect(currentPage, 9);

      // Go to first page (1)
      await tester.tap(find.byTooltip('Trang đầu'));
      await tester.pumpAndSettle();
      expect(currentPage, 1);

      // Tap "..." to jump to page 5 (first test invalid value, then valid 5)
      await tester.tap(find.text('...'));
      await tester.pumpAndSettle();
      expect(find.text('Đi tới trang'), findsWidgets);

      await tester.enterText(find.byType(TextField), '99');
      await tester.tap(find.widgetWithText(FilledButton, 'Đi tới trang'));
      await tester.pumpAndSettle();
      expect(find.text('Vui lòng nhập số trang từ 1 đến 10'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '5');
      await tester.tap(find.widgetWithText(FilledButton, 'Đi tới trang'));
      await tester.pumpAndSettle();
      expect(currentPage, 5);
      expect(find.text('Trang 5/10'), findsOneWidget);

      // Tap "Trang 5/10" pill to jump to page 8
      await tester.tap(find.text('Trang 5/10'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '8');
      await tester.tap(find.widgetWithText(FilledButton, 'Đi tới trang'));
      await tester.pumpAndSettle();
      expect(currentPage, 8);
      expect(find.text('Trang 8/10'), findsOneWidget);
    });
  });
}
