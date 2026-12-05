class AppFailure implements Exception {
  const AppFailure(
      {required this.code, required this.message, required this.isRetryable});
  final String code;
  final String message;
  final bool isRetryable;
  @override
  String toString() => message;
}
