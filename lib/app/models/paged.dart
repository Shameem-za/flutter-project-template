import 'package:freezed_annotation/freezed_annotation.dart';

part 'paged.freezed.dart';
part 'paged.g.dart';

/// One page of a paginated list endpoint with its paging details.
@freezed
abstract class Paged<T> with _$Paged<T> {
  const factory Paged({
    @Default(<Never>[]) List<T> items,
    @Default(PageMeta()) PageMeta meta,
  }) = _Paged<T>;
}

/// The `meta` block of a paginated list endpoint, e.g.
/// `GET /items/?page=1&page_size=10`. Read it with `parsePaged`.
@freezed
abstract class PageMeta with _$PageMeta {
  const PageMeta._();

  const factory PageMeta({
    /// Items across every page, not just this one.
    @Default(0) int count,
    @Default(1) int page,
    @JsonKey(name: 'has_next') @Default(false) bool hasNext,
  }) = _PageMeta;

  factory PageMeta.fromJson(Map<String, dynamic> json) =>
      _$PageMetaFromJson(json);

  /// The page to request next, or null at the end of the list.
  int? get followingPage => hasNext ? page + 1 : null;
}
