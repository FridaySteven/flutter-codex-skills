enum ApiFailureKind {
  cancelled,
  timeout,
  connection,
  certificate,
  unauthorized,
  forbidden,
  validation,
  rateLimited,
  http,
  invalidResponse,
  unexpected,
}

final class ApiFailure implements Exception {
  const ApiFailure(this.kind, {this.statusCode, this.fieldErrors = const {}});

  const ApiFailure.invalidResponse() : this(ApiFailureKind.invalidResponse);

  final ApiFailureKind kind;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;
}
