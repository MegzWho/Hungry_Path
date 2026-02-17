import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:hungry_path/core/error/app_errors.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

AppError mapException(Object error, [StackTrace? stackTrace]) {
  debugPrint('ErrorHandler.mapException: $error');

  if (error is AppError) return error;

  if (error is SocketException || error is HandshakeException) {
    return NetworkError(originalError: error, stackTrace: stackTrace);
  }

  if (error is AuthException) {
    return AuthenticationError(
      message: error.message,
      originalError: error,
      stackTrace: stackTrace,
    );
  }

  if (error is PostgrestException) {
    return _mapPostgrestError(error, stackTrace);
  }

  if (error is StorageException) {
    return ServerError(
      message: error.message,
      originalError: error,
      stackTrace: stackTrace,
    );
  }

  return UnknownError(
    message: error.toString(),
    originalError: error,
    stackTrace: stackTrace,
  );
}

AppError _mapPostgrestError(PostgrestException error, StackTrace? stackTrace) {
  final code = error.code;
  final message = error.message;

  if (code == 'PGRST116' || code == '42501') {
    return AuthenticationError(
      message: message,
      originalError: error,
      stackTrace: stackTrace,
    );
  }

  if (code == 'PGRST204' || message.contains('not found')) {
    return NotFoundError(
      message: message,
      originalError: error,
      stackTrace: stackTrace,
    );
  }

  return ServerError(
    message: message,
    originalError: error,
    stackTrace: stackTrace,
  );
}

void reportError(AppError error) {
  debugPrint('[Error] ${error.type.name}: ${error.message}');
  if (error.originalError != null) {
    debugPrint('[Error] Original: ${error.originalError}');
  }
  if (error.stackTrace != null) {
    debugPrint('[Error] Stack: ${error.stackTrace}');
  }
}
