/// User-friendly domain exception for Appwrite & backend operations.
class AppException implements Exception {
  const AppException(this.message, {this.code, this.cause});

  final String message;
  final int? code;
  final Object? cause;

  @override
  String toString() => message;
}
