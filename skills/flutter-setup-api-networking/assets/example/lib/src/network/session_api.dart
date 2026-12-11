import 'package:dio/dio.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:retrofit/retrofit.dart';

import 'session.dart';

part 'session_api.g.dart';

@RestApi()
abstract class SessionApi {
  factory SessionApi(Dio dio) = _SessionApi;

  @POST('/v1/auth/login')
  @Extra({BearerAuthInterceptor.skipAuthKey: true})
  Future<SessionDto> signIn(@Body() SignInBody body);
}

@JsonSerializable(createFactory: false)
final class SignInBody {
  const SignInBody({required this.email, required this.password});

  final String email;
  final String password;

  Map<String, dynamic> toJson() => _$SignInBodyToJson(this);
}

@JsonSerializable(createToJson: false, checked: true)
final class SessionDto {
  const SessionDto({required this.accessToken, required this.refreshToken});

  factory SessionDto.fromJson(Map<String, dynamic> json) =>
      _$SessionDtoFromJson(json);

  @JsonKey(name: 'access_token')
  final String accessToken;

  @JsonKey(name: 'refresh_token')
  final String refreshToken;

  SessionTokens toDomain() {
    if (accessToken.isEmpty || refreshToken.isEmpty) {
      throw const FormatException('Invalid sign-in response');
    }
    return SessionTokens(accessToken: accessToken, refreshToken: refreshToken);
  }
}
