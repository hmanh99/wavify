import 'package:equatable/equatable.dart';

class PaginatedResult<T> extends Equatable {
  static const int defaultPageSize = 10;

  final List<T> items;
  final int page;
  final int size;
  final int? _totalElements;
  final int? _totalPages;
  final bool? _isFirst;
  final bool? _isLast;

  const PaginatedResult({
    required this.items,
    this.page = 0,
    this.size = defaultPageSize,
    int? totalElements,
    int? totalPages,
    bool? isFirst,
    bool? isLast,
  }) : _totalElements = totalElements,
       _totalPages = totalPages,
       _isFirst = isFirst,
       _isLast = isLast;

  int get totalElements => _totalElements ?? items.length;

  int get totalPages =>
      _totalPages ?? (items.isEmpty ? 1 : ((items.length + size - 1) ~/ size));

  bool get isFirst => _isFirst ?? (page <= 0);

  bool get isLast => _isLast ?? (page + 1 >= totalPages);

  int get currentPageOneBased => page + 1;

  int get startItem => items.isEmpty ? 0 : (page * size) + 1;

  int get endItem => items.isEmpty ? 0 : (page * size) + items.length;

  PaginatedResult<R> map<R>(R Function(T item) mapper) {
    return PaginatedResult<R>(
      items: items.map(mapper).toList(),
      page: page,
      size: size,
      totalElements: totalElements,
      totalPages: totalPages,
      isFirst: isFirst,
      isLast: isLast,
    );
  }

  static PaginatedResult<T> fromSpringPage<T>(
    dynamic data,
    T Function(Map<String, dynamic> json) itemParser, {
    int fallbackPage = 0,
    int fallbackSize = defaultPageSize,
  }) {
    final safeSize = fallbackSize > 0 ? fallbackSize : defaultPageSize;
    Map<String, dynamic>? pageMap;
    List<dynamic> rawItems = const [];

    if (data is Map<String, dynamic>) {
      final result = data['result'] ?? data['data'];
      if (result is Map<String, dynamic>) {
        if (result['content'] is List) {
          pageMap = result;
          rawItems = result['content'] as List<dynamic>;
        }
      } else if (result is List) {
        rawItems = result;
      } else if (data['content'] is List) {
        pageMap = data;
        rawItems = data['content'] as List<dynamic>;
      }
    } else if (data is List) {
      rawItems = data;
    }

    final parsedItems = rawItems
        .whereType<Map>()
        .map((item) => itemParser(Map<String, dynamic>.from(item)))
        .toList();

    if (pageMap == null) {
      final total = parsedItems.length;
      final computedPages = total == 0 ? 1 : ((total + safeSize - 1) ~/ safeSize);
      return PaginatedResult<T>(
        items: parsedItems,
        page: fallbackPage,
        size: safeSize,
        totalElements: total,
        totalPages: computedPages,
        isFirst: fallbackPage <= 0,
        isLast: fallbackPage + 1 >= computedPages,
      );
    }

    final pageNumber = _parseInt(pageMap['number']) ?? fallbackPage;
    final pageSize = _parseInt(pageMap['size']) ?? safeSize;
    final effectiveSize = pageSize > 0 ? pageSize : safeSize;
    final totalElements =
        _parseInt(pageMap['totalElements']) ?? parsedItems.length;
    final rawTotalPages = _parseInt(pageMap['totalPages']);
    final totalPages = (rawTotalPages != null && rawTotalPages > 0)
        ? rawTotalPages
        : (totalElements == 0
              ? 1
              : ((totalElements + effectiveSize - 1) ~/ effectiveSize));
    final isFirst = pageMap['first'] is bool
        ? pageMap['first'] as bool
        : pageNumber <= 0;
    final isLast = pageMap['last'] is bool
        ? pageMap['last'] as bool
        : pageNumber + 1 >= totalPages;

    return PaginatedResult<T>(
      items: parsedItems,
      page: pageNumber,
      size: effectiveSize,
      totalElements: totalElements,
      totalPages: totalPages,
      isFirst: isFirst,
      isLast: isLast,
    );
  }

  static int? _parseInt(dynamic value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  @override
  List<Object?> get props => [
    items,
    page,
    size,
    totalElements,
    totalPages,
    isFirst,
    isLast,
  ];
}
