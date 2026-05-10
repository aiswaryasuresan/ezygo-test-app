class UserModel {
  final String id;
  final String email;
  final String name;
  final Map<String, List<String>> permissions;

  UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.permissions,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    // Extract the user object from the response
    final userJson = json['user'] ?? json;
    
    Map<String, List<String>> parsedPermissions = {};
    if (userJson['permissions'] != null) {
      userJson['permissions'].forEach((key, value) {
        parsedPermissions[key] = List<String>.from(value);
      });
    }

    return UserModel(
      id: userJson['id'].toString(),
      email: userJson['email'],
      name: userJson['name'],
      permissions: parsedPermissions,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'permissions': permissions,
    };
  }
}
