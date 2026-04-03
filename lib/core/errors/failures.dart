// lib/core/errors/failures.dart
import 'package:equatable/equatable.dart';

/// Base class for all domain-layer failures.
/// Uses sealed-class pattern for exhaustive handling.
abstract class Failure extends Equatable {
  final String message;
  final String? code;

  const Failure({required this.message, this.code});

  @override
  List<Object?> get props => [message, code];
}

// ── Specific Failure Types ────────────────────────────────────────────────────

/// Local database read/write failure
class CacheFailure extends Failure {
  const CacheFailure({required super.message, super.code});
}

/// Firebase / network operation failure
class ServerFailure extends Failure {
  const ServerFailure({required super.message, super.code});
}

/// Device has no internet access
class NetworkFailure extends Failure {
  const NetworkFailure({super.message = 'No internet connection', super.code = 'NO_NETWORK'});
}

/// Authentication-related failure
class AuthFailure extends Failure {
  const AuthFailure({required super.message, super.code});
}

/// Requested resource not found
class NotFoundFailure extends Failure {
  const NotFoundFailure({required super.message, super.code = 'NOT_FOUND'});
}

/// Input validation failure
class ValidationFailure extends Failure {
  const ValidationFailure({required super.message, super.code = 'VALIDATION_ERROR'});
}

/// Permission denied (notifications, storage, etc.)
class PermissionFailure extends Failure {
  const PermissionFailure({required super.message, super.code = 'PERMISSION_DENIED'});
}


// lib/core/errors/exceptions.dart

/// Base app exception — wraps external library exceptions.
class AppException implements Exception {
  final String message;
  final String? code;

  const AppException({required this.message, this.code});

  @override
  String toString() => 'AppException[$code]: $message';
}

class CacheException extends AppException {
  const CacheException({required super.message, super.code = 'CACHE_ERROR'});
}

class ServerException extends AppException {
  const ServerException({required super.message, super.code = 'SERVER_ERROR'});
}

class AuthException extends AppException {
  const AuthException({required super.message, super.code});
}

class NetworkException extends AppException {
  const NetworkException({super.message = 'No internet connection', super.code = 'NO_NETWORK'});
}
