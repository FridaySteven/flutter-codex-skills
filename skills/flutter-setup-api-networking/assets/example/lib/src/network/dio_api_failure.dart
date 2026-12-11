import 'package:dio/dio.dart';

import 'api_failure.dart';

ApiFailure apiFailureFromDio(DioException error) {
  return switch (error.type) {
    DioExceptionType.cancel => const ApiFailure(ApiFailureKind.cancelled),
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.transformTimeout => const ApiFailure(
      ApiFailureKind.timeout,
    ),
    DioExceptionType.connectionError => const ApiFailure(
      ApiFailureKind.connection,
    ),
    DioExceptionType.badCertificate => const ApiFailure(
      ApiFailureKind.certificate,
    ),
    DioExceptionType.badResponse => _httpFailure(error.response),
    DioExceptionType.unknown when error.error is FormatException =>
      const ApiFailure.invalidResponse(),
    DioExceptionType.unknown => const ApiFailure(ApiFailureKind.unexpected),
  };
}

ApiFailure _httpFailure(Response<dynamic>? response) {
  final status = response?.statusCode;
  final kind = switch (status) {
    401 => ApiFailureKind.unauthorized,
    403 => ApiFailureKind.forbidden,
    422 => ApiFailureKind.validation,
    429 => ApiFailureKind.rateLimited,
    _ => ApiFailureKind.http,
  };
  return ApiFailure(
    kind,
    statusCode: status,
    fieldErrors: status == 422 ? _fieldErrors(response?.data) : const {},
  );
}

Map<String, List<String>> _fieldErrors(Object? body) {
  if (body case {'errors': final Map<Object?, Object?> errors}) {
    final fields = <String, List<String>>{};
    for (final MapEntry(key: field, value: value) in errors.entries) {
      if (field is! String) continue;
      final messages = switch (value) {
        String message => [message],
        List<Object?> messages => messages.whereType<String>(),
        _ => const <String>[],
      };
      final nonEmpty = List<String>.unmodifiable(
        messages.map((message) => message.trim()).where((s) => s.isNotEmpty),
      );
      if (nonEmpty.isNotEmpty) fields[field] = nonEmpty;
    }
    return Map.unmodifiable(fields);
  }
  return const {};
}
