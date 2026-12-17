import 'package:dio/dio.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:retrofit/retrofit.dart';

import 'session.dart';

part 'session_api.freezed.dart';
part 'session_api.g.dart';

@RestApi()
abstract class SessionApi {
  factory SessionApi(Dio dio) = _SessionApi;

  @POST('/v1/auth/login')
  @Extra({BearerAuthInterceptor.skipAuthKey: true})
  Future<SessionDto> signIn(@Body() SignInBody body);
}

@RestApi()
abstract class RefreshApi {
  factory RefreshApi(Dio dio) = _RefreshApi;

  @POST('/v1/auth/refresh')
  Future<SessionDto> rotate(@Body() RefreshBody body);
}

// Omit credentials from generated string representations.
@Freezed(fromJson: false, toJson: true, toStringOverride: false)
abstract class SignInBody with _$SignInBody {
  const factory SignInBody({required String email, required String password}) =
      _SignInBody;

  // Retrofit reads this signature before Freezed generates the mixin.
  @override
  Map<String, dynamic> toJson();
}

@Freezed(fromJson: false, toJson: true, toStringOverride: false)
abstract class RefreshBody with _$RefreshBody {
  const factory RefreshBody({required String refreshToken}) = _RefreshBody;

  // Retrofit reads this signature before Freezed generates the mixin.
  @override
  Map<String, dynamic> toJson();
}

@Freezed(toJson: false, toStringOverride: false)
abstract class SessionDto with _$SessionDto {
  const SessionDto._();

  const factory SessionDto({
    required String accessToken,
    required String refreshToken,
  }) = _SessionDto;

  factory SessionDto.fromJson(Map<String, dynamic> json) =>
      _$SessionDtoFromJson(json);

  SessionTokens toDomain() {
    if (accessToken.isEmpty || refreshToken.isEmpty) {
      throw const FormatException('Invalid session response');
    }
    return SessionTokens(accessToken: accessToken, refreshToken: refreshToken);
  }
}
