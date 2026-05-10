import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../auth/controllers/auth_controller.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with WidgetsBindingObserver {
  final AuthController _authController = Get.find<AuthController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fetchFreshUserData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _fetchFreshUserData();
    }
  }

  Future<void> _fetchFreshUserData() async {
    await _authController.fetchUserDetails();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final user = _authController.user.value;
      if (user == null) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }

      final permissions = user.permissions;
      final List<Widget> tabs = [];
      final List<Widget> tabViews = [];

      // Add Users tab if permissions exist
      if (permissions.containsKey('users')) {
        tabs.add(const Tab(icon: Icon(Icons.people), text: 'Users'));
        tabViews.add(_buildModuleTab('Users', permissions['users']!));
      }

      // Add Orders tab if permissions exist
      if (permissions.containsKey('orders')) {
        tabs.add(const Tab(icon: Icon(Icons.shopping_cart), text: 'Orders'));
        tabViews.add(_buildModuleTab('Orders', permissions['orders']!));
      }

      return DefaultTabController(
        length: tabs.length,
        child: Scaffold(
          appBar: AppBar(
            title: Text('Welcome ${user.name}'),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _fetchFreshUserData,
                tooltip: 'Refresh User Data',
              ),
              IconButton(
                onPressed: showLogoutDialog,
                icon: const Icon(Icons.logout),
              )
            ],
            bottom: tabs.isNotEmpty ? TabBar(tabs: tabs) : null,
          ),
          body: tabs.isNotEmpty ? TabBarView(children: tabViews) : const Center(child: Text('No modules accessible')),
        ),
      );
    });
  }

  Widget _buildModuleTab(String moduleName, List<String> permissions) {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$moduleName Module',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF311B92),
                  ),
                ),
                const SizedBox(height: 32),
                // Map permissions to buttons
                ..._buildPermissionButtons(moduleName, permissions),
              ],
            ),
          ),
        ),
        // Show permissions at bottom
        Container(
          padding: const EdgeInsets.all(16),
          width: double.infinity,
          color: Colors.grey[100],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Available Permissions:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[700],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                permissions.join(', '),
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildPermissionButtons(String moduleName, List<String> permissions) {
    final buttons = <Widget>[];
    
    // Capitalize first letter for button labels
    String capitalize(String s) => s[0].toUpperCase() + s.substring(1);
    
    for (final permission in permissions) {
      buttons.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 32.0),
          child: ElevatedButton(
            onPressed: () {},
            child: Text('${capitalize(permission)} $moduleName'),
          ),
        ),
      );
    }
    
    return buttons;
  }

  void showLogoutDialog() {
    Get.defaultDialog(
      title: "Logout",
      middleText: "Are you sure you want to logout?",
      textCancel: "Cancel",
      textConfirm: "Logout",
      confirmTextColor: Colors.white,
      cancelTextColor: const Color(0xFF673AB7),
      buttonColor: const Color(0xFF673AB7),
      onConfirm: () async {
        Get.back();
        await _authController.logout();
        Get.offAllNamed('/login');
      },
    );
  }
}
