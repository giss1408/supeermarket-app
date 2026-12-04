import 'package:dio/dio.dart';

import 'config/app_config.dart';
import 'remote_config.dart';

/// This build's number: keep the default equal to `version:` in pubspec.yaml. A release built with
/// `--build-number=N` also passes `--dart-define=APP_BUILD=N`.
const appBuildNumber = int.fromEnvironment('APP_BUILD', defaultValue: 1);

/// Asks the server once at startup, without signing in. A failure is for [UpdateGate] to ignore.
Future<Object?> fetchRemoteConfig({HttpClientAdapter? adapter}) async {
  final dio = Dio(BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8)));
  if (adapter != null) dio.httpClientAdapter = adapter;
  try {
    final res = await dio.get<Object?>('/api/v1/app-config',
        queryParameters: {'app': 'supermarket', 'platform': clientPlatform});
    return res.data;
  } finally {
    dio.close();
  }
}
