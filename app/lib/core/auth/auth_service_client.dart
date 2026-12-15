import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:regisse_auth/regisse_auth.dart' hide maskPhone;

import '../errors/app_error.dart';
import '../errors/error_mapper.dart';

export 'package:regisse_auth/regisse_auth.dart' show AuthTokens, maskPhone;

/// The platform auth service, the one place people sign up and sign in (phone + password). The calls and their bodies come from the
/// shared `regisse_auth` package; this class lends it Dio. Every method throws a raw [DioException]; callers map it with [mapAuthError].
class AuthServiceClient {
  AuthServiceClient(this._dio) {
    _service = AuthClient(_post, product: product, app: 'customer');
  }

  static const product = 'supermarket';

  final Dio _dio;
  late final AuthClient _service;

  static String digits(String phone) => phoneDigits(phone);

  Future<Map<String, Object?>> _post(String path, Map<String, Object?> body,
      {String? bearer, bool signedIn = false}) async {
    final r = await _dio.post<Object?>(
      path,
      data: jsonEncode(body),
      options: bearer == null
          ? null
          : Options(headers: {'Authorization': 'Bearer $bearer'}),
    );
    final data = r.data;
    return data is Map
        ? Map<String, Object?>.from(data)
        : const <String, Object?>{};
  }

  /// An answer without both tokens stays what it always was here: a [DioException] that [mapAuthError] turns into a client error.
  Future<AuthTokens> _unusableAsDio(Future<AuthTokens> call) async {
    try {
      return await call;
    } on UnusableAnswer {
      throw DioException(
          requestOptions: RequestOptions(path: '/v1'),
          error: 'unusable answer');
    }
  }

  Future<AuthTokens> login({required String phone, required String password}) =>
      _unusableAsDio(_service.login(phone: phone, password: password));

  Future<AuthTokens> refresh(String refreshToken) =>
      _unusableAsDio(_service.refresh(refreshToken));

  Future<void> logout(String refreshToken) => _service.logout(refreshToken);

  /// Creates a pending account: nobody can sign in until the team's WhatsApp code is typed ([activate]).
  Future<void> register(
          {required String phone,
          required String password,
          required String name}) =>
      _service.register(phone: phone, password: password, name: name);

  Future<void> activate({required String phone, required String code}) =>
      _service.activate(phone: phone, code: code);

  /// "Forgotten password": the team sends a temporary one on WhatsApp. The answer never says whether the number has an account.
  Future<void> requestPasswordReset(String phone) =>
      _service.requestPasswordReset(phone);

  Future<void> changePassword(
          {required String access,
          required String current,
          required String next}) =>
      _service.changePassword(access: access, current: current, next: next);
}

/// Auth-service answers carry their code in `detail` ({"detail": "invalid_credentials"}); it becomes the [ApiError] code the screens branch on.
AppError mapAuthError(DioException e) {
  final response = e.response;
  final data = response?.data;
  if (response != null && data is Map && data['detail'] is String) {
    return ApiError(
      code: data['detail'] as String,
      status: response.statusCode ?? 0,
      fields: const {},
    );
  }
  return mapDioException(e);
}
