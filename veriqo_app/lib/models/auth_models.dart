import 'package:veriqo_app/models/product.dart';

/// Authenticated user record returned by `/api/v1/auth/*`.
class AuthUser {
  const AuthUser({
    required this.userId,
    required this.name,
    required this.email,
    required this.mobile,
    required this.address,
    this.createdAt,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      mobile: json['mobile'] as String? ?? '',
      address: json['address'] as String? ?? '',
      createdAt: json['created_at'] as String?,
    );
  }

  final int userId;
  final String name;
  final String email;
  final String mobile;
  final String address;
  final String? createdAt;

  UserProfile toUserProfile() {
    return UserProfile(
      name: name,
      email: email,
      phone: mobile,
      address: address,
    );
  }

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'name': name,
    'email': email,
    'mobile': mobile,
    'address': address,
    'created_at': createdAt,
  };
}

/// Login result containing JWT access token and user metadata.
class AuthLoginResult {
  const AuthLoginResult({
    required this.accessToken,
    required this.tokenType,
    required this.expiresInSeconds,
    required this.user,
  });

  factory AuthLoginResult.fromJson(Map<String, dynamic> json) {
    return AuthLoginResult(
      accessToken: json['access_token'] as String? ?? '',
      tokenType: json['token_type'] as String? ?? 'Bearer',
      expiresInSeconds: (json['expires_in'] as num?)?.toInt() ?? 0,
      user: AuthUser.fromJson(json['user'] as Map<String, dynamic>? ?? const {}),
    );
  }

  final String accessToken;
  final String tokenType;
  final int expiresInSeconds;
  final AuthUser user;
}

/// Structured exception thrown by [ApiClient] for backend or network errors.
class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.details = const {},
  });

  final String code;
  final String message;
  final int? statusCode;
  final Map<String, dynamic> details;

  bool get isUnauthorized => statusCode == 401;
  bool get isNetworkError => code == 'NETWORK_UNAVAILABLE' || code == 'TIMEOUT';

  @override
  String toString() => message;
}
