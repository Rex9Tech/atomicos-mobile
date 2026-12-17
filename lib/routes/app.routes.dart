// lib/routes/app_routes.dart

import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/config/config.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/components/app_dialog.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:atomicos_mobile/routes/guard.routes.dart';
import 'package:atomicos_mobile/routes/server.routes.dart';
import 'package:atomicos_mobile/services/services.dart';

import '../modules/ai/ai.dart';
import '../modules/atom_create/atom_create.dart';
import '../modules/atom_details/atom_details.dart';
import '../modules/auth/auth.dart';
import '../modules/feedback/feedback.dart';
import '../modules/home/home.dart';
import '../modules/live_activity/live_activity.dart';
import '../modules/search/search.dart';
import '../modules/payment/payment.dart';
import '../modules/profile/profile.dart';
import '../modules/setting/setting.dart';
import '../modules/notification/notification.dart';
import '../modules/permission/permission.dart';
import '../modules/recap/recap.dart';
import '../modules/welcome/welcome.dart';
import '../modules/agenda/agenda.dart';
import '../modules/splash/splash.dart';
import '../modules/media/media.dart';
import '../modules/molecule/molecule.dart';

class AppRoutes {
  // ===== SERVER ROUTES =====
  static const server = ServerRoutes;

  // ===== PUBLIC ROUTES (No Auth Required) =====
  static const String splash = '/splash';
  static const String auth = '/auth';
  static const String signinPassword = '/signin-password';
  static const String signupPasswordCreate = '/signup-password-create';
  static const String signupPasswordConfirm = '/signup-password-confirm';
  static const String signupInfo = '/signup-info';
  static const String confirmEmail = '/confirm-email';
  static const String forgotPassword = '/forgot-password';

  // ===== PROTECTED ROUTES (Auth Required) =====
  static const String home = '/home';
  static const String atomCreate = '/atom-create';
  static const String atomDetail = '/atom-detail';
  static const String molecule = '/molecule';
  static const String settings = '/settings';
  static const String feedback = '/feedback';
  static const String payment = '/payment';
  static const String purchaseHistory = '/purchase-history';
  static const String checkout = '/checkout';
  static const String mmpayCheckout = '/mmpay-checkout';
  static const String ai = '/ai';
  static const String liveActivity = '/live-activity';
  static const String search = '/search';
  static const String profile = '/profile';
  static const String notifications = '/notifications';
  static const String permissionOnboarding = '/permission-onboarding';
  static const String welcomeIntro = '/welcome-intro';
  static const String agenda = '/agenda';
  static const String adminCategories = '/admin-categories';
  static const String mediaPlaylist = '/media-playlist';
  static const String audioPlayer = '/audio-player';
  static const String videoPlayer = '/video-player';
  static const String recap = '/recap';

  // ===== PUBLIC NAVIGATION =====
  static void toSplash() => Get.offAllNamed(splash);
  static void toAuth() => Get.offAllNamed(auth);
  static void toSignInPassword() => Get.toNamed(signinPassword);
  static void toSignUpPasswordCreate() => Get.toNamed(signupPasswordCreate);
  static void toSignUpPasswordConfirm() => Get.toNamed(signupPasswordConfirm);
  static void toSignUpInfo({
    required String email,
    required String password,
    required String confirmPassword,
  }) {
    Get.toNamed(
      signupInfo,
      arguments: {
        'email': email,
        'password': password,
        'confirm_password': confirmPassword,
      },
    );
  }

  static void toConfirmEmail({required String email}) {
    Get.toNamed(confirmEmail, arguments: {'email': email});
  }

  static void toForgotPassword() => Get.toNamed(forgotPassword);

  // ===== PROTECTED NAVIGATION =====
  static void toHome() => Get.offAllNamed(home);
  static void toAtomCreate({String mode = 'import'}) =>
      Get.toNamed(atomCreate, arguments: {'mode': mode});
  static void toAtomCreateShare({required String text}) =>
      Get.toNamed(atomCreate, arguments: {'mode': 'share', 'share_text': text});
  static void toAtomCreateFile({required String path}) =>
      Get.toNamed(atomCreate, arguments: {'mode': 'import', 'share_file': path});
  /// Opens atom details. Pass [replace] to swap the current screen out of the
  /// stack - after a recording finishes, so Back returns to where the
  /// recording started instead of the (now finished) recording sheet.
  static void toAtomDetail({required String atomId, bool replace = false}) {
    final arguments = {'atom_id': atomId};
    if (replace) {
      Get.offNamed(atomDetail, arguments: arguments);
      return;
    }
    Get.toNamed(atomDetail, arguments: arguments, preventDuplicates: false);
  }

  /// Navigates to the preserved continue route (e.g. from deep links) or falls back to Home,
  /// preserving Home as the root of the navigation stack.
  static void navigateContinueURL([StorageService? storageService]) {
    final storage = storageService ?? Get.find<StorageService>();
    final continueRoute = storage.consumeContinueRoute();
    if (continueRoute != null &&
        continueRoute.isNotEmpty &&
        continueRoute != auth &&
        continueRoute != home) {
      if (continueRoute == liveActivity) {
        storage.saveRouteStack([home, liveActivity]);
        Get.offAllNamed(home);
        toLiveActivity();
        return;
      }
      if (continueRoute.startsWith('$atomDetail?')) {
        final atomId = Uri.tryParse(continueRoute)?.queryParameters['atom_id'];
        if (atomId != null && atomId.isNotEmpty) {
          storage.saveRouteStack([home, continueRoute]);
          Get.offAllNamed(home);
          toAtomDetail(atomId: atomId);
          return;
        }
      }
      if (continueRoute.startsWith('$molecule?')) {
        final moleculeId =
            Uri.tryParse(continueRoute)?.queryParameters['molecule_id'];
        if (moleculeId != null && moleculeId.isNotEmpty) {
          final spaceName = Get.isRegistered<CategoryService>()
              ? Get.find<CategoryService>().byId(moleculeId)?.name
              : null;
          storage.saveRouteStack([home, continueRoute]);
          Get.offAllNamed(home);
          toMolecule(moleculeId: moleculeId, moleculeName: spaceName);
          return;
        }
      }
      if (continueRoute == agenda || continueRoute.startsWith('$agenda?')) {
        final query = Uri.tryParse(continueRoute)?.queryParameters ?? const {};
        storage.saveRouteStack([home, continueRoute]);
        Get.offAllNamed(home);
        toAgenda(
          initialTab: query['tab'],
          contactId: query['contact_id'],
        );
        return;
      }
      storage.saveRouteStack([home, continueRoute]);
      Get.offAllNamed(home);
      Get.toNamed(continueRoute);
    } else {
      storage.saveRouteStack([home]);
      toHome();
    }
  }

  static void toSettings() => Get.toNamed(settings);
  static void toPayment() => Get.toNamed(payment);
  static void toCheckout({required String url, String? sessionId}) =>
      Get.toNamed(
        checkout,
        arguments: {
          'url': url,
          if (sessionId != null && sessionId.isNotEmpty)
            PaymentKeys.sessionId: sessionId,
        },
      );
  static void toMmpayCheckout({
    required String orderId,
    required String qr,
    required int amount,
    required String currency,
    String? expiresAt,
    String? productId,
  }) => Get.toNamed(
    mmpayCheckout,
    arguments: {
      'order_id': orderId,
      'qr': qr,
      'amount': amount,
      'currency': currency,
      'expires_at': ?expiresAt,
      'product_id': ?productId,
    },
  );
  static void toAi({
    String mode = 'auto',
    String? atomId,
    String? atomTitle,
    String? moleculeId,
    String? moleculeName,
    String? roomId,
    String? profileKey,
    String? topicKey,
    String? contactName,
    String? roomTitle,
    bool createNew = false,
    String? initialPrompt,
    bool autoSend = false,
  }) => Get.toNamed(
    ai,
    arguments: {
      'mode': mode,
      if (atomId != null && atomId.isNotEmpty) 'atom_id': atomId,
      if (atomTitle != null && atomTitle.isNotEmpty) 'atom_title': atomTitle,
      if (moleculeId != null && moleculeId.isNotEmpty) 'molecule_id': moleculeId,
      if (moleculeName != null && moleculeName.isNotEmpty)
        'molecule_name': moleculeName,
      if (roomId != null && roomId.isNotEmpty) 'room_id': roomId,
      if (profileKey != null && profileKey.isNotEmpty) 'profile_key': profileKey,
      if (topicKey != null && topicKey.isNotEmpty) 'topic_key': topicKey,
      if (contactName != null && contactName.isNotEmpty)
        'contact_name': contactName,
      if (roomTitle != null && roomTitle.isNotEmpty) 'room_title': roomTitle,
      if (createNew) 'create_new': true,
      if (initialPrompt != null && initialPrompt.trim().isNotEmpty)
        'initial_prompt': initialPrompt.trim(),
      if (autoSend) 'auto_send': true,
    },
  );

  static void toMolecule({required String moleculeId, String? moleculeName}) =>
      Get.toNamed(
        molecule,
        arguments: {
          'molecule_id': moleculeId,
          if (moleculeName != null && moleculeName.isNotEmpty)
            'molecule_name': moleculeName,
        },
        preventDuplicates: false,
      );
  static void toLiveActivity({
    String? title,
    List<Map<String, dynamic>>? contacts,
  }) => Get.toNamed(
    liveActivity,
    arguments: (title != null && title.isNotEmpty) ||
            (contacts != null && contacts.isNotEmpty)
        ? {
            if (title != null && title.isNotEmpty) 'title': title,
            if (contacts != null && contacts.isNotEmpty)
              'contacts': contacts,
          }
        : null,
  );

  /// Dedicated search screen; the fade keeps the eye on the search bar, which
  /// morphs across via its hero tag.
  static void toSearch() => Get.toNamed(search);
  static void toProfile() => Get.toNamed(profile);
  static void toPurchaseHistory() => Get.toNamed(purchaseHistory);
  static void toNotifications() => Get.toNamed(notifications);
  static void toPermissionOnboarding() => Get.toNamed(permissionOnboarding);
  static void toWelcomeIntro() => Get.toNamed(welcomeIntro);
  static void toAgenda({String? initialTab, String? contactId}) {
    final args = <String, dynamic>{
      if (initialTab != null && initialTab.isNotEmpty) 'tab': initialTab,
      if (contactId != null && contactId.isNotEmpty) 'contact_id': contactId,
    };
    Get.toNamed(
      agenda,
      arguments: args.isEmpty ? null : args,
      preventDuplicates: false,
    );
  }

  /// Admin-only category management (Settings → Categories).
  static void toAdminCategories() => Get.toNamed(adminCategories);

  static void toPlaylist() => Get.toNamed(mediaPlaylist);

  static void toAudioPlayer() {
    if (Get.isRegistered<AudioPlayerService>()) {
      Get.find<AudioPlayerService>().isFullPlayerOpen.value = true;
    }
    Get.toNamed(audioPlayer);
  }

  static void toVideoPlayer() => Get.toNamed(videoPlayer);

  static void toRecap() => Get.toNamed(recap);

  /// Resolves and routes an incoming deep link or notification link.
  ///
  /// External links prompt confirmation before opening. Unsupported or
  /// Web-only routes keep the current page open and notify the user.
  static Future<void> handleDeepLink(String? rawLink) async {
    try {
      final target = resolveNotificationRoute(rawLink);
      if (target == null) {
        if (isExternalNotificationLink(rawLink)) {
          final context = Get.context;
          if (context == null) return;

          final shouldOpen = await AppDialog.confirm(
            context: context,
            title: AppLocales.notification.externalTitle.tr,
            message: AppLocales.notification.externalMessage.tr,
            confirmLabel: AppLocales.notification.externalConfirm.tr,
          );
          if (shouldOpen) {
            await launchUrl(
              Uri.parse(_cleanLinkInput(rawLink) ?? rawLink!.trim()),
              mode: LaunchMode.externalApplication,
            );
          }
          return;
        }
        if (rawLink?.trim().isNotEmpty == true) {
          await showWebOnlyNotificationNotice();
        }
        return;
      }

      final storage = Get.isRegistered<StorageService>()
          ? Get.find<StorageService>()
          : null;
      final authController = Get.isRegistered<AuthController>()
          ? Get.find<AuthController>()
          : null;

      final isLoggedIn = authController?.isLoggedIn.value ?? false;

      // If route is protected and user is not logged in: save continueRoute and go to auth
      if (!isLoggedIn) {
        storage?.clearRouteStack();
        storage?.setContinueRoute(target);
        toAuth();
        return;
      }
      if (target == liveActivity) {
        toLiveActivity();
        return;
      }
      if (target.startsWith('$atomDetail?')) {
        final query = Uri.tryParse(target)?.queryParameters ?? const {};
        final id = query['atom_id'];
        if (id != null && id.isNotEmpty) {
          toAtomDetail(atomId: id);
          return;
        }
      }
      if (target.startsWith('$molecule?')) {
        final query = Uri.tryParse(target)?.queryParameters ?? const {};
        final id = query['molecule_id'];
        if (id != null && id.isNotEmpty) {
          final spaceName = Get.isRegistered<CategoryService>()
              ? Get.find<CategoryService>().byId(id)?.name
              : null;
          toMolecule(moleculeId: id, moleculeName: spaceName);
          return;
        }
      }
      if (target == agenda || target.startsWith('$agenda?')) {
        final query = Uri.tryParse(target)?.queryParameters ?? const {};
        final contactId = query['contact_id'];
        if (query['tab'] == 'people' &&
            contactId != null &&
            contactId.isNotEmpty) {
          final currentContext = Get.context;
          if (currentContext != null) {
            unawaited(
              showPersonBriefSheet(
                currentContext,
                contactId: contactId,
              ),
            );
            return;
          }
        }
        toAgenda(
          initialTab: query['tab'],
          contactId: contactId,
        );
        return;
      }
      if (target == ai || target.startsWith('$ai?')) {
        // AI links carry the room (and its molecule) so the tap lands on the
        // related conversation rather than the default one.
        final query = Uri.tryParse(target)?.queryParameters ?? const {};
        toAi(
          roomId: query['room_id'],
          moleculeId: query['molecule_id'],
          moleculeName: query['molecule_name'],
        );
        return;
      }

      if (target == payment || target.startsWith('$payment?')) {
        unawaited(closeInAppWebView().catchError((_) {}));
        if (Get.currentRoute == checkout) {
          Get.back();
        }
        final query = Uri.tryParse(target)?.queryParameters ?? const {};
        final returnStatus = query['status'];
        final sessionId = query[PaymentKeys.sessionId];
        if (Get.isRegistered<PaymentController>() &&
            ((returnStatus != null && returnStatus.isNotEmpty) ||
                (sessionId != null && sessionId.isNotEmpty))) {
          unawaited(
            Get.find<PaymentController>().handleCheckoutReturn(
              status: returnStatus,
              sessionId: sessionId,
            ),
          );
        }
        if (Get.currentRoute == payment) return;
        storage?.saveRouteStack([home, payment]);
        Get.offAllNamed(home);
        Get.toNamed(payment);
        return;
      }

      // If user is already on the target route, avoid duplicate push
      if (Get.currentRoute == target) {
        return;
      }

      // User is authenticated: ensure Home is the base of the back stack
      if (target == home) {
        storage?.saveRouteStack([home]);
        toHome();
        return;
      }

      storage?.saveRouteStack([home, target]);
      Get.offAllNamed(home);
      Get.toNamed(target);
    } catch (e) {
      debugPrint('❌ Error routing deep link: $e');
    }
  }

  static String? _cleanLinkInput(String? rawLink) {
    var value = rawLink?.trim();
    if (value == null || value.isEmpty) return null;
    value = value.replaceFirst(RegExp(r'[.,;)]+$'), '').trim();
    if (value.startsWith('<') && value.endsWith('>') && value.length > 2) {
      value = value.substring(1, value.length - 1).trim();
    }
    value = value.replaceFirst(RegExp(r'[.,;)]+$'), '').trim();
    return value.isEmpty ? null : value;
  }

  static bool _isOwnWebOrigin(Uri uri) {
    final scheme = uri.scheme.toLowerCase();
    if (scheme != NetworkSchemes.http && scheme != NetworkSchemes.https) {
      return false;
    }
    final domain = AppConfig.websiteDomain.trim().toLowerCase();
    final host = uri.host.trim().toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    if (host.isEmpty) return false;
    if (domain.isNotEmpty && (host == domain || host == 'app.$domain')) {
      return true;
    }
    return false;
  }

  static String? _extractEntityId(String rawPath, List<String> prefixes) {
    final lower = rawPath.toLowerCase();
    for (final prefix in prefixes) {
      if (lower.startsWith(prefix)) {
        final rest = rawPath
            .substring(prefix.length)
            .split(RegExp(r'[/?#\s]+'))
            .first
            .trim();
        if (rest.isNotEmpty) return rest;
      }
    }
    return null;
  }

  /// Converts Core's platform-neutral link or custom scheme URI (e.g. rexone://ai)
  /// into a registered Mobile route.
  static String? resolveNotificationRoute(String? rawLink) {
    final value = _cleanLinkInput(rawLink);
    if (value == null) return null;

    final uri = Uri.tryParse(value);
    if (uri == null) return null;

    String rawPath;
    String? query;
    var isAppCustomScheme = false;

    if (uri.hasScheme) {
      final scheme = uri.scheme.toLowerCase();
      if (isAppScheme(scheme)) {
        isAppCustomScheme = true;
        final host = uri.host.isNotEmpty ? '/${uri.host}' : '';
        rawPath = '$host${uri.path}';
      } else if (_isOwnWebOrigin(uri)) {
        rawPath = uri.path.isEmpty ? '/' : uri.path;
      } else {
        return null;
      }
      if (uri.hasQuery) {
        query = uri.query;
      }
    } else {
      rawPath = uri.path.startsWith('/') ? uri.path : '/${uri.path}';
      if (uri.hasQuery) {
        query = uri.query;
      }
    }

    if (rawPath.length > 1 && rawPath.endsWith('/')) {
      rawPath = rawPath.substring(0, rawPath.length - 1);
    }
    final path = rawPath.toLowerCase();

    if (path == '/' || path == home) return home;
    if (path == profile) return profile;
    if (path == payment || path.startsWith('$payment/')) {
      return query != null && query.isNotEmpty ? '$payment?$query' : payment;
    }
    if (path == ai) {
      return query != null && query.isNotEmpty ? '$ai?$query' : ai;
    }
    if (path == agenda) {
      return query != null && query.isNotEmpty ? '$agenda?$query' : agenda;
    }
    if (path == notifications) return notifications;
    if (path == settings) return settings;
    if (path == mediaPlaylist) return mediaPlaylist;
    if (path == liveActivity || path == '/recordings/start') return liveActivity;

    final atomId = _extractEntityId(rawPath, const ['/atoms/', '/atom/']);
    if (atomId != null) return '$atomDetail?atom_id=$atomId';

    final spaceId = _extractEntityId(
      rawPath,
      const [
        '/spaces/',
        '/space/',
        '/molecules/',
        '/molecule/',
        '/neurons/',
        '/neuron/',
      ],
    );
    if (spaceId != null) return '$molecule?molecule_id=$spaceId';

    final contactId = _extractEntityId(
      rawPath,
      const ['/contacts/', '/contact/'],
    );
    if (contactId != null) return '$agenda?tab=people&contact_id=$contactId';

    // Non-existent route from custom scheme defaults directly to home.
    if (isAppCustomScheme) {
      return home;
    }

    return null;
  }

  static String _canonicalSchemeBase(String scheme) {
    return scheme
        .trim()
        .toLowerCase()
        .replaceFirst(RegExp(r'[-_](?:uat|dev|staging|prod)$'), '')
        .replaceAll(RegExp(r'[-_]'), '');
  }

  /// True when [scheme] belongs to this app (configured flavor scheme, its
  /// hyphenated Android manifest variant, or any flavor variant sharing the
  /// canonical base product slug).
  static bool isAppScheme(String? scheme) {
    final normalized = _canonicalSchemeBase(scheme ?? '');
    if (normalized.isEmpty) return false;

    final configured = _canonicalSchemeBase(NotificationConstants.appUrlScheme);
    return configured.isNotEmpty && normalized == configured;
  }

  /// Canonical markdown link handler used by AI chat bubbles, note details,
  /// and cards: routes relative paths and app schemes in-app, and opens only
  /// safe web/contact schemes externally.
  static Future<void> handleMarkdownLink(String? rawHref) async {
    final href = _cleanLinkInput(rawHref);
    if (href == null) return;

    FocusManager.instance.primaryFocus?.unfocus();

    if (resolveNotificationRoute(href) != null) {
      await handleDeepLink(href);
      return;
    }

    final uri = Uri.tryParse(href);
    if (uri == null) return;
    final scheme = uri.scheme.toLowerCase();
    if (scheme == NetworkSchemes.http ||
        scheme == NetworkSchemes.https ||
        scheme == 'mailto' ||
        scheme == 'tel') {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  static bool isExternalNotificationLink(String? rawLink) {
    final uri = Uri.tryParse(rawLink?.trim() ?? '');
    return uri != null &&
        uri.scheme == NotificationConstants.externalLinkScheme &&
        uri.host.isNotEmpty;
  }

  static Future<void> showWebOnlyNotificationNotice() async {
    final context = Get.context;
    if (context == null) return;

    await AppDialog.confirm(
      context: context,
      title: AppLocales.notification.webOnlyTitle.tr,
      message: AppLocales.notification.webOnlyMessage.tr,
      confirmLabel: AppLocales.notification.webOnlyConfirm.tr,
    );
  }


  static final unknownRoute = GetPage(
    name: '/not-found',
    page: () => const SplashPage(),
    binding: BindingsBuilder(() {
      Get.put(SplashController());
    }),
  );

  static final pages = [
    // Public Pages
    GetPage(
      name: splash,
      page: () => const SplashPage(),
      binding: BindingsBuilder(() {
        Get.put(SplashController());
      }),
    ),
    GetPage(name: auth, page: () => AuthPage()),
    GetPage(name: signinPassword, page: () => const SignInPasswordPage()),
    GetPage(
      name: signupPasswordCreate,
      page: () => const SignUpPasswordCreatePage(),
    ),
    GetPage(
      name: signupPasswordConfirm,
      page: () => const SignUpPasswordConfirmPage(),
    ),
    GetPage(name: signupInfo, page: () => const SignUpInfoPage()),
    GetPage(name: confirmEmail, page: () => const ConfirmEmailPage()),
    GetPage(name: forgotPassword, page: () => const ForgotPasswordPage()),

    // Protected Pages
    GetPage(
      name: home,
      page: () => const HomePage(),
      binding: BindingsBuilder(() {
        Get.put(HomeController());
      }),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: search,
      page: () => const SearchPage(),
      binding: BindingsBuilder(() {
        // Built eagerly (like HomeController) so onInit runs in the binding
        // phase, not during the page's first build.
        Get.put(AtomSearchController());
      }),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 260),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: atomCreate,
      page: () => const AtomCreatePage(),
      binding: BindingsBuilder(() {
        Get.lazyPut<AtomCreateController>(() => AtomCreateController());
      }),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: atomDetail,
      page: () => const AtomDetailsPage(),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: molecule,
      page: () => const MoleculePage(),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: settings,
      page: () => const SettingPage(),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: feedback,
      page: () => const FeedbackPage(),
      binding: BindingsBuilder(() {
        Get.lazyPut<FeedbackController>(() => FeedbackController());
      }),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: adminCategories,
      page: () => const AdminCategoriesPage(),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: payment,
      page: () => const PaymentPage(),
      binding: BindingsBuilder(() {
        Get.lazyPut<PaymentController>(() => PaymentController());
      }),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: purchaseHistory,
      page: () => const PurchaseHistoryPage(),
      binding: BindingsBuilder(() {
        Get.lazyPut<PurchaseHistoryController>(
          () => PurchaseHistoryController(),
        );
      }),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: checkout,
      page: () => const CheckoutWebViewPage(),
      binding: BindingsBuilder(() {
        Get.lazyPut<CheckoutController>(() => CheckoutController());
      }),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: mmpayCheckout,
      page: () => const MmpayCheckoutPage(),
      binding: BindingsBuilder(() {
        Get.lazyPut<MmpayCheckoutController>(() => MmpayCheckoutController());
      }),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: ai,
      page: () => const AiPage(),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: liveActivity,
      page: () => const LiveActivityPage(),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: profile,
      page: () => const ProfilePage(),
      binding: BindingsBuilder(() {
        Get.lazyPut<ProfileController>(() => ProfileController());
      }),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: notifications,
      page: () => const NotificationPage(),
      binding: BindingsBuilder(() {
        Get.lazyPut<NotificationController>(() => NotificationController());
      }),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: permissionOnboarding,
      page: () => const PermissionOnboardingPage(),
      binding: BindingsBuilder(() {
        Get.lazyPut<PermissionOnboardingController>(
          () => PermissionOnboardingController(),
        );
      }),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: welcomeIntro,
      page: () => const WelcomeIntroPage(),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: agenda,
      page: () => const AgendaPage(),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: recap,
      page: () => const RecapPage(),
      binding: BindingsBuilder(() {
        Get.lazyPut<RecapController>(() => RecapController());
      }),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: mediaPlaylist,
      page: () => const MediaPlaylistPage(),
      binding: BindingsBuilder(() {
        Get.lazyPut<MediaPlaylistController>(() => MediaPlaylistController());
      }),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: audioPlayer,
      page: () => const AudioPlayerPage(),
      binding: BindingsBuilder(() {
        Get.lazyPut<AudioPlayerController>(() => AudioPlayerController());
      }),
      middlewares: [GuardRoutes()],
    ),
    GetPage(
      name: videoPlayer,
      page: () => const VideoPlayerPage(),
      binding: BindingsBuilder(() {
        Get.lazyPut<VideoPlayerController>(() => VideoPlayerController());
      }),
      middlewares: [GuardRoutes()],
    ),
  ];
}
