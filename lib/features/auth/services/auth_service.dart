import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/storage_service.dart';
import '../../../core/utils/constants.dart';
import '../controllers/auth_controller.dart';
import '../models/user_model.dart';
import 'package:get/get.dart' hide Response;

class AuthService extends GetxService {
  final ApiClient _apiClient = Get.find<ApiClient>();
  final StorageService _storage = Get.find<StorageService>();

  Future<Response> login(String email, String password) async {
    await _storage.clearAll();
    
    print('Attempting login with email: $email');
    
    try {
      final response = await _apiClient.dio.post(
        ApiConstants.login,
        data: {
          'useremail': email,
          'passuser': password,
        },
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
        ),
      );
      
      print('Login successful!');
      return response;
    } on DioException catch (e) {
      print('Login failed: ${e.message}');
      if (e.response != null) {
        print('Response status: ${e.response?.statusCode}');
        print('Response data: ${e.response?.data}');
      }
      rethrow;
    }
  }

  Future<UserModel?> getUserDetails() async {
    try {
      final response = await _apiClient.get(ApiConstants.me);
      if (response.statusCode == 200) {
        return UserModel.fromJson(response.data);
      }
    } catch (e) {
      print('Failed to get user details: $e');
    }
    return null;
  }

  Future<void> logout() async {
    await _apiClient.post(ApiConstants.logout);
  }

  Future<bool> checkAuthStatus(AuthController authController) async {
    final accessToken = await _storage.read(StorageKeys.accessToken);
    final refreshToken = await _storage.read(StorageKeys.refreshToken);
    
    bool isValidSession = false;
    
    if (accessToken != null && refreshToken != null) {
      try {
        await _apiClient.scheduleTokenRefresh();
        
        authController.isLoggedIn.value = true;
        
        await authController.fetchUserDetails();
        
        isValidSession = true;
      } catch (e) {
        print('Auth check failed: $e');
        await _storage.clearAll();
        _apiClient.cancelTokenRefresh();
      }
    }
    
    return isValidSession;
  }
}
