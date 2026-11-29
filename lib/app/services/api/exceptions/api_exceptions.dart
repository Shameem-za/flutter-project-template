import 'package:dio/dio.dart';

/// Typed [DioException] subclasses produced by `ErrorInterceptor`.
///
/// Every `toString()` returns a message that is safe to show to the user, so a
/// caller can do:
///
/// ```dart
/// try {
///   await api.authed.get(...);
/// } on UnauthorizedException {
///   // send them to the login screen
/// } on DioException catch (e) {
///   showToast(e.toString());
/// }
/// ```

class BadRequestException extends DioException {
  BadRequestException({
    required super.requestOptions,
    super.response,
    super.error,
  });

  @override
  String toString() => error?.toString() ?? 'Invalid request.';
}

class UnauthorizedException extends DioException {
  UnauthorizedException({required super.requestOptions, super.error});

  @override
  String toString() => error?.toString() ?? 'Access denied.';
}

class ForbiddenException extends DioException {
  ForbiddenException({
    required super.requestOptions,
    super.response,
    super.error,
  });

  @override
  String toString() =>
      error?.toString() ?? 'Access denied, please try again later.';
}

class NotFoundException extends DioException {
  NotFoundException({
    required super.requestOptions,
    super.response,
    super.error,
  });

  @override
  String toString() =>
      error?.toString() ?? 'The requested information could not be found.';
}

class ConflictException extends DioException {
  ConflictException({
    required super.requestOptions,
    super.response,
    super.error,
  });

  @override
  String toString() =>
      error?.toString() ?? 'This action conflicts with the current state.';
}

class TooLargeException extends DioException {
  TooLargeException({required super.requestOptions});

  @override
  String toString() => 'The file is too large.';
}

class TooManyRequestException extends DioException {
  TooManyRequestException({required super.requestOptions, super.error});

  @override
  String toString() =>
      error?.toString() ?? 'Too many requests. Please try again shortly.';
}

class InternalServerErrorException extends DioException {
  InternalServerErrorException({required super.requestOptions});

  @override
  String toString() =>
      'Something went wrong on our side. Please try again later.';
}

class ServiceUnavailableException extends DioException {
  ServiceUnavailableException({required super.requestOptions});

  @override
  String toString() => 'The service is currently unavailable.';
}

class NoInternetConnectionException extends DioException {
  NoInternetConnectionException({required super.requestOptions});

  @override
  String toString() =>
      'No internet connection. Please check your network and try again.';
}

class DeadlineExceededException extends DioException {
  DeadlineExceededException({required super.requestOptions});

  @override
  String toString() => 'The connection timed out. Please try again.';
}

class RequestCancelledException extends DioException {
  RequestCancelledException({required super.requestOptions});

  @override
  String toString() => 'The request was cancelled.';
}

class BadCertificateException extends DioException {
  BadCertificateException({required super.requestOptions, super.error});

  @override
  String toString() => 'Could not establish a secure connection to the server.';
}

class ResponseFromServerException extends DioException {
  ResponseFromServerException({
    required super.requestOptions,
    required super.error,
  });

  @override
  String toString() => error?.toString() ?? 'Unexpected server error.';
}

class UnknownErrorException extends DioException {
  UnknownErrorException({
    required super.requestOptions,
    super.response,
    super.error,
  });

  @override
  String toString() => error?.toString() ?? 'An unknown error occurred.';
}

/// User-facing text for any error a repository call throws. The typed
/// exceptions above already carry a safe message; anything else (a bug, a
/// platform error) gets a generic one rather than leaking internals.
String errorMessageOf(Object error) => error is DioException
    ? error.toString()
    : 'Something went wrong. Please try again.';
