// lib/services/api.service.dart
import 'package:get/get.dart';
import 'package:get/get_connect/http/src/request/request.dart';
import 'package:atomicos_mobile/config/config.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/date_time.helper.dart';
import 'package:atomicos_mobile/locales/locales.dart';
import 'package:atomicos_mobile/models/api_response.model.dart';
import 'package:atomicos_mobile/models/pagination.model.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/storage.service.dart';

import '../modules/auth/auth.dart';
import '../modules/setting/setting.dart';

class ApiService extends GetConnect {
  static const String sessionReplacedError = 'Active session not found';

  static final RegExp _rawTransportErrorRegex = RegExp(
    r'SocketException|TimeoutException|HandshakeException|ClientException|'
    r'HttpException|connection timed out|Failed host lookup|'
    r'Connection reset by peer|Broken pipe|Software caused connection abort',
    caseSensitive: false,
  );

  /// Replaces low-level Dart/socket transport strings with a calm user-facing
  /// network notice while preserving real backend validation messages.
  static String sanitizeTransportMessage(String? raw, {int? statusCode}) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) {
      return statusCode != null
          ? HttpStatusMap.getMessage(statusCode)
          : AppLocales.common.connectionInterrupted.tr;
    }
    if (_rawTransportErrorRegex.hasMatch(trimmed)) {
      return AppLocales.common.connectionInterrupted.tr;
    }
    return trimmed;
  }

  @override
  void onInit() {
    super.onInit();
    _setupHttpClient();
    _setupInterceptors();
  }

  void _setupHttpClient() {
    httpClient.baseUrl = AppConfig.apiBaseUrl;
    httpClient.timeout = Design.timers.apiTimeout;
    httpClient.defaultContentType = AppConstants.contentTypeJson;
  }

  void _setupInterceptors() {
    httpClient.addRequestModifier<dynamic>((request) async {
      request.headers[AuthHeaders.accept] = AppConstants.contentTypeJson;
      final isMultipart = request.headers[AuthHeaders.multipart] == 'true';
      if (!isMultipart) {
        request.headers[AuthHeaders.contentType] = AppConstants.contentTypeJson;
      } else {
        request.headers.remove(AuthHeaders.contentType);
      }
      request.headers[AuthHeaders.platform] = AppConstants.currentPlatform;
      String apiLocale = 'en';
      if (Get.isRegistered<SettingController>()) {
        final code = Get.find<SettingController>().localeCode.value;
        apiLocale = code.split('_').first.toLowerCase();
      } else if (Get.isRegistered<StorageService>()) {
        final code = Get.find<StorageService>().getLocaleCode() ?? 'en_US';
        apiLocale = code.split('_').first.toLowerCase();
      }
      request.headers[AuthHeaders.locale] = apiLocale;
      request.headers[AuthHeaders.acceptLanguage] = apiLocale;
      request.headers[AuthHeaders.timezoneOffset] = AppDateTime.isoOffset;
      String token = '';
      if (Get.isRegistered<AuthController>()) {
        token = Get.find<AuthController>().authToken.value;
      }
      if (token.isEmpty && Get.isRegistered<StorageService>()) {
        token = Get.find<StorageService>().getToken() ?? '';
      }
      if (token.isNotEmpty) {
        request.headers[AuthHeaders.authorization] =
            '${AppConstants.bearerPrefix}$token';
      }
      return request;
    });

    httpClient.addResponseModifier((request, response) {
      _handleSessionExpiry(request, response);
      return response;
    });
  }

  Future<Response<T>> _withLoading<T>(
    Future<Response<T>> Function() fn,
    bool showLoading,
  ) async {
    try {
      if (showLoading) _showLoading();
      return await fn();
    } finally {
      // Always rebalance when a show was requested - the show may have failed
      // partway (e.g. an Rx write during a build phase), and it can already
      // have incremented the counter; leaking it leaves the app stuck behind
      // the blocking overlay forever.
      if (showLoading) _hideLoading();
    }
  }

  @override
  Future<Response<T>> get<T>(
    String url, {
    String? contentType,
    Decoder<T>? decoder,
    Map<String, String>? headers,
    Map<String, dynamic>? query,
    bool showLoading = true,
  }) async {
    return _withLoading(
      () => super.get(
        url,
        contentType: contentType,
        decoder: decoder,
        headers: headers,
        query: query,
      ),
      showLoading,
    );
  }

  @override
  Future<Response<T>> post<T>(
    String? url,
    dynamic body, {
    String? contentType,
    Decoder<T>? decoder,
    Map<String, String>? headers,
    Map<String, dynamic>? query,
    Progress? uploadProgress,
    bool showLoading = true,
  }) async {
    return _withLoading(
      () => super.post(
        url,
        body,
        contentType: contentType,
        decoder: decoder,
        headers: headers,
        query: query,
        uploadProgress: uploadProgress,
      ),
      showLoading,
    );
  }

  Future<Response<T>> postMultipart<T>(
    String url,
    FormData form, {
    bool showLoading = false,
    Progress? uploadProgress,
  }) async {
    return _withLoading(
      () => super.post(
        url,
        form,
        headers: {AuthHeaders.multipart: 'true'},
        uploadProgress: uploadProgress,
      ),
      showLoading,
    );
  }

  @override
  Future<Response<T>> put<T>(
    String url,
    dynamic body, {
    String? contentType,
    Decoder<T>? decoder,
    Map<String, String>? headers,
    Map<String, dynamic>? query,
    Progress? uploadProgress,
    bool showLoading = true,
  }) async {
    return _withLoading(
      () => super.put(
        url,
        body,
        contentType: contentType,
        decoder: decoder,
        headers: headers,
        query: query,
        uploadProgress: uploadProgress,
      ),
      showLoading,
    );
  }

  @override
  Future<Response<T>> delete<T>(
    String url, {
    String? contentType,
    Decoder<T>? decoder,
    Map<String, String>? headers,
    Map<String, dynamic>? query,
    bool showLoading = true,
  }) async {
    return _withLoading(
      () => super.delete(
        url,
        contentType: contentType,
        decoder: decoder,
        headers: headers,
        query: query,
      ),
      showLoading,
    );
  }

  void _showLoading() => AppLoading.show();
  void _hideLoading() => AppLoading.hide();

  // ===== RECORD & LIST PARSERS =====

  /// Single-record wrapper keys used by the core's JSON envelope. Records are
  /// merged into the root map so flat `fromJson` factories parse directly.
  static const List<String> _recordWrapperKeys = [
    'user',
    'atom',
    'recording',
    'category',
    'event',
    'notification',
    'subscription',
    'coupon',
    'asset',
    'version',
    'room',
    'message',
    'product',
    'transaction',
    'access',
    'feedback',
  ];

  /// Flattens a Rails JSON:API `{id, type, attributes}` map into a flat map.
  static Map<String, dynamic> flattenRecord(dynamic data) {
    if (data is! Map) return const {};
    final map = Map<String, dynamic>.from(data);
    if (map[ApiKeys.attributes] is Map) {
      final attributes = Map<String, dynamic>.from(
        map[ApiKeys.attributes] as Map,
      );
      if (map[ApiKeys.id] != null) {
        attributes[ApiKeys.id] = map[ApiKeys.id].toString();
      }
      return attributes;
    }
    return map;
  }

  /// Parses a single record response into [ApiResponse<T>].
  /// Deterministically flattens JSON:API `{id, type, attributes}` records.
  ApiResponse<T> parseRecord<T>(
    Response response, [
    T Function(Map<String, dynamic> json)? fromJson,
  ]) {
    final body = response.body is Map
        ? Map<String, dynamic>.from(response.body as Map)
        : <String, dynamic>{};
    final status = body[ApiKeys.status] is Map
        ? Map<String, dynamic>.from(body[ApiKeys.status] as Map)
        : <String, dynamic>{};
    final statusCode =
        status[ApiKeys.code] as int? ?? response.statusCode ?? 500;
    final data = body[ApiKeys.data];
    Map<String, dynamic>? meta = body[ApiKeys.meta] is Map
        ? Map<String, dynamic>.from(body[ApiKeys.meta] as Map)
        : null;

    // The AtomicOS core returns auth fields inside `data` (e.g.
    // {user: {...}, token: "…"}, {otp_sent: true},
    // {remaining_attempts: …, cooldown_remaining: …}) while upstream-style
    // callers read them from `meta`. Lift them so both contracts work -
    // without this, password sign-in failed despite correct credentials
    // because `meta.token` was always null.
    if (data is Map) {
      const liftedKeys = <String>[
        'token',
        'otp_sent',
        'remaining_attempts',
        'cooldown_remaining',
        'password_required',
        'challenge_token',
        'room_id',
      ];
      for (final key in liftedKeys) {
        if (data[key] != null) {
          (meta ??= <String, dynamic>{})[key] = data[key];
        }
      }
    }

    // Single-record envelopes: our core wraps records as `{ <singular>: {…} }`
    // (auth adds siblings like `token`). Merge the inner map up so flat models
    // (UserModel, AtomModel, …) parse directly - the pre-merge client
    // unwrapped these at call sites; merged upstream callers rely on this
    // parser instead.
    var recordData = data is Map ? flattenRecord(data) : null;
    if (recordData != null && recordData[ApiKeys.id] == null) {
      final flat = recordData;
      for (final key in _recordWrapperKeys) {
        final inner = flat[key];
        if (inner is Map) {
          recordData = {
            ...flat,
            ...Map<String, dynamic>.from(inner),
          };
          break;
        }
      }
    }

    final T? parsedData = (fromJson != null && recordData != null)
        ? fromJson(recordData)
        : (data is T ? data : null);

    if (response.hasError || !(status[ApiKeys.success] as bool? ?? false)) {
      // Optional: Log API errors to analytics
      // try {
      //   final analytics = Get.find<AnalyticsService>();
      //   analytics.logError(
      //     status['error'] as String? ??
      //         response.statusText ??
      //         'Unknown API error',
      //     context: response.url?.path ?? 'api_call',
      //   );
      // } catch (_) {
      //   // Analytics not initialized, ignore
      // }
      return ApiResponse.error(
        message: sanitizeTransportMessage(
          status[ApiKeys.error] as String? ??
              status[ApiKeys.message] as String? ??
              response.statusText,
          statusCode: statusCode,
        ),
        statusCode: statusCode,
        data: parsedData,
        error: status[ApiKeys.error] as String?,
        meta: meta,
      );
    }

    return ApiResponse.success(
      message:
          status[ApiKeys.message] as String? ??
          HttpStatusMap.getMessage(statusCode),
      statusCode: statusCode,
      data: parsedData,
      meta: meta,
    );
  }

  /// Parses a paginated collection response into [PaginatedResponse<T>].
  /// Automatically flattens each JSON:API record in `data`.
  PaginatedResponse<T> parsePagyList<T>(
    Response response,
    T Function(Map<String, dynamic> data) fromJson,
  ) {
    final body = response.body is Map
        ? Map<String, dynamic>.from(response.body as Map)
        : <String, dynamic>{};
    final status = body[ApiKeys.status] is Map
        ? Map<String, dynamic>.from(body[ApiKeys.status] as Map)
        : <String, dynamic>{};
    final statusCode =
        status[ApiKeys.code] as int? ?? response.statusCode ?? 500;
    final data = body[ApiKeys.data];
    final meta = body[ApiKeys.meta];

    final isSuccess = (status[ApiKeys.success] as bool? ?? false) && !response.hasError;
    final rawMsg =
        status[ApiKeys.message] as String? ??
        status[ApiKeys.error] as String? ??
        response.statusText;
    final msg = isSuccess
        ? (rawMsg ?? HttpStatusMap.getMessage(statusCode))
        : sanitizeTransportMessage(rawMsg, statusCode: statusCode);

    final List<T> records = [];
    if (data is List) {
      for (final item in data) {
        if (item is Map) {
          records.add(fromJson(flattenRecord(item)));
        }
      }
    }

    PaginationMeta? pagination;
    if (meta is Map && meta[ApiKeys.pagination] is Map) {
      pagination = PaginationMeta.fromJson(
        Map<String, dynamic>.from(meta[ApiKeys.pagination] as Map),
      );
    }

    return PaginatedResponse<T>(
      records: records,
      pagination: pagination,
      message: msg,
      statusCode: statusCode,
      success: isSuccess && !response.hasError,
    );
  }

  // ===== RESPONSE HANDLING (envelope-aware helpers) =====

  /// Parses a single-record/void response using this app's `{status, data}`
  /// envelope. Unlike [parseRecord] it does not assume a JSON:API body shape,
  /// so callers stay working across both envelope generations.
  ApiResponse<T> parseResponse<T>(
    Response response,
    T? Function(dynamic data) fromJson,
  ) {
    final body = response.body is Map
        ? Map<String, dynamic>.from(response.body as Map)
        : <String, dynamic>{};
    final status = body[ApiKeys.status] is Map
        ? Map<String, dynamic>.from(body[ApiKeys.status] as Map)
        : <String, dynamic>{};
    final statusCode =
        status[ApiKeys.code] as int? ?? response.statusCode ?? 500;
    final data = body[ApiKeys.data];

    if (response.hasError || !(status[ApiKeys.success] as bool? ?? false)) {
      return ApiResponse.error(
        message: sanitizeTransportMessage(
          status[ApiKeys.error] as String? ??
              status[ApiKeys.message] as String? ??
              response.statusText,
          statusCode: statusCode,
        ),
        statusCode: statusCode,
        data: data != null ? fromJson(data) : null,
      );
    }

    return ApiResponse.success(
      message:
          status[ApiKeys.message] as String? ??
          HttpStatusMap.getMessage(statusCode),
      statusCode: statusCode,
      data: data != null ? fromJson(data) : null,
    );
  }

  /// Parses a paginated collection response into [PaginatedResponse<T>],
  /// reading `meta.pagination` - the app's Pagy-style envelope.
  PaginatedResponse<T> parsePaginatedResponse<T>(
    Response response,
    T Function(Map<String, dynamic> data) fromJson,
  ) {
    final body = response.body is Map
        ? Map<String, dynamic>.from(response.body as Map)
        : <String, dynamic>{};
    final status = body[ApiKeys.status] is Map
        ? Map<String, dynamic>.from(body[ApiKeys.status] as Map)
        : <String, dynamic>{};
    final statusCode =
        status[ApiKeys.code] as int? ?? response.statusCode ?? 500;
    final data = body[ApiKeys.data];
    final meta = body[ApiKeys.meta];

    final isSuccess = (status[ApiKeys.success] as bool? ?? false) && !response.hasError;
    final rawMsg =
        status[ApiKeys.message] as String? ??
        status[ApiKeys.error] as String? ??
        response.statusText;
    final msg = isSuccess
        ? (rawMsg ?? HttpStatusMap.getMessage(statusCode))
        : sanitizeTransportMessage(rawMsg, statusCode: statusCode);

    // Items are JSON:API records (`{id, type, attributes}`) - flatten each one
    // (attributes merged + id lifted) exactly like the pre-merge
    // ApiHelper.parseList did; without this every model parsed empty (that was
    // the "atom cards show no text" bug).
    final List<T> records = [];
    if (data is List) {
      for (final item in data) {
        if (item is Map) {
          records.add(
            fromJson(flattenRecord(Map<String, dynamic>.from(item))),
          );
        }
      }
    }

    PaginationMeta? pagination;
    if (meta is Map && meta[ApiKeys.pagination] is Map) {
      pagination = PaginationMeta.fromJson(
        Map<String, dynamic>.from(meta[ApiKeys.pagination] as Map),
      );
    }

    return PaginatedResponse<T>(
      records: records,
      pagination: pagination,
      message: msg,
      statusCode: statusCode,
      success: isSuccess && !response.hasError,
    );
  }

  // ===== PRIVATE HELPERS =====

  void _handleSessionExpiry(Request request, Response response) {
    if (response.statusCode == HttpStatus.unauthorized) {
      if (Get.isRegistered<AuthController>()) {
        final authController = Get.find<AuthController>();
        final serverError = _bodyError(response.body);
        final isSessionReplaced = serverError == sessionReplacedError;
        final isAuthRoute =
            request.url.path.contains(ServerRoutes.signIn) ||
            request.url.path.contains(ServerRoutes.signUp) ||
            request.url.path.contains(ServerRoutes.peekUser);

        if (!isAuthRoute &&
            (authController.isLoggedIn.value ||
                authController.authToken.value.isNotEmpty)) {
          authController.handleSessionExpired(replaced: isSessionReplaced);
        }
      }
    }
  }

  String? _bodyError(dynamic body) {
    if (body is Map) {
      final status = body[ApiKeys.status];
      if (status is Map) return status[ApiKeys.error] as String?;
    }
    return null;
  }
}
