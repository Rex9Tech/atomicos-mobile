// lib/config/app.config.dart

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';

class AppEnvironment {
  const AppEnvironment._();

  static const dev = '.env.dev';
  static const uat = '.env.uat';
  static const prod = '.env.prod';

  static const development = 'development';
  static const staging = 'staging';
  static const production = 'production';
}

class AppConfig {
  const AppConfig();

  // ===== ENVIRONMENT VARIABLES =====
  /// Raw env key injected at build time via --dart-define (e.g. ".env.dev").
  static const String appEnv = String.fromEnvironment(
    AppConstants.envKey,
    defaultValue: AppEnvironment.dev,
  );

  /// Canonical environment name expected by the backend: development | staging | production.
  static String get environment => switch (appEnv) {
    AppEnvironment.dev => AppEnvironment.development,
    AppEnvironment.uat => AppEnvironment.staging,
    AppEnvironment.prod => AppEnvironment.production,
    _ => AppEnvironment.development,
  };
  static String _env(String key, [String fallback = '']) {
    try {
      if (dotenv.isInitialized) {
        return dotenv.env[key] ?? fallback;
      }
    } catch (_) {}
    return fallback;
  }

  static String get appName => _env(AppConstants.nameKey, 'AtomicOS');
  static String get appVersion => AppInfo.version;

  /// Canonical brand slug (e.g. 'rexone' or 'meritmoon').
  static String get appSlug => appName
      .trim()
      .toLowerCase()
      .replaceFirst(RegExp(r'\s+mobile$', caseSensitive: false), '')
      .replaceAll(RegExp(r'[^a-z0-9_]'), '_');

  /// Universal offline database name (e.g. 'rexone_offline' or 'meritmoon_offline').
  static String get offlineDbName => '${appSlug}_offline';
  static String get apiBaseUrl => UrlHelper.normalizeBaseUrl(
    _env(AppConstants.apiBaseUrlKey, ''),
  );
  static String get wsBaseUrl {
    final api = apiBaseUrl;
    if (api.startsWith('${NetworkSchemes.https}://')) {
      return api.replaceFirst(
        '${NetworkSchemes.https}://',
        '${NetworkSchemes.wss}://',
      );
    } else if (api.startsWith('${NetworkSchemes.http}://')) {
      return api.replaceFirst(
        '${NetworkSchemes.http}://',
        '${NetworkSchemes.ws}://',
      );
    }
    return '${NetworkSchemes.ws}://$api';
  }

  static String get googleServerClientId =>
      _env(AppConstants.googleServerClientIdKey, '');

  static String get oneSignalAppId =>
      _env(AppConstants.oneSignalAppIdKey, '');

  static String get androidAppId =>
      _env(AppConstants.androidAppIdKey, '');

  static String get iosAppId =>
      _env(AppConstants.iosAppIdKey, '');

  static String get offlineEncryptionKey =>
      _env(AppConstants.mediaOfflineEncryptionKey, '').trim();

  static String get fromEmail =>
      _env(AppConstants.fromEmailKey, '');

  /// Public website URL derived dynamically from runtime config (`WEB_BASE_URL`,
  /// `FROM_EMAIL` domain, or non-local `API_BASE_URL` host stripped of `api.`).
  static String get websiteUrl => resolveWebsiteUrl(
    webBaseUrl: _env(AppConstants.webBaseUrlKey, ''),
    fromEmail: fromEmail,
    apiBaseUrl: apiBaseUrl,
  );

  /// Clean display host for marketing pills (e.g. `example.com`).
  static String get websiteDomain {
    final raw = websiteUrl;
    if (raw.isEmpty) return '';
    final host = Uri.tryParse(raw)?.host ?? '';
    return host.replaceFirst(RegExp(r'^www\.'), '');
  }

  static String resolveWebsiteUrl({
    String webBaseUrl = '',
    String fromEmail = '',
    String apiBaseUrl = '',
  }) {
    final explicit = webBaseUrl.trim();
    if (explicit.isNotEmpty) {
      final normalized = explicit.contains('://')
          ? explicit
          : 'https://$explicit';
      return normalized.replaceFirst(RegExp(r'/+$'), '');
    }

    final email = fromEmail.trim();
    final atIndex = email.indexOf('@');
    if (atIndex >= 0 && atIndex < email.length - 1) {
      final domain = email.substring(atIndex + 1).trim();
      if (_isPublicHost(domain)) {
        return 'https://$domain';
      }
    }

    final apiUri = Uri.tryParse(apiBaseUrl.trim());
    final apiHost = apiUri?.host ?? '';
    if (_isPublicHost(apiHost)) {
      final rootHost = apiHost.replaceFirst(RegExp(r'^api\.'), '');
      if (rootHost.isNotEmpty) {
        return 'https://$rootHost';
      }
    }

    return '';
  }

  static bool _isPublicHost(String host) {
    final clean = host.trim().toLowerCase();
    if (clean.isEmpty || clean == 'localhost' || clean == '127.0.0.1') {
      return false;
    }
    if (RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(clean)) {
      return false;
    }
    return clean.contains('.');
  }
}
