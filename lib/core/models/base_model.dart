abstract class PaginatedResponse<T> {
  final List<T> items;
  final int page;
  final int totalPages;

  PaginatedResponse({
    required this.items,
    required this.page,
    required this.totalPages,
  });
}

abstract class BaseResponse {
  final String? message;

  BaseResponse({
    this.message,
  });
}
