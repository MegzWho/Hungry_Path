enum AppErrorType {
  network,
  server,
  authentication,
  notFound,
  permission,
  validation,
  timeout,
  unknown,
}

sealed class AppError implements Exception {
  const AppError({
    required this.message,
    required this.type,
    this.originalError,
    this.stackTrace,
  });

  final String message;
  final AppErrorType type;
  final Object? originalError;
  final StackTrace? stackTrace;

  String get userMessage;

  @override
  String toString() => 'AppError($type): $message';
}

class NetworkError extends AppError {
  const NetworkError({
    super.message = 'No internet connection',
    super.originalError,
    super.stackTrace,
  }) : super(type: AppErrorType.network);

  @override
  String get userMessage => 'Please check your internet connection and try again.';
}

class ServerError extends AppError {
  const ServerError({
    required super.message,
    this.statusCode,
    super.originalError,
    super.stackTrace,
  }) : super(type: AppErrorType.server);

  final int? statusCode;

  @override
  String get userMessage => 'Something went wrong on our end. Please try again later.';
}

class AuthenticationError extends AppError {
  const AuthenticationError({
    super.message = 'Authentication failed',
    super.originalError,
    super.stackTrace,
  }) : super(type: AppErrorType.authentication);

  @override
  String get userMessage => 'Please log in again to continue.';
}

class NotFoundError extends AppError {
  const NotFoundError({
    super.message = 'Resource not found',
    this.resourceType,
    super.originalError,
    super.stackTrace,
  }) : super(type: AppErrorType.notFound);

  final String? resourceType;

  @override
  String get userMessage {
    if (resourceType != null) {
      return 'The $resourceType could not be found.';
    }
    return 'The requested item could not be found.';
  }
}

class PermissionError extends AppError {
  const PermissionError({
    required super.message,
    this.permissionType,
    super.originalError,
    super.stackTrace,
  }) : super(type: AppErrorType.permission);

  final String? permissionType;

  @override
  String get userMessage {
    if (permissionType == 'location') {
      return 'Location permission is required to show nearby restaurants.';
    }
    return 'Permission denied. Please grant the required permissions.';
  }
}

class ValidationError extends AppError {
  const ValidationError({
    required super.message,
    this.field,
    super.originalError,
    super.stackTrace,
  }) : super(type: AppErrorType.validation);

  final String? field;

  @override
  String get userMessage => message;
}

class TimeoutError extends AppError {
  const TimeoutError({
    super.message = 'Request timed out',
    super.originalError,
    super.stackTrace,
  }) : super(type: AppErrorType.timeout);

  @override
  String get userMessage => 'The request took too long. Please try again.';
}

class UnknownError extends AppError {
  const UnknownError({
    super.message = 'An unexpected error occurred',
    super.originalError,
    super.stackTrace,
  }) : super(type: AppErrorType.unknown);

  @override
  String get userMessage => 'Something went wrong. Please try again.';
}
