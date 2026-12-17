// lib/locales/app_locales.dart

/// Centralized, namespaced translation keys matching rexone-web AppLocales.
/// Use with `'key'.tr` or `'key'.trParams({'email': ...})`.
class AppLocales {
  const AppLocales._();

  static const auth = _AuthLocales();
  static const common = _CommonLocales();
  static const setting = _SettingLocales();
  static const feedback = _FeedbackLocales();
  static const ai = _AiLocales();
  static const payment = _PaymentLocales();
  static const user = _UserLocales();
  static const notification = _NotificationLocales();
  static const update = _UpdateLocales();
  static const atom = _AtomLocales();
  static const calendar = _CalendarLocales();
  static const permission = _PermissionLocales();
  static const search = _SearchLocales();
  static const welcome = _WelcomeLocales();
  static const recording = _RecordingLocales();
  static const create = _CreateLocales();
  static const home = _HomeLocales();
  static const category = _CategoryLocales();
  static const molecule = _MoleculeLocales();
  static const audio = _AudioLocales();
  static const video = _VideoLocales();
  static const media = _MediaLocales();
  static const recap = _RecapLocales();
}

class _CategoryLocales {
  const _CategoryLocales();

  final title = 'category.title';
  final manage = 'category.manage';
  final manageSub = 'category.manageSub';
  final nameHint = 'category.nameHint';
  final nameExampleHint = 'category.nameExampleHint';
  final add = 'category.add';
  final empty = 'category.empty';
  final deleteTitle = 'category.deleteTitle';
  final deleteMessage = 'category.deleteMessage';
  final created = 'category.created';
  final deleted = 'category.deleted';
  final quickAdd = 'category.quickAdd';
  final createNew = 'category.createNew';
  final none = 'category.none';
  final selectTitle = 'category.selectTitle';
  final updated = 'category.updated';
  final rename = 'category.rename';
  final renameHint = 'category.renameHint';
}

class _MoleculeLocales {
  const _MoleculeLocales();

  final empty = 'molecule.empty';
  final emptySub = 'molecule.emptySub';
  final ask = 'molecule.ask';
  final atomsCount = 'molecule.atomsCount';
  final atomsCountOne = 'molecule.atomsCountOne';
  final assignSub = 'molecule.assignSub';
  final seeAll = 'molecule.seeAll';
  final inlineEmpty = 'molecule.inlineEmpty';
  final open = 'molecule.open';
  final collapse = 'molecule.collapse';
  final expand = 'molecule.expand';
  final loadFailed = 'molecule.loadFailed';
  final loadFailedSub = 'molecule.loadFailedSub';
}

class _RecordingLocales {
  const _RecordingLocales();
  final liveMeeting = 'recording.liveMeeting';
  final end = 'recording.end';
  final noteFieldHint = 'recording.noteFieldHint';
  final noteSeparateHint = 'recording.note_separate_hint';
  final transcriptPlaceholder = 'recording.transcriptPlaceholder';
  final badgeLive = 'recording.badgeLive';
  final badgeOff = 'recording.badgeOff';
  final transcriptOffline = 'recording.transcriptOffline';
  final transcriptMicNeeded = 'recording.transcriptMicNeeded';
  final transcriptOfflineRecording = 'recording.transcriptOfflineRecording';
  final transcriptUnavailable = 'recording.transcriptUnavailable';
  final captionsOff = 'recording.captions_off';
  final captionsEnableTitle = 'recording.captions_enable_title';
  final captionsEnableMessage = 'recording.captions_enable_message';
  final captionsEnableConfirm = 'recording.captions_enable_confirm';
  final captionsTurnOn = 'recording.captions_turn_on';
  final captionsReconnecting = 'recording.captions_reconnecting';
  final backgroundTip = 'recording.background_tip';

  final languageTitle = 'recording.language_title';
  final languageSub = 'recording.language_sub';
  final languageUploadTitle = 'recording.language_upload_title';
  final languageUploadSub = 'recording.language_upload_sub';

  final endTitle = 'recording.end_title';
  final endMessage = 'recording.end_message';
  final endConfirm = 'recording.end_confirm';
  final discardTitle = 'recording.discard_title';
  final discardMessage = 'recording.discard_message';
  final discardConfirm = 'recording.discard_confirm';
  final finishFailed = 'recording.finish_failed';
  final savedLocallySyncing = 'recording.saved_locally_syncing';
  final speakerLabel = 'recording.speaker_label';
  final statusRecording = 'recording.status_recording';
  final statusPaused = 'recording.status_paused';
}

class _WelcomeLocales {
  const _WelcomeLocales();

  final title = 'welcome.title';
  final subtitle = 'welcome.subtitle';
  final step1Title = 'welcome.step1_title';
  final step1Body = 'welcome.step1_body';
  final step2Title = 'welcome.step2_title';
  final step2Body = 'welcome.step2_body';
  final step3Title = 'welcome.step3_title';
  final step3Body = 'welcome.step3_body';
  final next = 'welcome.next';
  final skip = 'welcome.skip';
  final freeCreditsBadge = 'welcome.free_credits_badge';
  final ctaRecord = 'welcome.cta_record';
  final ctaNote = 'welcome.cta_note';
}

class _SearchLocales {
  const _SearchLocales();

  final placeholder = 'search.placeholder';
  final actionLabel = 'search.action_label';
  final emptyTitle = 'search.empty_title';
  final emptyMessage = 'search.empty_message';
  final workspaceEmptyTitle = 'search.workspace_empty_title';
  final workspaceEmptyMessage = 'search.workspace_empty_message';
  final clearSearch = 'search.clear_search';
  final showAll = 'search.show_all';
}

class _AuthLocales {
  const _AuthLocales();

  final shared = const _AuthSharedLocales();
  final initial = const _AuthInitialLocales();
  final signInPasscode = const _AuthSignInPasscodeLocales();
  final signUpPasscodeCreate = const _AuthSignUpPasscodeCreateLocales();
  final signUpPasscodeConfirm = const _AuthSignUpPasscodeConfirmLocales();
  final signUpInfo = const _AuthSignUpInfoLocales();
  final confirmEmail = const _AuthConfirmEmailLocales();
  final forgotPasscode = const _AuthForgotPasscodeLocales();
}

class _AuthSharedLocales {
  const _AuthSharedLocales();

  final emailLabel = 'auth.shared.email_label';
  final emailHint = 'auth.shared.email_placeholder';
  final continueButton = 'auth.shared.continue';
  final useDifferentEmail = 'auth.shared.use_different_email';
  final passcodeLength = 'auth.shared.validation.passcode_length';
  final sessionExpired = 'auth.shared.session_expired';
  final sessionReplaced = 'auth.shared.session_replaced';
}

class _AuthInitialLocales {
  const _AuthInitialLocales();

  final title = 'auth.initial.title';
  final subtitle = 'auth.initial.description';
  final continueWithGoogle = 'auth.initial.continue_with_google';
  final or = 'auth.initial.or';
  final emailHelper = 'auth.initial.email_helper';
  final invalidEmail = 'auth.initial.validation.invalid_email';
  final checking = 'auth.initial.actions.checking';
  final googleFailure = 'auth.initial.errors.google_signin_failed';
  final googleTooManyAttempts = 'auth.initial.errors.google_too_many_attempts';
  final connectionFailed = 'auth.initial.errors.connection_failed';
  final goBack = 'auth.initial.actions.go_back';
}

class _AuthSignInPasscodeLocales {
  const _AuthSignInPasscodeLocales();

  final title = 'auth.signin_passcode.title';
  final heading = 'auth.signin_passcode.prompt';
  final subtitle = 'auth.signin_passcode.description';
  final passcodeLabel = 'auth.signin_passcode.field.label';
  final signingIn = 'auth.signin_passcode.actions.signing_in';
  final forgotPasscodeLink = 'auth.signin_passcode.links.forgot_passcode';
  final passcode6Digits = 'auth.signin_passcode.validation.passcode_6_digits';
  final attemptsRemaining = 'auth.signin_passcode.helper.attempts_remaining';
  final cooldownMessage = 'auth.signin_passcode.errors.too_many_attempts';
  final tryAgainIn = 'auth.signin_passcode.actions.try_again_in';
  final signInFailed = 'auth.signin_passcode.errors.signin_failed';
}

class _AuthSignUpPasscodeCreateLocales {
  const _AuthSignUpPasscodeCreateLocales();

  final title = 'auth.signup_passcode_create.title.signup';
  final heading = 'auth.signup_passcode_create.prompt.signup';
  final subtitle = 'auth.signup_passcode_create.description.signup';
  final googleHeading = 'auth.signup_passcode_create.google.heading';
  final googleSubtitle = 'auth.signup_passcode_create.google.subtitle';
  final instruction = 'auth.signup_passcode_create.instruction';
}

class _AuthSignUpPasscodeConfirmLocales {
  const _AuthSignUpPasscodeConfirmLocales();

  final title = 'auth.signup_passcode_confirm.title.signup';
  final heading = 'auth.signup_passcode_confirm.prompt.signup';
  final fieldLabel = 'auth.signup_passcode_confirm.field.label';
  final subtitle = 'auth.signup_passcode_confirm.description.signup';
  final confirm = 'auth.signup_passcode_confirm.actions.confirm';
  final changePasscode = 'auth.signup_passcode_confirm.actions.change_passcode';
  final passcodesMismatch =
      'auth.signup_passcode_confirm.validation.passcodes_mismatch';
  final sendingCode = 'auth.signup_passcode_confirm.actions.sending_code';
}

class _AuthSignUpInfoLocales {
  const _AuthSignUpInfoLocales();

  final title = 'auth.signup_info.title';
  final heading = 'auth.signup_info.prompt';
  final fullNameLabel = 'auth.signup_info.full_name.label';
  final fullNameHint = 'auth.signup_info.full_name.placeholder';
  final usernameLabel = 'auth.signup_info.username.label';
  final usernameHint = 'auth.signup_info.username.placeholder';
  final createAccountButton = 'auth.signup_info.actions.create_account';
  final creatingAccount = 'auth.signup_info.actions.creating_account';
  final enterFullName = 'auth.signup_info.validation.full_name_required';
  final fullNameMaxLength = 'auth.signup_info.validation.full_name_max_length';
  final fullNameForbiddenChars =
      'auth.signup_info.validation.full_name_forbidden';
  final usernameMinLength = 'auth.signup_info.validation.username_length';
  final usernameMaxLength = 'auth.signup_info.validation.username_max_length';
  final usernameCharset = 'auth.signup_info.validation.username_format';
  final registrationFailed = 'auth.signup_info.errors.registration_failed';
}

class _AuthConfirmEmailLocales {
  const _AuthConfirmEmailLocales();

  final title = 'auth.confirm_email.title';
  final heading = 'auth.confirm_email.prompt';
  final subtitle = 'auth.confirm_email.sent_to';
  final confirmCodeButton = 'auth.confirm_email.actions.verify_email';
  final verifying = 'auth.confirm_email.actions.verifying';
  final resendCode = 'auth.confirm_email.actions.resend';
  final resendCodeIn = 'auth.confirm_email.actions.resend_in';
  final enter6DigitCode = 'auth.confirm_email.validation.enter_6_digit_code';
  final verificationFailed = 'auth.confirm_email.errors.verification_failed';
  final sendCodeFailed = 'auth.confirm_email.errors.send_code_failed';
}

class _AuthForgotPasscodeLocales {
  const _AuthForgotPasscodeLocales();

  final title = 'auth.forgot_passcode.title';
  final subtitle = 'auth.forgot_passcode.description';
  final sendResetLink = 'auth.forgot_passcode.actions.send_reset_link';
  final sending = 'auth.forgot_passcode.actions.sending';
  final backToSignIn = 'auth.forgot_passcode.links.back_to_signin';
  final resendLinkIn = 'auth.forgot_passcode.actions.resend_in';
  final resetFailed = 'auth.forgot_passcode.errors.reset_failed';
}

class _CommonLocales {
  const _CommonLocales();

  final home = 'common.home';
  final welcomeHome = 'common.welcome_home';
  final loading = 'common.loading';
  final ok = 'common.ok';
  final search = 'common.search';
  final somethingWentWrong = 'common.something_went_wrong';
  final noRecordsFound = 'common.no_records_found';
  final sourceNote = 'common.source_note';
  final sourceUpload = 'common.source_upload';
  final sourceShare = 'common.source_share';
  final sourceMeeting = 'common.source_meeting';
  final sourceUrl = 'common.source_url';
  final signOut = 'common.sign_out';
  final goBack = 'common.go_back';
  final submit = 'common.submit';
  final save = 'common.save';
  final cancel = 'common.cancel';
  final close = 'common.close';
  final rename = 'common.rename';
  final delete = 'common.delete';
  final confirm = 'common.confirm';
  final error = 'common.error';
  final success = 'common.success';
  final warning = 'common.warning';
  final info = 'common.info';
  final exit = 'common.exit';
  final exitTitle = 'common.exit_title';
  final exitConfirm = 'common.exit_confirm';
  final connectionLost = 'common.connection_lost';
  final connectionRestored = 'common.connection_restored';
  final noInternet = 'common.no_internet';
  final offlineFeatureAlert = 'common.offline_feature_alert';
  final noFilePath = 'common.no_file_path';
  final connectionInterrupted = 'common.connection_interrupted';
  final vpnHint = 'common.vpn_hint';
  final startingUp = 'common.starting_up';
}

class _SettingLocales {
  const _SettingLocales();

  final settings = 'settings.title';
  final preferences = 'settings.preferences';
  final workspace = 'settings.workspace';
  final theme = 'settings.theme';
  final themeDark = 'settings.theme_dark';
  final themeLight = 'settings.theme_light';
  final language = 'settings.language';
  final integrations = 'settings.integrations';
  final account = 'settings.account';
  final logoutConfirmation = 'settings.logout_confirmation';
  final appInfo = 'settings.app_info';
  final confirmDelete = 'settings.confirm_delete';
  final confirmClear = 'settings.confirm_clear';
  final clearHistoryTitle = 'settings.clear_history_title';
  final clearHistoryConfirmMsg = 'settings.clear_history_confirm_msg';
  final deleteRoomTitle = 'settings.delete_room_title';
  final deleteRoomConfirmMsg = 'settings.delete_room_confirm_msg';
  final cancelSubTitle = 'settings.cancel_sub_title';
  final cancelSubConfirmMsg = 'settings.cancel_sub_confirm_msg';
}

class _FeedbackLocales {
  const _FeedbackLocales();

  final title = 'feedback.title';
  final description = 'feedback.description';
  final rateExperience = 'feedback.rate_experience';
  final tellUsMore = 'feedback.tell_us_more';
  final placeholder = 'feedback.placeholder';
  final submit = 'feedback.submit';
  final submitting = 'feedback.submitting';
  final successMessage = 'feedback.success_message';
  final emptyWarning = 'feedback.empty_warning';
  final submitFailed = 'feedback.submit_failed';
  final ratingNeedsWork = 'feedback.rating_needs_work';
  final ratingCouldBeBetter = 'feedback.rating_could_be_better';
  final ratingNeutral = 'feedback.rating_neutral';
  final ratingGood = 'feedback.rating_good';
  final ratingExceptional = 'feedback.rating_exceptional';
  final ratingLow = 'feedback.rating_low';
  final ratingHigh = 'feedback.rating_high';
}

class _AiLocales {
  const _AiLocales();
  final filterAll = 'ai.filterAll';
  final sourcePhotoSub = 'ai.sourcePhotoSub';
  final sourceFilesSub = 'ai.sourceFilesSub';
  final attachedFile = 'ai.attachedFile';
  final filePickerFailed = 'ai.filePickerFailed';
  final chooseContext = 'ai.chooseContext';
  final chooseContextSub = 'ai.chooseContextSub';
  final noAtomsHere = 'ai.noAtomsHere';
  final noAtomsHereSub = 'ai.noAtomsHereSub';
  final chooseMolecule = 'ai.chooseMolecule';
  final chooseMoleculeSub = 'ai.chooseMoleculeSub';
  final noMoleculesHere = 'ai.noMoleculesHere';
  final usingMoleculeAsContext = 'ai.usingMoleculeAsContext';
  final sourceMoleculeSub = 'ai.sourceMoleculeSub';
  final workWithAnswer = 'ai.workWithAnswer';
  final runActionHint = 'ai.runActionHint';
  final detailsTab = 'ai.detailsTab';
  final overview = 'ai.overview';
  final contextCards = 'ai.contextCards';
  final attachments = 'ai.attachments';
  final processingPanelSub = 'ai.processingPanelSub';
  final outputsReadySub = 'ai.outputsReadySub';
  final processingPreview = 'ai.processingPreview';
  final readyOpenDetails = 'ai.readyOpenDetails';
  final needsRetry = 'ai.needsRetry';
  final meetingNoteHint = 'ai.meetingNoteHint';
  final processingMeeting = 'ai.processingMeeting';
  final processingMeetingSub = 'ai.processingMeetingSub';
  final meetingReady = 'ai.meetingReady';
  final meetingReadySub = 'ai.meetingReadySub';
  final recordingPausedTitle = 'ai.recordingPausedTitle';
  final recordingPausedSub = 'ai.recordingPausedSub';
  final askTitle = 'ai.askTitle';
  final askNamed = 'ai.askNamed';
  final askSubtitle = 'ai.askSubtitle';
  final resultSummary = 'ai.resultSummary';
  final resultDecisions = 'ai.resultDecisions';
  final resultTasks = 'ai.resultTasks';
  final actionSummarySub = 'ai.actionSummarySub';
  final actionDecisionsSub = 'ai.actionDecisionsSub';
  final actionFusion = 'ai.actionFusion';
  final actionFusionSub = 'ai.actionFusionSub';
  final actionTasks = 'ai.actionTasks';
  final actionTasksSub = 'ai.actionTasksSub';
  final actionReport = 'ai.actionReport';
  final actionReportSub = 'ai.actionReportSub';
  final noTranscript = 'ai.noTranscript';
  final noTranscriptSub = 'ai.noTranscriptSub';
  final today = 'ai.today';
  final source = 'ai.source';
  final participants = 'ai.participants';
  final askAboutThisAtom = 'ai.askAboutThisAtom';
  final askAboutThisAtomSub = 'ai.askAboutThisAtomSub';
  final askAboutPerson = 'ai.ask_about_person';
  final askNeuronSub = 'ai.askNeuronSub';
  final noAssets = 'ai.noAssets';
  final noAssetsSub = 'ai.noAssetsSub';
  final addMoreFiles = 'ai.addMoreFiles';
  final addMoreFilesSub1 = 'ai.addMoreFilesSub1';
  final addMoreFilesSub2 = 'ai.addMoreFilesSub2';
  final generatingOutputs = 'ai.generatingOutputs';
  final outputsReady = 'ai.outputsReady';
  final actionItems = 'ai.actionItems';
  final attachAsContext = 'ai.attachAsContext';

  final title = 'ai.title';
  final rooms = 'ai.rooms';
  final newChat = 'ai.new_chat';
  final newChatInSpace = 'ai.new_chat_in_space';
  final defaultGreeting = 'ai.default_greeting';
  final messagesCount = 'ai.messages_count';
  final listen = 'ai.listen';
  final thinking = 'ai.thinking';
  final cancelListening = 'ai.cancel_listening';
  final typeMessage = 'ai.type_message';
  final send = 'ai.send';
  final composerHint = 'ai.composerHint';
  final retry = 'ai.retry';
  final searchAtomsHint = 'ai.searchAtomsHint';
  final attachSheetTitle = 'ai.attachSheetTitle';
  final sourceAtomSub = 'ai.sourceAtomSub';
  final usingAsContext = 'ai.usingAsContext';
  final selected = 'ai.selected';
  final processing = 'ai.processing';
  final clearHistory = 'ai.clear_history';

  // Voice / microphone
  final micPermissionTitle = 'ai.mic_permission_title';
  final micPermissionMessage = 'ai.mic_permission_message';
  final openSettings = 'ai.open_settings';

  // Ask composer source cards
  final askSourcePhoto = 'ai.ask_source_photo';
  final askSourceFiles = 'ai.ask_source_files';
  final askSourceAtom = 'ai.ask_source_atom';
  final askSourceMolecule = 'ai.ask_source_molecule';

  // AI chat
  final aiSendMessageFailed = 'ai.ai_send_message_failed';
  final aiResponseFailed = 'ai.ai_response_failed';
  final aiHistoryCleared = 'ai.ai_history_cleared';
  final aiClearHistoryFailed = 'ai.ai_clear_history_failed';
  final aiStartRecordingFailed = 'ai.ai_start_recording_failed';
  final aiTranscriptionFailed = 'ai.ai_transcription_failed';
  final aiTtsFailed = 'ai.ai_tts_failed';
  final aiTtsEmpty = 'ai.ai_tts_empty';
  final keyPoints = 'ai.key_points';
  final risks = 'ai.risks';
  final addPromptFirst = 'ai.add_prompt_first';
  final runFailed = 'ai.run_failed';
  final recordingSaved = 'ai.recording_saved';
  final voiceCommandListening = 'ai.voice_command_listening';
  final voiceCommandUnderstanding = 'ai.voice_command_understanding';
  final voiceCommandHint = 'ai.voice_command_hint';
  final voiceMaxDurationReached = 'ai.voice_max_duration_reached';
  final voiceAppendHint = 'ai.voice_append_hint';
  final filterMeetings = 'ai.filter_meetings';
  final filterLinks = 'ai.filter_links';
  final filterNotes = 'ai.filter_notes';
  final seedQuestion = 'ai.seed_question';
  final stillWorking = 'ai.still_working';
  final noStructuredResult = 'ai.no_structured_result';
  final unlockBadge = 'ai.unlock_badge';
  final unlockTitle = 'ai.unlock_title';
  final unlockSub = 'ai.unlock_sub';
  final unlockNeuronTitle = 'ai.unlock_neuron_title';
  final unlockNeuronSub = 'ai.unlock_neuron_sub';
  final slashPresetsTitle = 'ai.slash_presets_title';
  final slashPresetsHint = 'ai.slash_presets_hint';
  final focusNeuronSub = 'ai.focus_neuron_sub';
  final globalAskSub = 'ai.global_ask_sub';
  final askAboutAtomHint = 'ai.ask_about_atom_hint';
  final chipWhatMissed = 'ai.chip_what_missed';
  final chipDecisions = 'ai.chip_decisions';
  final chipRisksNext = 'ai.chip_risks_next';
  final recapPersonPrompt = 'ai.recap_person_prompt';
  final spacesAndChats = 'ai.spaces_and_chats';
  final generalAllSpaces = 'ai.general_all_spaces';
  final generalSpaceName = 'ai.general_space_name';
  final searchChatsSpaces = 'ai.search_chats_spaces';
  final loadMoreChats = 'ai.load_more_chats';
  final newSpace = 'ai.new_space';
  final moveToSpace = 'ai.move_to_space';
  final noChatsInSpace = 'ai.no_chats_in_space';
  final spaceNameHint = 'ai.space_name_hint';
  final spacesCount = 'ai.spaces_count';
  final chatsCount = 'ai.chats_count';
  final renameChatHint = 'ai.rename_chat_hint';
}

class _PaymentLocales {
  const _PaymentLocales();
  final plansPricing = 'payment.plansPricing';
  final choosePlan = 'payment.choosePlan';
  final choosePlanSub = 'payment.choosePlanSub';
  final noProducts = 'payment.noProducts';
  final orderHistory = 'payment.orderHistory';
  final claimed = 'payment.claimed';
  final expiring = 'payment.expiring';
  final ended = 'payment.ended';
  final claimNow = 'payment.claimNow';
  final renewsOn = 'payment.renewsOn';
  final accessUntil = 'payment.accessUntil';
  final subscribeAgain = 'payment.subscribeAgain';
  final buyAgain = 'payment.buyAgain';
  final purchasedOnce = 'payment.purchasedOnce';
  final purchasedTimes = 'payment.purchasedTimes';
  final buyNow = 'payment.buyNow';
  final paymentLabel = 'payment.paymentLabel';
  final paid = 'payment.paid';
  final checkout = 'payment.checkout';

  final title = 'payment.title';
  final subscriptions = 'payment.subscriptions';
  final purchases = 'payment.purchases';
  final noPurchases = 'payment.no_purchases';
  final upgradePlan = 'payment.upgrade_plan';
  final active = 'payment.active';
  final activePlanEnabled = 'payment.active_plan_enabled';
  final canceled = 'payment.canceled';
  final cancelSubscription = 'payment.cancel_subscription';
  final resumeSubscription = 'payment.resume_subscription';
  final subscribeNow = 'payment.subscribe_now';
  final successTitle = 'payment.success_title';
  final successDesc = 'payment.success_desc';
  final cancelTitle = 'payment.cancel_title';
  final cancelDesc = 'payment.cancel_desc';
  final promoCode = 'payment.promo_code';
  final promoCodeHint = 'payment.promo_code_hint';
  final apply = 'payment.apply';
  final remove = 'payment.remove';
  final couponApplied = 'payment.coupon_applied';
  final discount = 'payment.discount';
  final totalDue = 'payment.total_due';
  final claimFreeAccess = 'payment.claim_free_access';
  final proceedToCheckout = 'payment.proceed_to_checkout';
  final free = 'payment.free';
  final orderSummary = 'payment.order_summary';
  final discountApplied = 'payment.discount_applied';
  final accessGranted = 'payment.access_granted';
  final invalidCheckout = 'payment.invalid_checkout';
  final checkoutFailed = 'payment.checkout_failed';
  final cancelFailed = 'payment.cancel_failed';
  final resumeFailed = 'payment.resume_failed';
  final couponValidationFailed = 'payment.coupon_validation_failed';
  final retryCheckout = 'payment.retry_checkout';
  final openInBrowser = 'payment.open_in_browser';

  // ===== MyanMyanPay (MMQR) checkout =====
  final mmpayTitle = 'payment.mmpay_title';
  final mmpayScanHint = 'payment.mmpay_scan_hint';
  final mmpayExpiresIn = 'payment.mmpay_expires_in';
  final mmpayWaiting = 'payment.mmpay_waiting';
  final mmpayExpired = 'payment.mmpay_expired';
  final mmpayFailed = 'payment.mmpay_failed';
  final mmpayGetNewQr = 'payment.mmpay_get_new_qr';
  final mmpayDownload = 'payment.mmpay_download';
  final mmpayPoweredBy = 'payment.mmpay_powered_by';
  final mmpayOrderRef = 'payment.mmpay_order_ref';
  final mmpayPaid = 'payment.mmpay_paid';
  final mmpaySaved = 'payment.mmpay_saved';
  final mmpaySaveFailed = 'payment.mmpay_save_failed';

  // ===== Checkout currency & supported apps =====
  final payIn = 'payment.pay_in';
  final payWithStore = 'payment.pay_with_store';
  final enterCouponCode = 'payment.enter_coupon_code';
  final couponMinLength = 'payment.coupon_min_length';
  final endOfPeriod = 'payment.end_of_period';
  final statusPending = 'payment.status_pending';
  final statusFailed = 'payment.status_failed';
  final explorePlans = 'payment.explore_plans';
  final noPurchasesSub = 'payment.no_purchases_sub';
  final noProductsSub = 'payment.no_products_sub';
  final refreshPlans = 'payment.refresh_plans';
  final usdComingSoon = 'payment.usd_coming_soon';
  final supportedApps = 'payment.supported_apps';
  final creditsLeft = 'payment.credits_left';
  final creditsIncluded = 'payment.credits_included';
  final creditsIncludedRecurring = 'payment.credits_included_recurring';
  final estimatedMeetings = 'payment.estimated_meetings';
  final savePercent = 'payment.save_percent';
  final manageAppStoreRenewal = 'payment.manage_app_store_renewal';
  final manageGooglePlayRenewal = 'payment.manage_google_play_renewal';
  final activeStatusBanner = 'payment.active_status_banner';

  final allPlans = 'payment.all_plans';
  final oneTime = 'payment.one_time';
  final searchHint = 'payment.search_hint';
  final iap = const _PaymentIapLocales();
}

class _PaymentIapLocales {
  const _PaymentIapLocales();

  final failed = 'payment.iap.failed';
  final verifySuccess = 'payment.iap.verify_success';
  final verifyFailed = 'payment.iap.verify_failed';
  final disabled = 'payment.iap.disabled';
  final storeUnavailable = 'payment.iap.store_unavailable';
  final productNotFound = 'payment.iap.product_not_found';
  final initiateFailed = 'payment.iap.initiate_failed';
  final restoringPurchases = 'payment.iap.restoring_purchases';
  final restoreFailed = 'payment.iap.restore_failed';
  final serviceUnavailable = 'payment.iap.service_unavailable';
}

class _UserLocales {
  const _UserLocales();

  final profile = 'user.profile';
  final changeAvatar = 'user.change_avatar';
  final avatarHint = 'user.avatar_hint';
  final selectImage = 'user.select_image';
  final uploadAvatar = 'user.upload_avatar';
  final takePhoto = 'user.take_photo';
  final chooseFromGallery = 'user.choose_from_gallery';
  final cameraPermissionTitle = 'user.camera_permission_title';
  final cameraPermissionMessage = 'user.camera_permission_message';
  final photosPermissionTitle = 'user.photos_permission_title';
  final photosPermissionMessage = 'user.photos_permission_message';
  final uploadAvatarFailed = 'user.upload_avatar_failed';
  final updateSuccess = 'user.update_success';
  final updateFailed = 'user.update_failed';
  final accountInfo = 'user.account_info';
  final roles = 'user.roles';
  final permissions = 'user.permissions';
  final deleteAccount = 'user.delete_account';
  final deleteConfirmTitle = 'user.delete_confirm_title';
  final deleteConfirmMessage = 'user.delete_confirm_message';
  final deleteSuccess = 'user.delete_success';
  final deleteFailed = 'user.delete_failed';
}

class _UpdateLocales {
  const _UpdateLocales();

  final title = 'update.title';
  final message = 'update.message';
  final prompt = 'update.prompt';
  final update = 'update.update';
  final later = 'update.later';
}

class _NotificationLocales {
  const _NotificationLocales();

  final title = 'notification.title';
  final all = 'notification.all';
  final unread = 'notification.unread';
  final read = 'notification.read';
  final emptyAllTitle = 'notification.empty_all_title';
  final emptyAllSub = 'notification.empty_all_sub';
  final emptyUnreadTitle = 'notification.empty_unread_title';
  final emptyUnreadSub = 'notification.empty_unread_sub';
  final emptyReadTitle = 'notification.empty_read_title';
  final emptyReadSub = 'notification.empty_read_sub';
  final markAllAsRead = 'notification.mark_all_as_read';
  final markAsRead = 'notification.mark_as_read';
  final empty = 'notification.empty';
  final loadMore = 'notification.load_more';
  final deleted = 'notification.deleted';
  final deleteTitle = 'notification.delete_title';
  final deleteConfirm = 'notification.delete_confirm';
  final failedToLoad = 'notification.failed_to_load';
  final viewAll = 'notification.view_all';
  final today = 'notification.today';
  final yesterday = 'notification.yesterday';
  final webOnlyTitle = 'notification.web_only_title';
  final webOnlyMessage = 'notification.web_only_message';
  final webOnlyConfirm = 'notification.web_only_confirm';
  final externalTitle = 'notification.external_title';
  final externalMessage = 'notification.external_message';
  final externalConfirm = 'notification.external_confirm';
  final openLink = 'notification.open_link';
  final readMore = 'notification.read_more';
  final timeJustNow = 'notification.time_just_now';
  final timeMinutesAgo = 'notification.time_minutes_ago';
  final timeHoursAgo = 'notification.time_hours_ago';
  final timeDaysAgo = 'notification.time_days_ago';
}

class _AtomLocales {
  const _AtomLocales();
  final renameSpeakerTitle = 'atom.renameSpeakerTitle';
  final renameSpeakerHint = 'atom.renameSpeakerHint';
  final suggestedSpeakers = 'atom.suggestedSpeakers';
  final renameAllTurns = 'atom.renameAllTurns';
  final speakerRenamed = 'atom.speakerRenamed';
  final meLabel = 'atom.meLabel';
  final thatsMe = 'atom.thatsMe';
  final emailOptional = 'atom.emailOptional';
  final emailOptionalHint = 'atom.emailOptionalHint';
  final linkedEmailChangeHint = 'atom.linkedEmailChangeHint';
  final voiceMatched = 'atom.voiceMatched';
  final atomicUserBadge = 'atom.atomicUserBadge';
  final searchTranscript = 'atom.searchTranscript';
  final inPlanner = 'atom.inPlanner';
  final addFilesHint = 'atom.addFilesHint';
  final attachmentLimitHint = 'atom.attachment_limit_hint';
  final videoNotSupported = 'atom.video_not_supported';
  final fileTooLarge = 'atom.file_too_large';
  final nothingHere = 'atom.nothingHere';
  final pullToRetry = 'atom.pullToRetry';
  final setMeetingDate = 'atom.setMeetingDate';
  final setCategory = 'atom.setCategory';
  final addFiles = 'atom.addFiles';
  final addFromPhotos = 'atom.addFromPhotos';
  final addFromPhotosSub = 'atom.addFromPhotosSub';
  final addFromFiles = 'atom.addFromFiles';
  final addFromFilesSub = 'atom.addFromFilesSub';
  final name = 'atom.name';

  final title = 'atom.title';
  final summary = 'atom.summary';
  final transcript = 'atom.transcript';
  final note = 'atom.note';
  final assets = 'atom.assets';
  final noSummary = 'atom.no_summary';
  final noTranscript = 'atom.no_transcript';
  final noNote = 'atom.no_note';
  final noNoteSub = 'atom.no_note_sub';
  final notePlaceholder = 'atom.note_placeholder';
  final addNote = 'atom.add_note';
  final editNote = 'atom.edit_note';
  final smartNotes = 'atom.smart_notes';
  final smartNotesAuto = 'atom.smart_notes_auto';
  final yourNotes = 'atom.your_notes';
  final smartNotesHint = 'atom.smart_notes_hint';
  final smartNotesEditHint = 'atom.smart_notes_edit_hint';
  final smartNotesGenerating = 'atom.smart_notes_generating';
  final smartNotesCopied = 'atom.smart_notes_copied';
  final noteSaved = 'atom.note_saved';
  final noteSaveFailed = 'atom.note_save_failed';
  final noAssets = 'atom.no_assets';
  final loadFailed = 'atom.load_failed';
  final retry = 'atom.retry';
  final copiedToClipboard = 'atom.copied_to_clipboard';
  final copy = 'atom.copy';
  final processingTitle = 'atom.processing_title';
  final processingSub = 'atom.processing_sub';
  final processingStagePreparing = 'atom.processing_stage_preparing';
  final processingStageTranscribing = 'atom.processing_stage_transcribing';
  final processingStageSummarizing = 'atom.processing_stage_summarizing';
  final processingEtaMins = 'atom.processing_eta_mins';
  final processingEtaSoon = 'atom.processing_eta_soon';
  final processingSafeToLeave = 'atom.processing_safe_to_leave';
  final failedTitle = 'atom.failed_title';
  final failedSub = 'atom.failed_sub';
  final failedCreditsTitle = 'atom.failed_credits_title';
  final failedCreditsSub = 'atom.failed_credits_sub';
  final getCredits = 'atom.get_credits';

  // Delete flow
  final deleteAtom = 'atom.delete_atom';
  final deleteTitle = 'atom.delete_title';
  final deleteConfirmMsg = 'atom.delete_confirm_msg';
  final deleted = 'atom.deleted';
  final deleteFailed = 'atom.delete_failed';
  final renamed = 'atom.renamed';
  final renameFailed = 'atom.rename_failed';
  final moleculeUpdateFailed = 'atom.molecule_update_failed';
  final playFailed = 'atom.play_failed';
  final attachFailed = 'atom.attach_failed';
  final speakersCount = 'atom.speakers_count';
  final speakersCountOne = 'atom.speakers_count_one';
  final identifyingSpeakers = 'atom.identifying_speakers';
  final identifyingSpeakersSub = 'atom.identifying_speakers_sub';
  final retrySummary = 'atom.retry_summary';
  final actionItemsTitle = 'atom.action_items_title';
  final proposedRemindersTitle = 'atom.proposed_reminders_title';
  final proposedRemindersHint = 'atom.proposed_reminders_hint';
  final confirmReminders = 'atom.confirm_reminders';
  final acceptAllReminders = 'atom.accept_all_reminders';
  final dismissAllReminders = 'atom.dismiss_all_reminders';
  final remindersConfirmed = 'atom.reminders_confirmed';
  final remindersDismissed = 'atom.reminders_dismissed';
  final editReminderTitle = 'atom.edit_reminder_title';
  final reminderTitleLabel = 'atom.reminder_title_label';
  final reminderTimeLabel = 'atom.reminder_time_label';
  final dismissReminder = 'atom.dismiss_reminder';
  final draftFollowUp = 'atom.draft_follow_up';
  final followUpSubject = 'atom.follow_up_subject';
  final followUpBody = 'atom.follow_up_body';
  final copyMessage = 'atom.copy_message';
  final followUpCopied = 'atom.follow_up_copied';
  final shareNotes = 'atom.share_notes';
  final copyCleanNotes = 'atom.copy_clean_notes';
  final cleanNotesCopied = 'atom.clean_notes_copied';
  final shareLinkTitle = 'atom.share_link_title';
  final shareLinkSub = 'atom.share_link_sub';
  final enableShareLink = 'atom.enable_share_link';
  final copyShareLink = 'atom.copy_share_link';
  final shareLinkCopied = 'atom.share_link_copied';
  final openShareLink = 'atom.open_share_link';
  final revokeShareLink = 'atom.revoke_share_link';
  final shareEnabled = 'atom.share_enabled';
  final shareRevoked = 'atom.share_revoked';
  final shareMessage = 'atom.share_message';
  final revokeShareConfirmTitle = 'atom.revoke_share_confirm_title';
  final revokeShareConfirmMsg = 'atom.revoke_share_confirm_msg';
  final shareAction = 'atom.share_action';
  final followUpAction = 'atom.follow_up_action';
}

class _CalendarLocales {
  const _CalendarLocales();
  final pageHeader = 'calendar.pageHeader';
  final headerSub = 'calendar.headerSub';
  final metricVisible = 'calendar.metricVisible';
  final metricRange = 'calendar.metricRange';
  final metricDay = 'calendar.metricDay';
  final openLiveView = 'calendar.openLiveView';
  final rangeDay = 'calendar.rangeDay';
  final rangeWeek = 'calendar.rangeWeek';
  final rangeMonth = 'calendar.rangeMonth';
  final dayMon = 'calendar.dayMon';
  final dayTue = 'calendar.dayTue';
  final dayWed = 'calendar.dayWed';
  final dayThu = 'calendar.dayThu';
  final dayFri = 'calendar.dayFri';
  final daySat = 'calendar.daySat';
  final daySun = 'calendar.daySun';
  final monthSchedule = 'calendar.monthSchedule';
  final scheduleFor = 'calendar.scheduleFor';

  final title = 'calendar.title';
  final scheduleLoadFailed = 'calendar.schedule_load_failed';
  final noEvents = 'calendar.no_events';
  final scheduled = 'calendar.scheduled';

  // Device-calendar sync workflow
  final addedToCalendar = 'calendar.added_to_calendar';
  final removedFromCalendar = 'calendar.removed_from_calendar';
  final syncFailed = 'calendar.sync_failed';
  final noWritableCalendar = 'calendar.no_writable_calendar';
  final saveInCalendarApp = 'calendar.save_in_calendar_app';
  final updateDateTime = 'calendar.update_date_time';
  final changeCalendar = 'calendar.change_calendar';
  final removeFromCalendar = 'calendar.remove_from_calendar';
  final openCalendarApp = 'calendar.open_calendar_app';
  final appTitle = 'calendar.appTitle';
  final connected = 'calendar.connected';
  final connectedSub = 'calendar.connectedSub';
  final finishInBrowser = 'calendar.finishInBrowser';
  final disconnect = 'calendar.disconnect';
  final disconnected = 'calendar.disconnected';
  final alertsTitle = 'calendar.alertsTitle';
  final alertsSub = 'calendar.alertsSub';
  final alertsLead = 'calendar.alertsLead';
  final leadMinutes = 'calendar.leadMinutes';
  final chooseCalendar = 'calendar.choose_calendar';
  final clearDate = 'calendar.clear_date';
  final dateSaved = 'calendar.date_saved';
  final dateCleared = 'calendar.date_cleared';

  // Google Calendar connect + meeting reminders
  final connectTitle = 'calendar.connect_title';
  final connectSubtitle = 'calendar.connect_subtitle';
  final connectMessage = 'calendar.connect_message';
  final connectAction = 'calendar.connect_action';
  final notNow = 'calendar.not_now';
  final storeOpened = 'calendar.store_opened';
  final appOpened = 'calendar.app_opened';
  final connectDone = 'calendar.connect_done';
  final permissionDenied = 'calendar.permission_denied';
  final connectFailed = 'calendar.connect_failed';
  final reminderTitle = 'calendar.reminder_title';
  final reminderBody = 'calendar.reminder_body';
  final channelName = 'calendar.channel_name';
  final channelDescription = 'calendar.channel_description';
  final nextMeetingEventTitle = 'calendar.next_meeting_event_title';
  final nextMeetingEventDescription = 'calendar.next_meeting_event_description';
  final nextMeetingAdded = 'calendar.next_meeting_added';
  final nextMeetingConnectMessage = 'calendar.next_meeting_connect_message';
  final manageCalendars = 'calendar.manage_calendars';
  final chooseCalendarsTitle = 'calendar.choose_calendars_title';
  final chooseCalendarsSubtitle = 'calendar.choose_calendars_subtitle';
  final settingsSubtitle = 'calendar.settings_subtitle';
  final syncedCalendarsSection = 'calendar.synced_calendars_section';
  final syncedCount = 'calendar.synced_count';
  final syncedSingle = 'calendar.synced_single';
  final noCalendarsFound = 'calendar.no_calendars_found';
  final selectAtLeastOne = 'calendar.select_at_least_one';
  final readOnlyLabel = 'calendar.read_only_label';
  final saveCalendars = 'calendar.save_calendars';
  final connectSelected = 'calendar.connect_selected';
  final reconnect = 'calendar.reconnect';
  final deviceAccountFallback = 'calendar.device_account_fallback';
}

class _PermissionLocales {
  const _PermissionLocales();

  final title = 'permission.title';
  final subtitle = 'permission.subtitle';
  final grantAll = 'permission.grant_all';
  final done = 'permission.done';
  final notificationTitle = 'permission.notification_title';
  final notificationMessage = 'permission.notification_message';
  final notificationEnable = 'permission.notification_enable';
  final notificationSettingsMessage = 'permission.notification_settings_message';
  final onboardMicSub = 'permission.onboard_mic_sub';
  final onboardCameraSub = 'permission.onboard_camera_sub';
  final onboardPhotosSub = 'permission.onboard_photos_sub';
}

class _CreateLocales {
  const _CreateLocales();
  final title = 'create.title';
  final heading = 'create.heading';
  final headingSub = 'create.headingSub';
  final import = 'create.import';
  final openAsk = 'create.openAsk';
  final uploading = 'create.uploading';
  final uploadQueuedNamed = 'create.uploadQueuedNamed';
  final uploadsInProgress = 'create.uploadsInProgress';
  final captureLive = 'create.captureLive';
  final captureLiveSub = 'create.captureLiveSub';
  final sharedPayload = 'create.sharedPayload';
  final readyToImport = 'create.readyToImport';
  final uploadFile = 'create.uploadFile';
  final uploadFileSub = 'create.uploadFileSub';
  final noteTitle = 'create.noteTitle';
  final noteSub = 'create.noteSub';
  final shareTitle = 'create.shareTitle';
  final shareSub = 'create.shareSub';
  final sharedItem = 'create.sharedItem';
  final noteDraft = 'create.noteDraft';
  final nextSteps = 'create.nextSteps';
  final generateSummary = 'create.generateSummary';
  final generateSummarySub = 'create.generateSummarySub';
  final extractTasks = 'create.extractTasks';
  final extractTasksSub = 'create.extractTasksSub';
  final regenerate = 'create.regenerate';
  final writeNoteFirst = 'create.write_note_first';
  final chipAudio = 'create.chipAudio';
  final chipVideo = 'create.chipVideo';
  final chipDocuments = 'create.chipDocuments';
  final recordNow = 'create.recordNow';
  final recordNowSub = 'create.recordNowSub';
  final noteFromShare = 'create.noteFromShare';
  final noteFromShareSub = 'create.noteFromShareSub';
  final askAboutThis = 'create.askAboutThis';
  final askAboutThisSub = 'create.askAboutThisSub';
  final attachExisting = 'create.attachExisting';
  final attachExistingSub = 'create.attachExistingSub';
  final destination = 'create.destination';
  final destinationSub = 'create.destinationSub';
  final backendRoute = 'create.backendRoute';
  final backendRouteSub = 'create.backendRouteSub';
  final stagePreview = 'create.stagePreview';
  final stageChoose = 'create.stageChoose';
  final stageDraft = 'create.stageDraft';
  final draftRefineHint = 'create.draftRefineHint';
  final uploadModeHint = 'create.uploadModeHint';
  final recordModeHint = 'create.recordModeHint';
  final noteOrUpload = 'create.note_or_upload';
  final addNoteOrFile = 'create.add_note_or_file';
  final working = 'create.working';
  final modeRecord = 'create.modeRecord';
  final addNow = 'create.addNow';
  final uploadAndCreate = 'create.uploadAndCreate';
  final createFromShared = 'create.createFromShared';
  final continueLabel = 'create.continueLabel';
  final turnTasksIntoAtom = 'create.turnTasksIntoAtom';
  final saveNote = 'create.saveNote';
  final attachedFile = 'create.attachedFile';
  final tapToBrowse = 'create.tapToBrowse';
  final readyToUploadHint = 'create.readyToUploadHint';
  final pickFileHint = 'create.pickFileHint';
  final uploadLimitHint = 'create.upload_limit_hint';
  final pasteSharedHint = 'create.pasteSharedHint';
  final noteFieldHint = 'create.noteFieldHint';
  final pickSourceHint = 'create.pickSourceHint';
  final sharedReviewHint = 'create.sharedReviewHint';
  final category = 'create.category';
  final noteEmpty = 'create.note_empty';
  final urlEmpty = 'create.url_empty';
  final assetMissing = 'create.asset_missing';
  final sharedTextEmpty = 'create.shared_text_empty';
  final noSummary = 'create.no_summary';
  final noTasks = 'create.no_tasks';
  final noTasksTitle = 'create.no_tasks_title';
  final noTasksSub = 'create.no_tasks_sub';
  final rescanTasks = 'create.rescan_tasks';
  final uploadStartFailed = 'create.upload_start_failed';
  final pickFailed = 'create.pick_failed';
  final actionFailed = 'create.action_failed';
}

class _HomeLocales {
  const _HomeLocales();
  final itemsCount = 'home.itemsCount';
  final greeting = 'home.greeting';
  final weekInAtoms = 'home.weekInAtoms';
  final recentAtoms = 'home.recentAtoms';
  final molecules = 'home.molecules';
  final moleculesCount = 'home.moleculesCount';
  final moleculesCountOne = 'home.moleculesCountOne';
  final welcomeCardTitle = 'home.welcomeCardTitle';
  final welcomeCardBody = 'home.welcomeCardBody';
  final welcomeCardCreditsBody = 'home.welcomeCardCreditsBody';
  final welcomeCreditsBadge = 'home.welcomeCreditsBadge';
  final noMolecules = 'home.noMolecules';
  final noUpcomingTitle = 'home.noUpcomingTitle';
  final noUpcomingSub = 'home.noUpcomingSub';
  final noPreviousTitle = 'home.noPreviousTitle';
  final noPreviousSub = 'home.noPreviousSub';
  final connectForMeetingsSub = 'home.connectForMeetingsSub';
  final writeNoteCta = 'home.writeNoteCta';
  final noMoleculesSub = 'home.noMoleculesSub';
  final noAtoms = 'home.noAtoms';
  final noAtomsFilterSub = 'home.noAtomsFilterSub';
  final noAtomsEmptySub = 'home.noAtomsEmptySub';
  final newAtom = 'home.newAtom';
  final loadFailed = 'home.loadFailed';
  final loadFailedSub = 'home.loadFailedSub';
  final askAtom = 'home.askAtom';
  final voiceCommand = 'home.voice_command';
  final holdBrainHint = 'home.hold_brain_hint';
  final newAtomSheetSub = 'home.newAtomSheetSub';
  final devTools = 'home.devTools';
  final debugContent = 'home.debugContent';
  final debugLoading = 'home.debugLoading';
  final debugEmpty = 'home.debugEmpty';
  final openCalendar = 'home.openCalendar';
  final openLiveActivity = 'home.openLiveActivity';
  final sendTestLog = 'home.sendTestLog';
  final testLogSent = 'home.testLogSent';
  final filterAll = 'home.filterAll';
  final filterNew = 'home.filterNew';
  final filterPersonal = 'home.filterPersonal';
  final meetings = 'home.meetings';
  final meetingsUpcoming = 'home.meetingsUpcoming';
  final meetingsPrevious = 'home.meetingsPrevious';
  final nextUp = 'home.nextUp';
  final allDay = 'home.allDay';
  final startingSoon = 'home.startingSoon';
  final inTime = 'home.inTime';
  final noUpcomingMeetings = 'home.noUpcomingMeetings';
  final connectForMeetings = 'home.connectForMeetings';
  final noPreviousMeetings = 'home.noPreviousMeetings';
  final summaryReady = 'home.summaryReady';
  final processingShort = 'home.processingShort';
  final summaryFailed = 'home.summaryFailed';
  final failedRetryHint = 'home.failedRetryHint';
  final speakersCount = 'home.speakersCount';
  final filesCount = 'home.filesCount';
  final fileCountOne = 'home.fileCountOne';
  final recordMeeting = 'home.recordMeeting';
  final openEvent = 'home.openEvent';
  final missedStartTitle = 'home.missedStartTitle';
  final missedStartSub = 'home.missedStartSub';
  final startRecordingNow = 'home.startRecordingNow';
  final dismiss = 'home.dismiss';
  final manualStartHint = 'home.manualStartHint';
  final seeAllMeetings = 'home.seeAllMeetings';
  final today = 'home.today';
  final tomorrow = 'home.tomorrow';
  final yesterday = 'home.yesterday';
  final prep = 'home.prep';
  final prepTitle = 'home.prep_title';
  final prepNoHistory = 'home.prep_no_history';
  final prepNoHistorySub = 'home.prep_no_history_sub';
  final prepLoadFailed = 'home.prep_load_failed';
  final prepOpenActions = 'home.prep_open_actions';
  final prepRelatedNotes = 'home.prep_related_notes';
  final viewRecap = 'home.view_recap';
  final timelineTab = 'home.timeline_tab';
  final peopleTab = 'home.people_tab';
  final remindersTab = 'home.reminders_tab';
  final showAllDates = 'home.show_all_dates';
  final jumpToDate = 'home.jump_to_date';
  final noMeetingsOnDateTitle = 'home.no_meetings_on_date_title';
  final noMeetingsOnDateSub = 'home.no_meetings_on_date_sub';
  final noPeopleTitle = 'home.no_people_title';
  final noPeopleSub = 'home.no_people_sub';
  final meetingsWithCount = 'home.meetings_with_count';
  final meetingsWithOne = 'home.meetings_with_one';
  final recapWithAi = 'home.recap_with_ai';
  final remindersActive = 'home.reminders_active';
  final allMeetingsLabel = 'home.all_meetings_label';
  final remindersCompleted = 'home.reminders_completed';
  final noRemindersTitle = 'home.no_reminders_title';
  final noRemindersSub = 'home.no_reminders_sub';
  final overdue = 'home.overdue';
  final noDueTime = 'home.no_due_time';

}
class _MediaLocales {
  const _MediaLocales();

  final playlistTitle = 'media.playlist_title';
  final playlistSubtitle = 'media.playlist_subtitle';
  final playlistEmpty = 'media.playlist_empty';
  final playAll = 'media.play_all';
  final downloadAll = 'media.download_all';
  final downloadAllStarted = 'media.download_all_started';
  final downloadAllNone = 'media.download_all_none';
  final typeAudio = 'media.type_audio';
  final typeVideo = 'media.type_video';
  final typeImage = 'media.type_image';
  final typeAttachment = 'media.type_attachment';
  final noPlayableMedia = 'media.no_playable_media';
  final openUnsupported = 'media.open_unsupported';
  final openFailed = 'media.open_failed';
  final openNoViewer = 'media.open_no_viewer';
  final download = 'media.download';
  final downloading = 'media.downloading';
  final downloadProgress = 'media.download_progress';
  final downloadQueued = 'media.download_queued';
  final downloadPaused = 'media.download_paused';
  final pauseDownload = 'media.pause_download';
  final resumeDownload = 'media.resume_download';
  final processing = 'media.processing';
  final downloaded = 'media.downloaded';
  final downloadFailed = 'media.download_failed';
  final removeDownload = 'media.remove_download';
  final removeDownloadTitle = 'media.remove_download_title';
  final removeDownloadConfirm = 'media.remove_download_confirm';
  final cancelDownload = 'media.cancel_download';
  final cancelDownloadTitle = 'media.cancel_download_title';
  final cancelDownloadConfirm = 'media.cancel_download_confirm';
  final downloadTooMany = 'media.download_too_many';
  final downloadComplete = 'media.download_complete';
  final downloadCompleteNamed = 'media.download_complete_named';
  final notificationChannelName = 'media.notification_channel_name';
  final notificationChannelDescription =
      'media.notification_channel_description';
  final offlineEmptyTitle = 'media.offline_empty_title';
  final offlineEmptyMessage = 'media.offline_empty_message';
  final removeDownloadStorageConfirm = 'media.remove_download_storage_confirm';
  final removeDownloadWithSize = 'media.remove_download_with_size';
  final freedStorage = 'media.freed_storage';
  final downloadWithSize = 'media.download_with_size';
  final downloadedWithSize = 'media.downloaded_with_size';
  final uploadChannelName = 'media.upload_channel_name';
  final uploadChannelDescription = 'media.upload_channel_description';
  final uploadComplete = 'media.upload_complete';
  final uploadCompleteNamed = 'media.upload_complete_named';
  final uploadFailed = 'media.upload_failed';
  final uploading = 'media.uploading';
  final voiceRecording = 'media.voice_recording';
  final uploadFailedRetry = 'media.upload_failed_retry';
  final uploadFailedConnection = 'media.upload_failed_connection';
  final uploadPendingAttach = 'media.upload_pending_attach';
  final uploadSessionRenewed = 'media.upload_session_renewed';
  final uploadInterrupted = 'media.upload_interrupted';
  final uploadFailedTooLarge = 'media.upload_failed_too_large';
  final uploadFailedRejected = 'media.upload_failed_rejected';
  final recordingSavedOffline = 'media.recording_saved_offline';
}

class _AudioLocales {
  const _AudioLocales();

  final title = 'audio.title';
  final playAll = 'audio.play_all';
  final nowPlaying = 'audio.now_playing';
  final play = 'audio.play';
  final pause = 'audio.pause';
  final next = 'audio.next';
  final previous = 'audio.previous';
  final playlistSubtitle = 'audio.playlist_subtitle';
  final playbackFailed = 'audio.playback_failed';
  final close = 'audio.close';
  final empty = 'audio.empty';
  final lyrics = 'audio.lyrics';
  final lyricsLoading = 'audio.lyrics_loading';
  final lyricsUnavailable = 'audio.lyrics_unavailable';
  final lyricsLoadFailed = 'audio.lyrics_load_failed';
  final lyricsTrack = 'audio.lyrics_track';
}

class _VideoLocales {
  const _VideoLocales();

  final title = 'video.title';
  final playAll = 'video.play_all';
  final nowPlaying = 'video.now_playing';
  final play = 'video.play';
  final pause = 'video.pause';
  final next = 'video.next';
  final previous = 'video.previous';
  final playlistSubtitle = 'video.playlist_subtitle';
  final playbackFailed = 'video.playback_failed';
  final close = 'video.close';
  final empty = 'video.empty';
  final settings = 'video.settings';
  final playbackSpeed = 'video.playback_speed';
  final speedNormal = 'video.speed_normal';
  final volume = 'video.volume';
  final subtitles = 'video.subtitles';
  final subtitlesOff = 'video.subtitles_off';
  final subtitlesUnavailable = 'video.subtitles_unavailable';
  final captions = 'video.captions';
}

class _RecapLocales {
  const _RecapLocales();

  final title = 'recap.title';
  final periodWeek = 'recap.period_week';
  final periodMonth = 'recap.period_month';
  final periodYear = 'recap.period_year';
  final firstNumbersTag = 'recap.first_numbers_tag';
  final meetingsLabel = 'recap.meetings_label';
  final meetingsLabelOne = 'recap.meetings_label_one';
  final notesLabel = 'recap.notes_label';
  final notesLabelOne = 'recap.notes_label_one';
  final atomsLabel = 'recap.atoms_label';
  final atomsLabelOne = 'recap.atoms_label_one';
  final minutesLabel = 'recap.minutes_label';
  final minutesLabelOne = 'recap.minutes_label_one';
  final emptyThemesSub = 'recap.empty_themes_sub';
  final startFirstAtom = 'recap.start_first_atom';
  final createAtom = 'recap.create_atom';
  final busiestDayLabel = 'recap.busiest_day_label';
  final peopleMetLabel = 'recap.people_met_label';
  final noPeopleYet = 'recap.no_people_yet';
  final topThemesTag = 'recap.top_themes_tag';
  final topNeuronLabel = 'recap.top_neuron_label';
  final topKeywordsHeading = 'recap.top_keywords_heading';
  final topPeopleHeading = 'recap.top_people_heading';
  final shareCard = 'recap.share_card';
  final copySummary = 'recap.copy_summary';
  final copiedSummary = 'recap.copied_summary';
  final cardSaved = 'recap.card_saved';
  final shareFailed = 'recap.share_failed';
  final loadFailed = 'recap.load_failed';
  final emptyTitle = 'recap.empty_title';
  final emptySub = 'recap.empty_sub';
  final personaFreshStart = 'recap.persona_fresh_start';
  final personaConnector = 'recap.persona_connector';
  final personaDeepFocus = 'recap.persona_deep_focus';
  final personaSparkWriter = 'recap.persona_spark_writer';
  final personaSteadyBuilder = 'recap.persona_steady_builder';
  final promoTagline = 'recap.promo_tagline';
  final promoCta = 'recap.promo_cta';
  final shareCaptionWithUrl = 'recap.share_caption_with_url';
  final shareCaption = 'recap.share_caption';
}
