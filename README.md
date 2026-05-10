Flutter Authentication & Authorization App

A Flutter application implementing secure authentication, authorization, dynamic permission-based UI rendering, and session management using REST APIs.

Features
User Login Authentication
Access Token & Refresh Token Handling
Secure Session Management
Dynamic Permission-Based Tabs
Role-Based Access Control
Automatic Token Refresh
Persistent Login Session
Clean & Reusable Architecture
API Integration using Dio
State Management using GetX
Tech Stack
Flutter
Dart
GetX
Dio
flutter_secure_storage
Project Architecture
lib/
│
├── core/
│   ├── network/
│   ├── storage/
│   └── utils/
│
├── features/
│   ├── auth/
│   │   ├── models/
│   │   ├── services/
│   │   ├── controllers/
│   │   └── screens/
│   │
│   └── dashboard/
│       ├── screens/
│       └── widgets/
│
└── main.dart
Authentication Flow
User logs in using email and password.
Access token and refresh token are stored securely.
User details and permissions are fetched using /me endpoint.
UI tabs are rendered dynamically based on permissions.
Expired access tokens are automatically refreshed using refresh token.
User session persists until logout.
Permission-Based UI

The application dynamically displays modules based on user permissions received from the API.

Example
Admin User
{
  "users": ["create", "read", "update", "delete"],
  "orders": ["create", "read", "update", "delete"]
}

Visible Tabs:

Users
Orders
Viewer User
{
  "users": ["read"],
  "orders": ["read"]
}

Visible Tabs:

Users
Orders (Read Only)
API Endpoints Used
Endpoint	Method	Description
/login	POST	User Login
/refresh	POST	Refresh Access Token
/me	GET	Fetch Logged-in User
/logout	POST	Logout User
Session Management
Tokens are securely stored using flutter_secure_storage.
Automatic token refresh implemented using Dio Interceptors.
Persistent login support added using Splash Screen validation.
State Management

GetX is used for:

Dependency Injection
State Management
Route Management