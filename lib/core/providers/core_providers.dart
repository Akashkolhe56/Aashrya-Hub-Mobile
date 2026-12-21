import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/app_config.dart';
import '../network/api_client.dart';
import '../preview/local_preview_store.dart';
import '../storage/secure_token_storage.dart';
import '../../services/push_notification_service.dart';
import '../../shared/models/domain_models.dart';

final tokenStorageProvider = Provider<SecureTokenStorage>((ref) {
  return SecureTokenStorage();
});

final isOfflineProvider = StateProvider<bool>((ref) => false);

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    tokenStorage: ref.watch(tokenStorageProvider),
    onConnectivityChanged: (offline) {
      ref.read(isOfflineProvider.notifier).state = offline;
    },
  );
});

class AuthState {
  const AuthState({
    this.user,
    this.isBootstrapping = true,
    this.isPreviewMode = false,
  });

  final AuthUser? user;
  final bool isBootstrapping;
  final bool isPreviewMode;

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    AuthUser? user,
    bool clearUser = false,
    bool? isBootstrapping,
    bool? isPreviewMode,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isBootstrapping: isBootstrapping ?? this.isBootstrapping,
      isPreviewMode: isPreviewMode ?? this.isPreviewMode,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._api, this._storage) : super(const AuthState()) {
    bootstrap();
  }

  final ApiClient _api;
  final SecureTokenStorage _storage;

  Future<void> bootstrap() async {
    try {
      final token = await _storage.readAccessToken();
      if (token == null || token.isEmpty) {
        state = state.copyWith(clearUser: true, isBootstrapping: false);
        return;
      }
      final res = await _api.get('/auth/me');
      final user = AuthUser.fromJson((res['user'] as Map<String, dynamic>?) ?? const {});
      state = state.copyWith(user: user, isBootstrapping: false);
      await _registerPushTokenBestEffort();
    } catch (_) {
      await _storage.clearTokens();
      state = state.copyWith(clearUser: true, isBootstrapping: false);
    }
  }

  String _currentPlatform() {
    if (kIsWeb) return 'WEB';
    if (Platform.isAndroid) return 'ANDROID';
    if (Platform.isIOS) return 'IOS';
    return 'API';
  }

  Future<void> _registerPushTokenBestEffort() async {
    try {
      final fcmToken = await PushNotificationService().initializeAndGetToken();
      if (fcmToken == null || fcmToken.trim().length < 10) return;
      final platform = _currentPlatform();
      if (platform != 'ANDROID' && platform != 'IOS' && platform != 'WEB') return;
      await _api.post('/notifications/device-tokens', data: {
        'platform': platform,
        'fcmToken': fcmToken.trim(),
      });
    } catch (_) {
      // Push token registration is non-blocking.
    }
  }

  Future<AuthUser> login({
    required String identifier,
    required String password,
  }) async {
    final platform = _currentPlatform();
    final res = await _api.post('/auth/login', data: {
      'identifier': identifier.trim(),
      'password': password,
      'clientType': 'mobile',
      if (platform == 'ANDROID' || platform == 'IOS') 'devicePlatform': platform,
    });

    final user = AuthUser.fromJson((res['user'] as Map<String, dynamic>?) ?? const {});
    if (user.role == UserRole.superAdmin) {
      throw ApiException(
        message: 'Super Admin access is restricted to the private web console.',
        code: 'ROLE_FORBIDDEN_ON_MOBILE',
        statusCode: 403,
      );
    }

    final accessToken = res['accessToken'] as String?;
    final refreshToken = res['refreshToken'] as String?;
    if (accessToken == null || refreshToken == null) {
      throw ApiException(
        message: 'Authentication tokens missing from server response.',
        code: 'INVALID_AUTH_PAYLOAD',
      );
    }

    await _storage.saveTokens(accessToken: accessToken, refreshToken: refreshToken);
    state = state.copyWith(user: user, isBootstrapping: false);
    await _registerPushTokenBestEffort();
    return user;
  }

  Future<AuthUser> loginAdmin({
    required String email,
    required String password,
  }) async {
    final res = await _api.post('/admin/auth/login', data: {
      'email': email.trim().toLowerCase(),
      'password': password,
      'clientType': 'mobile',
      'deviceName': 'Aashrya Mobile Admin Console',
    });

    final user = AuthUser.fromJson((res['user'] as Map<String, dynamic>?) ?? const {});
    if (user.role != UserRole.superAdmin) {
      throw ApiException(
        message: 'Private Super Admin role required.',
        code: 'ROLE_FORBIDDEN',
        statusCode: 403,
      );
    }

    final accessToken = res['accessToken'] as String?;
    final refreshToken = res['refreshToken'] as String?;
    if (accessToken == null || refreshToken == null) {
      throw ApiException(
        message: 'Authentication tokens missing from server response.',
        code: 'INVALID_AUTH_PAYLOAD',
      );
    }

    await _storage.saveTokens(accessToken: accessToken, refreshToken: refreshToken);
    state = state.copyWith(user: user, isBootstrapping: false);
    return user;
  }

  Future<String?> register({
    required String fullName,
    required String role,
    String? email,
    String? phone,
    String? businessName,
    required String password,
  }) async {
    final hasEmail = email != null && email.trim().isNotEmpty;
    final res = await _api.post('/auth/register', data: {
      'fullName': fullName.trim(),
      'role': role,
      if (hasEmail) 'email': email.trim(),
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      if (businessName != null && businessName.trim().isNotEmpty) 'businessName': businessName.trim(),
      'password': password,
      'verificationChannel': hasEmail ? 'EMAIL' : 'PHONE',
      'clientType': 'mobile',
    });

    final verification = res['verification'] as Map<String, dynamic>?;
    return verification?['demoOtp'] as String?;
  }

  Future<String?> resendOtp({
    required String channel,
    required String target,
    String purpose = 'REGISTER',
  }) async {
    final res = await _api.post('/auth/otp/send', data: {
      'targetType': channel == 'email' ? 'EMAIL' : 'PHONE',
      'targetValue': target.trim(),
      'purpose': purpose,
    });
    return res['demoOtp'] as String?;
  }

  Future<void> verifyOtp({
    required String channel,
    required String target,
    required String otpCode,
  }) async {
    await _api.post('/auth/otp/verify', data: {
      'targetType': channel == 'email' ? 'EMAIL' : 'PHONE',
      'targetValue': target.trim(),
      'purpose': 'REGISTER',
      'code': otpCode.trim(),
      'clientType': 'mobile',
    });
  }

  Future<void> refreshUserProfile() async {
    if (state.user == null) return;
    final res = await _api.get('/auth/me');
    final user = AuthUser.fromJson((res['user'] as Map<String, dynamic>?) ?? const {});
    state = state.copyWith(user: user);
  }

  Future<void> updateProfile(Map<String, dynamic> payload) async {
    final res = await _api.patch('/auth/me/profile', data: payload);
    final user = AuthUser.fromJson((res['user'] as Map<String, dynamic>?) ?? const {});
    state = state.copyWith(user: user);
  }

  Future<void> startLocalPreview(UserRole role) async {
    if (!AppConfig.allowLocalPreview) {
      throw ApiException(
        message: 'Local preview mode is disabled in production builds.',
        code: 'PREVIEW_DISABLED',
        statusCode: 403,
      );
    }
    LocalPreviewStore.instance.startPreview(role);
    final res = await LocalPreviewStore.instance.handle('GET', '/auth/me');
    final user = AuthUser.fromJson((res['user'] as Map<String, dynamic>?) ?? const {});
    state = state.copyWith(user: user, isBootstrapping: false, isPreviewMode: true);
  }

  Future<void> logoutAllDevices() async {
    if (state.isPreviewMode) {
      LocalPreviewStore.instance.exitPreview();
      state = state.copyWith(clearUser: true, isBootstrapping: false, isPreviewMode: false);
      return;
    }
    try {
      await _api.post('/auth/logout-all', data: const {});
    } catch (_) {
      // Clear tokens even if network fails.
    } finally {
      await _storage.clearTokens();
      state = state.copyWith(clearUser: true, isBootstrapping: false, isPreviewMode: false);
    }
  }

  Future<Map<String, dynamic>?> fetchSyncStatus() async {
    if (state.user == null) return null;
    try {
      return await _api.get('/sync/status');
    } catch (_) {
      return null;
    }
  }

  Future<void> logout() async {
    if (state.isPreviewMode) {
      LocalPreviewStore.instance.exitPreview();
      state = state.copyWith(clearUser: true, isBootstrapping: false, isPreviewMode: false);
      return;
    }
    try {
      await _api.post('/auth/logout', data: const {});
    } catch (_) {
      // Ignore network errors while revoking local session credentials.
    } finally {
      await _storage.clearTokens();
      state = state.copyWith(clearUser: true, isBootstrapping: false, isPreviewMode: false);
    }
  }
}

final authNotifierProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(apiClientProvider), ref.watch(tokenStorageProvider));
});
