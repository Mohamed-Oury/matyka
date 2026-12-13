import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiConfig {
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080/api/v1',
  );
  static const String _prefKey = 'matyapp_api_base_url';

  static Future<String> loadBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefKey);
    if (saved != null && saved.trim().isNotEmpty) {
      return saved.trim();
    }
    return defaultBaseUrl;
  }

  static Future<void> saveBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, url.trim());
  }
}

class ApiClient {
  final Dio dio;
  String? _token;

  ApiClient()
      : dio = Dio(
          BaseOptions(
            baseUrl: ApiConfig.defaultBaseUrl,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 20),
            headers: {'Content-Type': 'application/json'},
          ),
        ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (_token != null && _token!.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $_token';
          }
          handler.next(options);
        },
      ),
    );
  }

  String get currentBaseUrl => dio.options.baseUrl;

  Future<void> initBaseUrl() async {
    dio.options.baseUrl = await ApiConfig.loadBaseUrl();
  }

  Future<void> updateBaseUrl(String newUrl) async {
    final clean = newUrl.trim().replaceAll(RegExp(r'/+$'), '');
    dio.options.baseUrl = clean;
    await ApiConfig.saveBaseUrl(clean);
  }

  void setToken(String? token) {
    _token = token;
  }

  static String formatError(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map<String, dynamic>) {
        if (data['detail'] != null) return data['detail'].toString();
        if (data['message'] != null) return data['message'].toString();
      }
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout) {
        return 'Impossible de joindre le serveur. Vérifiez l\'URL serveur et la connexion.';
      }
      return error.message ?? 'Erreur réseau';
    }
    return error.toString();
  }
}
