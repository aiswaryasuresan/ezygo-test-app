import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/storage_service.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthController extends GetxController {
  final AuthService _authService = Get.find<AuthService>();
  final ApiClient _apiClient = Get.find<ApiClient>();
  final StorageService _storage = Get.find<StorageService>();

  final Rxn<UserModel> user = Rxn<UserModel>();
  final RxBool isLoading = false.obs;
  final RxBool isLoggedIn = false.obs;
  
  @override
  void onInit() {
    super.onInit();
    ever(_apiClient.sessionExpired, (bool expired) {
      if (expired) {
        _showSessionExpiredDialog();
      }
    });
  }

  Future<void> login(String email, String password) async {
    isLoading.value = true;
    try {
      final response = await _authService.login(email, password);
      if (response.statusCode == 200) {
        await _apiClient.saveTokensFromResponse(response.data);
        await _apiClient.scheduleTokenRefresh();
        _apiClient.sessionExpired.value = false;
        
        isLoggedIn.value = true;
        await fetchUserDetails();
        Get.offAllNamed('/dashboard');
      }
    } catch (e) {
      Get.snackbar('Error', 'Login failed: ${e.toString()}');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchUserDetails() async {
    final userDetails = await _authService.getUserDetails();
    if (userDetails != null) {
      user.value = userDetails;
    }
  }

  Future<void> logout() async {
    _apiClient.cancelTokenRefresh();
    _apiClient.sessionExpired.value = false;
    await _authService.logout();
    await _storage.clearAll();
    user.value = null;
    isLoggedIn.value = false;
    Get.offAllNamed('/login');
  }

  Future<bool> checkAuthStatus() async {
    return await _authService.checkAuthStatus(this);
  }

  void _showSessionExpiredDialog() {
    if (isLoggedIn.value) {
      Get.defaultDialog(
        title: "Session Expired",
        middleText: "Your session has expired. Please login again to gain access.",
        textConfirm: "Login Again",
        confirmTextColor: Colors.white,
        buttonColor: const Color(0xFF673AB7),
        barrierDismissible: false,
        onConfirm: () async {
          Get.back();
          await logout();
        },
      );
    }
  }

  bool hasPermission(String module, String action) {
    if (user.value == null) return false;
    final modulePermissions = user.value!.permissions[module];
    return modulePermissions?.contains(action) ?? false;
  }
}
