import 'dart:async';
import 'package:dio/dio.dart';
import 'package:get/get.dart' hide Response;
import '../storage/storage_service.dart';
import '../utils/constants.dart';

class ApiClient extends GetxService {
  late Dio dio;
  final StorageService _storage = Get.find<StorageService>();
  Timer? _tokenRefreshTimer;
  
  final RxBool sessionExpired = false.obs;

  ApiClient() {
    dio = Dio(BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ));

    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        // Don't add auth header to login and refresh endpoints
        if (options.path != ApiConstants.login && options.path != ApiConstants.refresh) {
          final token = await _storage.read(StorageKeys.accessToken);
          if (token != null) {
            options.headers['CustomAuthorization'] = token;
          }
        }
        return handler.next(options);
      },
      onError: (DioException e, handler) async {
        // Don't try to refresh token for login and refresh endpoints
        if (e.response?.statusCode == 401 && 
            e.requestOptions.path != ApiConstants.login && 
            e.requestOptions.path != ApiConstants.refresh) {
          // Fallback refresh if proactive refresh failed
          final success = await refreshToken();
          if (success) {
            // Retry the request
            final token = await _storage.read(StorageKeys.accessToken);
            e.requestOptions.headers['CustomAuthorization'] = token;
            final response = await dio.fetch(e.requestOptions);
            return handler.resolve(response);
          } else {
            // Session expired
            _handleSessionExpired();
          }
        }
        return handler.next(e);
      },
    ));
  }

  Future<void> scheduleTokenRefresh() async {
    _tokenRefreshTimer?.cancel();
    
    final expiryStr = await _storage.read(StorageKeys.accessTokenExpiry);
    if (expiryStr != null) {
      final expiry = DateTime.parse(expiryStr);
      final now = DateTime.now();
      final difference = expiry.difference(now).inSeconds;
      
      // Refresh 5 seconds before expiry to be safe
      final refreshIn = difference > 5 ? difference - 5 : 0;
      
      if (refreshIn > 0) {
        _tokenRefreshTimer = Timer(Duration(seconds: refreshIn), () {
          refreshToken();
        });
      } else {
        // Already expired, refresh immediately
        await refreshToken();
      }
    }
  }

  Future<bool> refreshToken() async {
    try {
      final refreshToken = await _storage.read(StorageKeys.refreshToken);
      if (refreshToken == null) {
        cancelTokenRefresh();
        _handleSessionExpired();
        return false;
      }

      final response = await dio.post(ApiConstants.refresh, data: {
        'refresh_token': refreshToken,
      });

      if (response.statusCode == 200) {
        await saveTokensFromResponse(response.data);
        await scheduleTokenRefresh();
        return true;
      }
    } catch (e) {
      // Handle refresh error - session expired
      cancelTokenRefresh();
      _handleSessionExpired();
    }
    return false;
  }

  Future<void> saveTokensFromResponse(Map<String, dynamic> data) async {
    // Check if data is wrapped in a response object
    final tokenData = data['data'] ?? data;
    
    final accessToken = tokenData['access_token'];
    final refreshToken = tokenData['refresh_token'];
    final expiresIn = tokenData['access_token_expires_in'];
    final refreshExpiresIn = tokenData['refresh_token_expires_in'];
    
    if (accessToken == null || refreshToken == null) {
      throw Exception('Invalid token response');
    }
    
    final expiry = DateTime.now().add(Duration(seconds: expiresIn));
    final refreshExpiry = DateTime.now().add(Duration(seconds: refreshExpiresIn));
    
    await _storage.write(StorageKeys.accessToken, accessToken);
    await _storage.write(StorageKeys.refreshToken, refreshToken);
    await _storage.write(StorageKeys.accessTokenExpiry, expiry.toIso8601String());
    await _storage.write(StorageKeys.refreshTokenExpiry, refreshExpiry.toIso8601String());
  }

  void cancelTokenRefresh() {
    _tokenRefreshTimer?.cancel();
  }

  void _handleSessionExpired() {
    if (!sessionExpired.value) {
      sessionExpired.value = true;
    }
  }

  Future<Response> get(String path, {Map<String, dynamic>? queryParameters}) async {
    return await dio.get(path, queryParameters: queryParameters);
  }

  Future<Response> post(String path, {dynamic data}) async {
    return await dio.post(path, data: data);
  }

  @override
  void onClose() {
    cancelTokenRefresh();
    super.onClose();
  }
}
