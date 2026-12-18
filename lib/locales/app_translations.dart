// lib/locales/app_translations.dart
import 'package:get/get.dart';
import 'app_locales.dart';

/// Mirrors the web client's locales (en / my in `src/locales/*.json`).
/// Use with `'key'.tr` or `'key'.trParams({'email': ...})`.
class AppTranslations extends Translations {
  static const supportedLocales = {'en_US': 'English', 'my_MM': 'မြန်မာ'};

  @override
  Map<String, Map<String, String>> get keys => {
    'en_US': {
      // Common
      AppLocales.common.home: 'Home',
      AppLocales.common.welcomeHome: 'Welcome to AtomicOS!',
      AppLocales.common.loading: 'Loading...',
      AppLocales.common.ok: 'OK',
      AppLocales.common.search: 'Search...',
      AppLocales.common.somethingWentWrong:
          'Something went wrong while loading.',
      AppLocales.common.noRecordsFound: 'No records found.',
      AppLocales.common.sourceNote: 'Note',
      AppLocales.common.sourceUpload: 'Upload',
      AppLocales.common.sourceShare: 'Share',
      AppLocales.common.sourceMeeting: 'Meeting',
      AppLocales.common.sourceUrl: 'Link',
      AppLocales.common.signOut: 'Sign Out',
      AppLocales.common.goBack: 'Go Back',
      AppLocales.common.submit: 'Submit',
      AppLocales.common.save: 'Save',
      AppLocales.common.cancel: 'Cancel',
      AppLocales.common.close: 'Close',
      AppLocales.common.rename: 'Rename',
      AppLocales.common.delete: 'Delete',
      AppLocales.common.confirm: 'Confirm',
      AppLocales.common.error: 'Error',
      AppLocales.common.success: 'Success',
      AppLocales.common.warning: 'Warning',
      AppLocales.common.info: 'Info',
      AppLocales.common.exit: 'Exit',
      AppLocales.common.exitTitle: 'Exit App',
      AppLocales.common.exitConfirm: 'Are you sure you want to exit the app?',
      AppLocales.common.connectionLost: 'Offline mode',
      AppLocales.common.connectionRestored: 'Connection is safe and sound',
      AppLocales.common.noInternet: 'No internet connection',
      AppLocales.common.offlineFeatureAlert:
          'You are offline. Connect to the internet to use this feature.',
      AppLocales.common.connectionInterrupted:
          'Connection was interrupted. Please try again when your network settles.',
      AppLocales.common.vpnHint:
          'Having trouble connecting? Depending on your network or country (e.g. Myanmar), try toggling your VPN on or off.',
      AppLocales.common.startingUp: 'Starting up...',

      // Auth Shared
      AppLocales.auth.shared.emailLabel: 'Email',
      AppLocales.auth.shared.emailHint: 'your@email.com',
      AppLocales.auth.shared.continueButton: 'Continue',
      AppLocales.auth.shared.useDifferentEmail: 'Use Different Email',
      AppLocales.auth.shared.passcodeLength: 'Passcode must be 6 digits',
      AppLocales.auth.shared.sessionExpired:
          'Your session has expired. Please sign in again.',
      AppLocales.auth.shared.sessionReplaced:
          'Your session was replaced by a newer sign in on this platform.',

      // Auth Initial
      AppLocales.auth.initial.title: 'Welcome to AtomicOS',
      AppLocales.auth.initial.subtitle:
          'Capture meetings, notes, and ideas - effortlessly organised',
      AppLocales.auth.initial.continueWithGoogle: 'Continue with Google',
      AppLocales.auth.initial.or: 'or',
      AppLocales.auth.initial.emailHelper:
          'Enter your email to sign in or create an account',
      AppLocales.auth.initial.invalidEmail:
          'Please enter a valid email address. (e.g. example@domain.com)',
      AppLocales.auth.initial.checking: 'Checking...',
      AppLocales.auth.initial.googleFailure: 'Google authentication failed!',
      AppLocales.auth.initial.googleTooManyAttempts:
          'Too many attempts. Please wait @seconds seconds and try again.',
      AppLocales.auth.initial.connectionFailed:
          'Connection failed. Please try again.',
      AppLocales.auth.initial.goBack: 'Go Back',

      // Auth SignIn Passcode
      AppLocales.auth.signInPasscode.title: 'Sign In',
      AppLocales.auth.signInPasscode.heading: 'Enter your passcode',
      AppLocales.auth.signInPasscode.subtitle:
          'Enter your 6-digit passcode for @email',
      AppLocales.auth.signInPasscode.passcodeLabel: 'Passcode',
      AppLocales.auth.signInPasscode.signingIn: 'Signing in...',
      AppLocales.auth.signInPasscode.forgotPasscodeLink: 'Forgot Passcode?',
      AppLocales.auth.signInPasscode.passcode6Digits:
          'Please enter 6-digit passcode',
      AppLocales.auth.signInPasscode.attemptsRemaining:
          'Attempts remaining before cooldown: @left/@total',
      AppLocales.auth.signInPasscode.cooldownMessage:
          'Too many incorrect passcode attempts. Please wait @seconds seconds.',
      AppLocales.auth.signInPasscode.tryAgainIn: 'Try Again in @seconds⁠s',
      AppLocales.auth.signInPasscode.signInFailed:
          'Sign in failed. Please try again.',

      // Auth SignUp Passcode Create
      AppLocales.auth.signUpPasscodeCreate.title: 'Create Account',
      AppLocales.auth.signUpPasscodeCreate.heading: 'Create a passcode',
      AppLocales.auth.signUpPasscodeCreate.subtitle:
          "You'll use this 6-digit passcode to sign in",
      AppLocales.auth.signUpPasscodeCreate.googleHeading: 'One last step',
      AppLocales.auth.signUpPasscodeCreate.googleSubtitle:
          'Create and confirm a passcode to finish Google sign up',
      AppLocales.auth.signUpPasscodeCreate.instruction:
          'This will be used to quickly sign in to your account.',

      // Auth SignUp Passcode Confirm
      AppLocales.auth.signUpPasscodeConfirm.title: 'Confirm Passcode',
      AppLocales.auth.signUpPasscodeConfirm.heading: 'Confirm Passcode',
      AppLocales.auth.signUpPasscodeConfirm.fieldLabel:
          'Re-enter your 6-digit passcode',
      AppLocales.auth.signUpPasscodeConfirm.subtitle:
          'Please confirm your passcode.',
      AppLocales.auth.signUpPasscodeConfirm.confirm: 'Confirm',
      AppLocales.auth.signUpPasscodeConfirm.changePasscode: 'Change Passcode',
      AppLocales.auth.signUpPasscodeConfirm.passcodesMismatch:
          'Passcodes do not match',
      AppLocales.auth.signUpPasscodeConfirm.sendingCode: 'Sending code...',

      // Auth SignUp Info
      AppLocales.auth.signUpInfo.title: 'Complete Profile',
      AppLocales.auth.signUpInfo.heading: 'Tell us about yourself',
      AppLocales.auth.signUpInfo.fullNameLabel: 'Full Name',
      AppLocales.auth.signUpInfo.fullNameHint: 'John Doe',
      AppLocales.auth.signUpInfo.usernameLabel: 'Username',
      AppLocales.auth.signUpInfo.usernameHint: 'john_doe',
      AppLocales.auth.signUpInfo.createAccountButton: 'Create Account',
      AppLocales.auth.signUpInfo.creatingAccount: 'Creating account...',
      AppLocales.auth.signUpInfo.enterFullName: 'Please enter your full name',
      AppLocales.auth.signUpInfo.fullNameMaxLength:
          'Full name cannot exceed 50 characters',
      AppLocales.auth.signUpInfo.fullNameForbiddenChars:
          'Full name cannot contain special characters (<, >, :, ;, ?)',
      AppLocales.auth.signUpInfo.usernameMinLength:
          'Username must be at least 3 characters',
      AppLocales.auth.signUpInfo.usernameMaxLength:
          'Username cannot exceed 30 characters',
      AppLocales.auth.signUpInfo.usernameCharset:
          'Username can only contain letters, numbers, and underscores',
      AppLocales.auth.signUpInfo.registrationFailed: 'Registration failed',

      // Auth Confirm Email
      AppLocales.auth.confirmEmail.title: 'Verify Email',
      AppLocales.auth.confirmEmail.heading: 'Verify your email',
      AppLocales.auth.confirmEmail.subtitle: 'We sent a 6-digit code to @email',
      AppLocales.auth.confirmEmail.confirmCodeButton: 'Verify Code',
      AppLocales.auth.confirmEmail.verifying: 'Verifying...',
      AppLocales.auth.confirmEmail.resendCode: 'Resend Code',
      AppLocales.auth.confirmEmail.resendCodeIn: 'Resend Code in @seconds⁠s',
      AppLocales.auth.confirmEmail.enter6DigitCode: 'Please enter 6-digit code',
      AppLocales.auth.confirmEmail.verificationFailed: 'Verification failed',
      AppLocales.auth.confirmEmail.sendCodeFailed:
          'Failed to send verification code',

      // Auth Forgot Passcode
      AppLocales.auth.forgotPasscode.title: 'Reset Passcode',
      AppLocales.auth.forgotPasscode.subtitle:
          'Enter your email and we will send you a link to reset your passcode.',
      AppLocales.auth.forgotPasscode.sendResetLink: 'Send Passcode Reset Link',
      AppLocales.auth.forgotPasscode.resendLinkIn: 'Resend Link in @seconds⁠s',
      AppLocales.auth.forgotPasscode.sending: 'Sending...',
      AppLocales.auth.forgotPasscode.backToSignIn: 'Back to Sign In',
      AppLocales.auth.forgotPasscode.resetFailed:
          'Failed to send reset instructions',

      // Settings
      AppLocales.setting.settings: 'Settings',
      AppLocales.setting.preferences: 'Preferences',
      AppLocales.setting.workspace: 'Workspace',
      AppLocales.setting.theme: 'Theme',
      AppLocales.setting.themeDark: 'Dark',
      AppLocales.setting.themeLight: 'Light',
      AppLocales.setting.language: 'Language',
      AppLocales.setting.integrations: 'Integrations',
      AppLocales.setting.account: 'Account',
      AppLocales.setting.logoutConfirmation:
          'Are you sure you want to sign out?',
      AppLocales.setting.appInfo: 'App Info',
      AppLocales.setting.confirmDelete: 'Delete',
      AppLocales.setting.confirmClear: 'Clear',
      AppLocales.setting.clearHistoryTitle: 'Clear History',
      AppLocales.setting.clearHistoryConfirmMsg:
          'All messages in this conversation will be permanently deleted.',
      AppLocales.setting.deleteRoomTitle: 'Delete Room',
      AppLocales.setting.deleteRoomConfirmMsg:
          'This room and all its messages will be permanently deleted.',
      AppLocales.setting.cancelSubTitle: 'Cancel Subscription',
      AppLocales.setting.cancelSubConfirmMsg:
          'Your subscription will remain active until the end of the billing period.',

      // AI
      AppLocales.ai.title: 'AI Assistant',
      AppLocales.ai.rooms: 'Chat Rooms',
      AppLocales.ai.newChat: 'New Conversation',
      AppLocales.ai.newChatInSpace: 'New Chat in @name',
      AppLocales.ai.defaultGreeting:
          "Hello! I'm your AI assistant. How can I help you today?",
      AppLocales.ai.messagesCount: '@count messages',
      AppLocales.ai.listen: 'Listen',
      AppLocales.ai.thinking: 'AtomicOS is thinking…',
      AppLocales.ai.cancelListening: 'Cancel listening',
      AppLocales.ai.voiceCommandListening: 'Listening...',
      AppLocales.ai.voiceCommandUnderstanding: 'Understanding...',
      AppLocales.ai.voiceCommandHint:
          'Pause 3s, say "Atom go", or tap send.',
      AppLocales.ai.voiceMaxDurationReached:
          '2-minute dictation limit reached. Tap the mic to add more.',
      AppLocales.ai.voiceAppendHint: 'Add by voice',
      AppLocales.ai.typeMessage: 'Type your message...',
      AppLocales.ai.send: 'Send',
      AppLocales.ai.composerHint: 'Message AtomicOS…',
      AppLocales.ai.retry: 'Retry',
      AppLocales.ai.searchAtomsHint: 'Search meetings, notes, or people…',
      AppLocales.ai.attachSheetTitle: 'Attach to your message',
      AppLocales.ai.sourceAtomSub: 'Attach a meeting or note as context',
      AppLocales.ai.usingAsContext: 'Using "@name" as context',
      AppLocales.ai.usingMoleculeAsContext:
          'Using "@name" - every note in this Space - as context',
      AppLocales.ai.selected: 'Selected',
      AppLocales.ai.processing: 'AI is thinking...',
      AppLocales.ai.clearHistory: 'Clear History',
      AppLocales.ai.micPermissionTitle: 'Microphone access required',
      AppLocales.ai.micPermissionMessage:
          'Voice input needs microphone access. Open Settings to enable it for this app.',
      AppLocales.ai.openSettings: 'Open Settings',
      AppLocales.ai.askSourcePhoto: 'Photo',
      AppLocales.ai.askSourceFiles: 'Files',
      AppLocales.ai.askSourceAtom: 'Add Note',
      AppLocales.ai.askSourceMolecule: 'Add Space',
      AppLocales.ai.sourceMoleculeSub: 'Focus on an entire Space',
      AppLocales.ai.aiSendMessageFailed: 'Failed to send message',
      AppLocales.ai.aiResponseFailed: 'Failed to get AI response',
      AppLocales.ai.aiHistoryCleared: 'Chat history cleared',
      AppLocales.ai.aiClearHistoryFailed: 'Failed to clear history',
      AppLocales.ai.aiStartRecordingFailed: 'Failed to start recording',
      AppLocales.ai.aiTranscriptionFailed: 'Failed to transcribe audio',
      AppLocales.ai.aiTtsFailed: 'Failed to play speech',
      AppLocales.ai.aiTtsEmpty: 'Nothing to speak',
      AppLocales.ai.keyPoints: 'Key points',
      AppLocales.ai.actionItems: 'Action items',
      AppLocales.ai.risks: 'Risks',
      AppLocales.ai.spacesAndChats: 'Spaces & Chats',
      AppLocales.ai.generalAllSpaces: 'Searches all Spaces',
      AppLocales.ai.generalSpaceName: 'General',
      AppLocales.ai.searchChatsSpaces: 'Search spaces or chats...',
      AppLocales.ai.loadMoreChats: 'Load more',
      AppLocales.ai.newSpace: 'New Space',
      AppLocales.ai.moveToSpace: 'Move to Space',
      AppLocales.ai.noChatsInSpace: 'No chats in this Space yet',
      AppLocales.ai.spaceNameHint: 'e.g. Q4 Product Launch',
      AppLocales.ai.spacesCount: 'Spaces (@count)',
      AppLocales.ai.chatsCount: '@count chats',
      AppLocales.ai.renameChatHint: 'Enter chat title',

      // Feedback
      AppLocales.feedback.title: 'Share Your Feedback',
      AppLocales.feedback.description:
          'We value your thoughts and ideas to help improve AtomicOS.',
      AppLocales.feedback.rateExperience: 'Rate your experience (1 - 10)',
      AppLocales.feedback.tellUsMore: "What's on your mind?",
      AppLocales.feedback.placeholder:
          'Tell us anything - bugs, suggestions, questions, or ideas. We triage automatically!',
      AppLocales.feedback.submit: 'Send Feedback',
      AppLocales.feedback.submitting: 'Submitting...',
      AppLocales.feedback.successMessage: 'Thank you for your feedback!',
      AppLocales.feedback.ratingNeedsWork: 'Needs Work',
      AppLocales.feedback.ratingCouldBeBetter: 'Could Be Better',
      AppLocales.feedback.ratingNeutral: 'Neutral',
      AppLocales.feedback.ratingGood: 'Good',
      AppLocales.feedback.ratingExceptional: 'Exceptional!',
      AppLocales.feedback.ratingLow: '@value (Low)',
      AppLocales.feedback.ratingHigh: '@value (High)',

      // Payment
      AppLocales.payment.title: 'Billing & Subscriptions',
      AppLocales.payment.subscriptions: 'Subscriptions',
      AppLocales.payment.purchases: 'Purchases',
      AppLocales.payment.upgradePlan: 'Upgrade Plan',
      AppLocales.payment.active: 'Active',
      AppLocales.payment.canceled: 'Canceled',
      AppLocales.payment.cancelSubscription: 'Cancel Subscription',
      AppLocales.payment.resumeSubscription: 'Resume Subscription',
      AppLocales.payment.subscribeNow: 'Subscribe Now',
      AppLocales.payment.successTitle: 'Payment Successful!',
      AppLocales.payment.successDesc:
          'Your payment has been processed and your features are active.',
      AppLocales.payment.cancelTitle: 'Payment Canceled',
      AppLocales.payment.cancelDesc:
          'Your payment was canceled. No charges were made.',
      AppLocales.payment.promoCode: 'Promo Code',
      AppLocales.payment.promoCodeHint: 'e.g. SAVE20',
      AppLocales.payment.apply: 'Apply',
      AppLocales.payment.remove: 'Remove',
      AppLocales.payment.couponApplied: 'Coupon applied',
      AppLocales.payment.discount: 'Discount',
      AppLocales.payment.totalDue: 'Total Due',
      AppLocales.payment.claimFreeAccess: 'Claim Free Access',
      AppLocales.payment.proceedToCheckout: 'Proceed to Checkout',
      AppLocales.payment.free: 'Free',
      AppLocales.payment.orderSummary: 'Order Summary',
      AppLocales.payment.discountApplied: '@discount discount applied',
      AppLocales.payment.accessGranted: 'Access granted successfully!',
      AppLocales.payment.invalidCheckout: 'Invalid checkout response',
      AppLocales.payment.checkoutFailed: 'Checkout failed: @error',
      AppLocales.payment.cancelFailed: 'Failed to cancel subscription',
      AppLocales.payment.resumeFailed: 'Failed to resume subscription',
      AppLocales.payment.couponValidationFailed:
          'Failed to validate coupon: @error',
      AppLocales.payment.retryCheckout: 'Retry Checkout',
      AppLocales.payment.openInBrowser: 'Open in Browser',
      AppLocales.payment.noPurchases: 'No purchases yet',
      AppLocales.payment.noPurchasesSub:
          'Your plans, subscriptions, and credit top-ups will appear here once you complete an order.',
      AppLocales.payment.explorePlans: 'Explore Plans',
      AppLocales.payment.noProductsSub:
          'New plans and credit packs will appear here soon. Pull down or tap below to refresh.',
      AppLocales.payment.refreshPlans: 'Refresh Plans',
      AppLocales.payment.enterCouponCode: 'Please enter a coupon code',
      AppLocales.payment.couponMinLength:
          'Coupon code must be at least 6 alphanumeric characters',
      AppLocales.payment.endOfPeriod: 'the end of your billing period',
      AppLocales.payment.statusPending: 'Pending',
      AppLocales.payment.statusFailed: 'Failed',
      AppLocales.payment.payWithStore: 'Pay With @store',

      // Payment - IAP
      AppLocales.payment.iap.failed: 'In-app purchase failed',
      AppLocales.payment.iap.verifySuccess: 'Purchase verified successfully!',
      AppLocales.payment.iap.verifyFailed:
          'Failed to verify in-app purchase with server',
      AppLocales.payment.iap.disabled:
          'In-app purchases are currently disabled.',
      AppLocales.payment.iap.storeUnavailable:
          'App Store / Google Play is not available on this device.',
      AppLocales.payment.iap.productNotFound:
          'Product "@id" not found in store.',
      AppLocales.payment.iap.initiateFailed:
          'Failed to initiate purchase: @error',
      AppLocales.payment.iap.restoringPurchases:
          'Restoring purchases... Please wait.',
      AppLocales.payment.iap.restoreFailed:
          'Failed to restore purchases: @error',
      AppLocales.payment.iap.serviceUnavailable:
          'In-app purchases service is not available',

      // User
      AppLocales.user.profile: 'User Profile',
      AppLocales.user.changeAvatar: 'Change Avatar',
      AppLocales.user.avatarHint:
          'Upload a new profile picture (PNG, JPG, WebP supported)',
      AppLocales.user.selectImage: 'Choose Image',
      AppLocales.user.uploadAvatar: 'Upload Avatar',
      AppLocales.user.takePhoto: 'Take Photo',
      AppLocales.user.chooseFromGallery: 'Choose From Gallery',
      AppLocales.user.cameraPermissionTitle: 'Camera access required',
      AppLocales.user.cameraPermissionMessage:
          'Taking a profile photo needs camera access. Open Settings to enable it for this app.',
      AppLocales.user.photosPermissionTitle: 'Photo library access required',
      AppLocales.user.photosPermissionMessage:
          'Choosing a profile photo needs photo library access. Open Settings to enable it for this app.',
      AppLocales.user.uploadAvatarFailed: 'Could not upload profile photo',
      AppLocales.user.updateSuccess: 'Profile saved successfully',
      AppLocales.user.updateFailed: 'Could not update profile',
      AppLocales.user.accountInfo: 'Account Information',
      AppLocales.user.roles: 'Roles',
      AppLocales.user.permissions: 'Permissions',
      AppLocales.user.deleteAccount: 'Delete Account',
      AppLocales.user.deleteConfirmTitle: 'Delete Account',
      AppLocales.user.deleteConfirmMessage:
          'Are you sure you want to delete your account? You cannot create a new account with the same email again. If you need assistance or wish to restore your account, contact @email.',
      AppLocales.user.deleteSuccess: 'Account deleted successfully',
      AppLocales.user.deleteFailed: 'Could not delete account',

      // Notification
      AppLocales.notification.title: 'Notifications',
      AppLocales.notification.all: 'All',
      AppLocales.notification.unread: 'Unread',
      AppLocales.notification.read: 'Read',
      AppLocales.notification.markAllAsRead: 'Mark All as Read',
      AppLocales.notification.markAsRead: 'Mark as Read',
      AppLocales.notification.empty: 'You Are All Caught Up',
      AppLocales.notification.emptyAllTitle: 'You Are All Caught Up',
      AppLocales.notification.emptyAllSub:
          'Meeting summaries, shared notes, and workspace alerts will appear right here.',
      AppLocales.notification.emptyUnreadTitle: 'No Unread Notifications',
      AppLocales.notification.emptyUnreadSub:
          'Everything in your inbox has been read.',
      AppLocales.notification.emptyReadTitle: 'No Read Notifications Yet',
      AppLocales.notification.emptyReadSub:
          'Notifications you open will show up here for easy reference.',
      AppLocales.notification.loadMore: 'Load More',
      AppLocales.notification.deleted: 'Notification deleted',
      AppLocales.notification.deleteTitle: 'Delete Notification?',
      AppLocales.notification.deleteConfirm:
          'Are you sure you want to delete this notification? This action cannot be undone.',
      AppLocales.notification.failedToLoad: 'Failed to load notifications',
      AppLocales.notification.viewAll: 'View All',
      AppLocales.notification.today: 'Today',
      AppLocales.notification.yesterday: 'Yesterday',
      AppLocales.notification.webOnlyTitle: 'Available on AtomicOS Web',
      AppLocales.notification.webOnlyMessage:
          'This change is managed in the AtomicOS Web admin portal. View it there for full details.',
      AppLocales.notification.webOnlyConfirm: 'Understood',
      AppLocales.notification.externalTitle: 'Open external website?',
      AppLocales.notification.externalMessage:
          'This link will leave AtomicOS and open in your browser.',
      AppLocales.notification.externalConfirm: 'Open Website',
      AppLocales.notification.openLink: 'Open Link',
      AppLocales.notification.readMore: 'Read More',
      AppLocales.notification.timeJustNow: 'Just now',
      AppLocales.notification.timeMinutesAgo: '@count m ago',
      AppLocales.notification.timeHoursAgo: '@count h ago',
      AppLocales.notification.timeDaysAgo: '@count d ago',

      // Update
      AppLocales.update.title: 'Update App?',
      AppLocales.update.message: 'A new version of the app is available.',
      AppLocales.update.prompt: 'Would you like to update it now?',
      AppLocales.update.update: 'Update Now',
      AppLocales.update.later: 'Later',

      // Atom
      AppLocales.atom.title: 'Note',
      AppLocales.atom.summary: 'Summary',
      AppLocales.atom.transcript: 'Transcript',
      AppLocales.atom.note: 'Note',
      AppLocales.atom.assets: 'Files',
      AppLocales.atom.noSummary: 'No Summary Yet',
      AppLocales.atom.noTranscript: 'No Transcript Yet',
      AppLocales.atom.noNote: 'Start Your Note',
      AppLocales.atom.noNoteSub:
          'Jot down key takeaways, decisions, or follow-up reminders anytime.',
      AppLocales.atom.notePlaceholder:
          'Write notes, key takeaways, or follow-ups...',
      AppLocales.atom.addNote: 'Add Note',
      AppLocales.atom.editNote: 'Edit Note',
      AppLocales.atom.smartNotes: 'Smart Notes',
      AppLocales.atom.smartNotesAuto: 'Auto',
      AppLocales.atom.yourNotes: 'Your Notes',
      AppLocales.atom.smartNotesHint:
          'Smart Notes are auto-generated from the meeting. Your manual notes stay separate and are never overwritten.',
      AppLocales.atom.smartNotesEditHint:
          'Saved to Your Notes only. Auto Smart Notes stay untouched.',
      AppLocales.atom.smartNotesGenerating:
          'Generating compact keynotes with your summary...',
      AppLocales.atom.smartNotesCopied: 'Smart notes copied',
      AppLocales.atom.noteSaved: 'Note saved',
      AppLocales.atom.noteSaveFailed: 'Could not save the note',
      AppLocales.atom.noAssets: 'No files yet',
      AppLocales.atom.loadFailed: "Couldn't load this note",
      AppLocales.atom.retry: 'Retry',
      AppLocales.atom.copiedToClipboard: 'Copied to clipboard',
      AppLocales.atom.copy: 'Copy',
      AppLocales.atom.deleteAtom: 'Delete Note',
      AppLocales.atom.deleteTitle: 'Delete this note?',
      AppLocales.atom.deleteConfirmMsg:
          '“@title” will be permanently removed. This cannot be undone.',
      AppLocales.atom.deleted: 'Note deleted',
      AppLocales.atom.deleteFailed: "Couldn't delete this note",
      AppLocales.atom.processingTitle: 'Summarizing your meeting',
      AppLocales.atom.processingSub:
          'AtomicOS is building the summary and transcript from your audio. You can still play it or add a note while you wait.',
      AppLocales.atom.processingStagePreparing: 'Preparing audio…',
      AppLocales.atom.processingStageTranscribing:
          'Transcribing & identifying speakers…',
      AppLocales.atom.processingStageSummarizing:
          'Writing summary & smart reminders…',
      AppLocales.atom.processingEtaMins: '~@mins min remaining',
      AppLocales.atom.processingEtaSoon: 'Wrapping up soon',
      AppLocales.atom.processingSafeToLeave:
          'Feel free to leave - we’ll notify you as soon as your summary is ready.',
      AppLocales.atom.failedTitle: 'Processing couldn’t finish',
      AppLocales.atom.failedSub:
          'Your audio is safe. Tap Retry to run AI transcription and summary again.',
      AppLocales.atom.failedCreditsTitle: 'Add credits to summarize',
      AppLocales.atom.failedCreditsSub:
          'Your audio is safe. Add credits and tap Retry to generate your AI summary.',
      AppLocales.atom.getCredits: 'Plans & Credits',
      AppLocales.atom.identifyingSpeakers: 'Identifying speakers...',
      AppLocales.atom.identifyingSpeakersSub:
          'Speaker labels will update automatically once ready.',

      // Calendar
      AppLocales.calendar.title: 'Planner',
      AppLocales.calendar.scheduleLoadFailed: "Couldn't load your schedule",
      AppLocales.calendar.noEvents: 'No events for the selected range',
      AppLocales.calendar.scheduled: 'Scheduled',
      AppLocales.calendar.addedToCalendar: 'Added to your device calendar',
      AppLocales.calendar.removedFromCalendar: 'Removed from your calendar',
      AppLocales.calendar.syncFailed: "Couldn't update your calendar",
      AppLocales.calendar.noWritableCalendar:
          'No writable calendar found on this device',
      AppLocales.calendar.saveInCalendarApp:
          'Save the event in your calendar app',
      AppLocales.calendar.updateDateTime: 'Update Date & Time',
      AppLocales.calendar.clearDate: 'Clear Date',
      AppLocales.calendar.dateSaved: 'Meeting date saved',
      AppLocales.calendar.dateCleared: 'Meeting date cleared',
      AppLocales.calendar.changeCalendar: 'Change Calendar',
      AppLocales.calendar.removeFromCalendar: 'Remove From Calendar',
      AppLocales.calendar.openCalendarApp: 'Open Calendar App',
      AppLocales.calendar.appTitle: 'Device Calendar',
      AppLocales.calendar.connected: 'Connected',
      AppLocales.calendar.connectedSub: 'Device Calendar connected.',
      AppLocales.calendar.finishInBrowser:
          'Grant calendar access in system settings, then return to the app.',
      // Sweep (Nov 2026): previously-hardcoded strings.
      AppLocales.common.noFilePath: 'No file path available',
      AppLocales.feedback.emptyWarning: 'Please enter your feedback',
      AppLocales.feedback.submitFailed:
          'Could not submit feedback. Please try again.',
      AppLocales.ai.addPromptFirst: 'Add a prompt before running an action',
      AppLocales.ai.runFailed: 'Could not run this action. Please try again.',
      AppLocales.ai.recordingSaved:
          'Meeting saved. Analyzing now - we\'ll notify you as soon as it\'s ready.',
      AppLocales.ai.filterMeetings: 'Meetings',
      AppLocales.ai.filterLinks: 'Links',
      AppLocales.ai.filterNotes: 'Notes',
      AppLocales.ai.seedQuestion: 'What are the key points in "@title"?',
      AppLocales.ai.stillWorking:
          'Still working - pull down to refresh in a moment.',
      AppLocales.ai.noStructuredResult:
          'No structured result was returned for this action yet.',
      AppLocales.ai.unlockBadge: 'Unlocks With Your First Note',
      AppLocales.ai.unlockTitle: 'Ask Unlocks With Your First Capture',
      AppLocales.ai.unlockSub:
          'Record a meeting, jot a quick note, or upload a file first. Once saved, you can ask questions across everything you capture.',
      AppLocales.ai.unlockNeuronTitle: '@name Is Ready for Its First Note',
      AppLocales.ai.unlockNeuronSub:
          'Record a meeting, write a note, or upload a file into @name to unlock AI Q&A here.',
      AppLocales.ai.slashPresetsTitle: 'CEO Slash Commands',
      AppLocales.ai.slashPresetsHint: 'Pick a format or keep typing',
      AppLocales.ai.focusNeuronSub: 'Focus answers on one Space',
      AppLocales.ai.globalAskSub: 'Searching across all your notes',
      AppLocales.ai.askAboutAtomHint: 'Ask about this meeting or type /...',
      AppLocales.ai.chipWhatMissed: 'What did I miss?',
      AppLocales.ai.chipDecisions: 'Key decisions & owners',
      AppLocales.ai.chipRisksNext: 'Open risks & next steps',
      AppLocales.ai.recapPersonPrompt:
          'Give me a recap of all my meetings with @name: how many we had, dates, key decisions, and open follow-ups.',
      AppLocales.payment.allPlans: 'All Plans',
      AppLocales.payment.oneTime: 'One-Time',
      AppLocales.payment.searchHint: 'Search plans...',
      AppLocales.recording.statusRecording: 'recording',
      AppLocales.recording.statusPaused: 'paused',
      AppLocales.atom.renamed: 'Renamed',
      AppLocales.atom.renameFailed: 'Could not rename this note.',
      AppLocales.atom.moleculeUpdateFailed: 'Could not move to this Space.',
      AppLocales.atom.playFailed: 'Could not play this recording',
      AppLocales.atom.attachFailed:
          'Could not add the file. Please try again.',
      AppLocales.atom.speakersCount: '@count speakers',
      AppLocales.atom.speakersCountOne: '@count speaker',
      AppLocales.atom.retrySummary: 'Retry',
      AppLocales.create.noteEmpty: 'Note is empty',
      AppLocales.create.urlEmpty: 'URL is empty',
      AppLocales.create.assetMissing: 'File is missing',
      AppLocales.create.sharedTextEmpty: 'Shared text is empty',
      AppLocales.create.noSummary: 'No summary returned',
      AppLocales.create.noTasks: 'No tasks returned',
      AppLocales.create.noTasksTitle: 'No action items found',
      AppLocales.create.noTasksSub:
          'This note has no clear action items yet. Edit your note or scan again.',
      AppLocales.create.rescanTasks: 'Scan again',
      AppLocales.create.uploadStartFailed: 'Could not start the upload',
      AppLocales.create.pickFailed: 'Could not open the file picker',
      AppLocales.create.actionFailed:
          'Something went wrong. Please try again.',
      // First-run welcome intro.
      AppLocales.welcome.title: 'Welcome to AtomicOS',
      AppLocales.welcome.subtitle: 'Three quick things, and you’re set.',
      AppLocales.welcome.step1Title: 'Every meeting, remembered',
      AppLocales.welcome.step1Body:
          'Record a meeting, jot a quick note, or drop a file. AtomicOS summarizes and recalls it all.',
      AppLocales.welcome.step2Title: 'Organized automatically',
      AppLocales.welcome.step2Body:
          'AtomicOS sorts your notes into Spaces for you - or organize them anytime you like.',
      AppLocales.welcome.step3Title: 'Ask anything, anytime',
      AppLocales.welcome.step3Body:
          'Ask across every meeting, note, and person in seconds without digging through folders.',
      AppLocales.welcome.next: 'Next',
      AppLocales.welcome.skip: 'Skip',
      AppLocales.welcome.freeCreditsBadge: '@count Free Credits Included',
      AppLocales.welcome.ctaRecord: 'Record Your First Meeting',
      AppLocales.welcome.ctaNote: 'Write a Quick Note',
      AppLocales.calendar.disconnect: 'Disconnect',
      AppLocales.calendar.disconnected: 'Device Calendar disconnected',
      AppLocales.calendar.manageCalendars: 'Manage synced calendars',
      AppLocales.calendar.chooseCalendarsTitle: 'Choose Calendars',
      AppLocales.calendar.chooseCalendarsSubtitle:
          'No calendar on this device matched your login email. Select which calendars AtomicOS can sync.',
      AppLocales.calendar.settingsSubtitle:
          'Choose which device calendars AtomicOS reads for upcoming meetings and smart alerts.',
      AppLocales.calendar.syncedCalendarsSection: 'Synced Calendars',
      AppLocales.calendar.syncedCount: '@count calendars synced',
      AppLocales.calendar.syncedSingle: '1 calendar synced',
      AppLocales.calendar.noCalendarsFound:
          'No calendars found on this device. Add an account in your Calendar app or system Settings.',
      AppLocales.calendar.selectAtLeastOne:
          'Select at least one calendar to sync',
      AppLocales.calendar.readOnlyLabel: 'Read-only',
      AppLocales.calendar.saveCalendars: 'Save Selection',
      AppLocales.calendar.connectSelected: 'Connect Selected',
      AppLocales.calendar.reconnect: 'Refresh',
      AppLocales.calendar.deviceAccountFallback: 'Device',
      AppLocales.calendar.alertsTitle: 'Meeting Alerts',
      AppLocales.calendar.alertsSub: 'Remind me before meetings start',
      AppLocales.calendar.alertsLead: 'Remind Me',
      AppLocales.calendar.leadMinutes: '@count minutes before',
      AppLocales.calendar.chooseCalendar: 'Choose a Calendar',
      AppLocales.calendar.connectTitle: 'Connect Device Calendar',
      AppLocales.calendar.connectSubtitle: 'Read meetings & arm smart alerts',
      AppLocales.calendar.connectMessage:
          'Allow calendar access so AtomicOS can show upcoming meetings and remind you before they start.',
      AppLocales.calendar.connectAction: 'Allow Access',
      AppLocales.calendar.notNow: 'Not Now',
      AppLocales.calendar.storeOpened:
          'Opening Settings - enable Calendar access, then come back.',
      AppLocales.calendar.appOpened: 'Calendar opened',
      AppLocales.calendar.connectDone:
          'Calendar connected - @count upcoming meeting reminders armed',
      AppLocales.calendar.permissionDenied:
          'Calendar access was denied - enable it in system Settings to see upcoming meetings.',
      AppLocales.calendar.connectFailed: 'Could not enable calendar access',
      AppLocales.calendar.reminderTitle: 'Meeting soon',
      AppLocales.calendar.reminderBody: '@title starts at @time',
      AppLocales.calendar.channelName: 'Meeting reminders',
      AppLocales.calendar.channelDescription:
          'Reminds you shortly before a calendar meeting starts.',
      AppLocales.calendar.nextMeetingEventTitle: 'Next meeting · @title',
      AppLocales.calendar.nextMeetingEventDescription:
          'Scheduled from an AtomicOS meeting summary.',
      AppLocales.calendar.nextMeetingAdded:
          'Next meeting added to your calendar - @date',
      AppLocales.calendar.nextMeetingConnectMessage:
          'This summary mentions a next meeting on @date. Allow calendar access to add it automatically.',

      // Permission
      AppLocales.permission.title: 'Permissions',
      AppLocales.permission.subtitle:
          'Allow access so you can record meetings, capture media, and attach files.',
      AppLocales.permission.grantAll: 'Grant All',
      AppLocales.permission.done: 'Done',
      AppLocales.permission.notificationTitle: 'Enable Notifications',
      AppLocales.permission.notificationMessage:
          'Allow notifications so a recording keeps running in the background and you can pause or stop it from the notification.',
      AppLocales.permission.notificationEnable: 'Enable',
      AppLocales.permission.notificationSettingsMessage:
          'Turn on notifications for AtomicOS: in the settings that open, select Notifications and enable \'Allow Notifications\'.',
      AppLocales.permission.onboardMicSub:
          'Record meetings and capture voice notes with live transcription.',
      AppLocales.permission.onboardCameraSub:
          'Capture whiteboard photos and documents directly into your notes.',
      AppLocales.permission.onboardPhotosSub:
          'Attach images and saved recordings from your photo library.',

      // Search
      AppLocales.search.placeholder: 'Search meetings, notes, or people',
      AppLocales.search.actionLabel: 'Search',
      AppLocales.search.emptyTitle: 'No Matching Notes',
      AppLocales.search.emptyMessage:
          'Nothing matched that search or filter. Try another keyword or clear filters.',
      AppLocales.search.workspaceEmptyTitle: 'Your Workspace Is Ready',
      AppLocales.search.workspaceEmptyMessage:
          'Record a meeting, capture a note, or upload a file to make everything instantly searchable here.',
      AppLocales.search.clearSearch: 'Clear Search',
      AppLocales.search.showAll: 'Show All',

      // Recording
      AppLocales.recording.endTitle: 'End Recording?',
      AppLocales.recording.endMessage:
          'Stops recording and generates your summary and transcript. You can review and edit everything afterward.',
      AppLocales.recording.endConfirm: 'Finish & Summarize',
      AppLocales.recording.discardTitle: 'Discard Recording?',
      AppLocales.recording.discardMessage:
          'Exits without saving. The recorded audio will be discarded.',
      AppLocales.recording.discardConfirm: 'Discard & Exit',
      AppLocales.recording.finishFailed:
          'Couldn\'t finish the recording. Please try again.',
      AppLocales.recording.savedLocallySyncing:
          'Network hiccup while finishing. Your recording is saved on this device and will sync automatically.',
      AppLocales.recording.speakerLabel: 'Speaker',

      // AI workspace (ask + recording)
      AppLocales.ai.meetingNoteHint: 'Write a Meeting Note...',
      AppLocales.ai.processingMeeting: 'Processing meeting',
      AppLocales.ai.processingMeetingSub:
          'AtomicOS is building summary, transcript, and actions from the captured audio.',
      AppLocales.ai.meetingReady: 'Meeting ready',
      AppLocales.ai.meetingReadySub:
          'Preview generated outputs, then jump into the full details view.',
      AppLocales.ai.recordingPausedTitle: 'Recording paused',
      AppLocales.ai.recordingPausedSub:
          'Notes stay editable while the mic is paused. Resume when the meeting continues.',
      AppLocales.ai.askTitle: 'Ask AtomicOS',
      AppLocales.ai.filterAll: 'All',
      AppLocales.atom.renameSpeakerTitle: 'Rename speaker',
      AppLocales.atom.renameSpeakerHint: 'Enter speaker name',
      AppLocales.atom.suggestedSpeakers: 'Suggested names',
      AppLocales.atom.renameAllTurns: 'Apply to all turns by this speaker',
      AppLocales.atom.speakerRenamed: 'Speaker renamed',
      AppLocales.atom.meLabel: 'Me',
      AppLocales.atom.thatsMe: "That's me",
      AppLocales.atom.emailOptional: 'Email (optional)',
      AppLocales.atom.emailOptionalHint: 'Link email or AtomicOS account',
      AppLocales.atom.linkedEmailChangeHint:
          'Linked email is prefilled. Edit above to update it.',
      AppLocales.atom.voiceMatched: 'Voice learned',
      AppLocales.atom.atomicUserBadge: 'AtomicOS',
      AppLocales.atom.searchTranscript: 'Search transcript...',
      AppLocales.ai.askNamed: 'Ask @name',
      AppLocales.ai.askSubtitle:
          'Start with a question, attach context, and turn the answer into structured next steps.',
      AppLocales.ai.resultSummary: 'Summary',
      AppLocales.ai.resultDecisions: 'Decisions',
      AppLocales.ai.resultTasks: 'Tasks',
      AppLocales.ai.actionSummarySub:
          'Condense the answer into the shortest useful version',
      AppLocales.ai.actionDecisionsSub:
          'Pull out calls, approvals, and resolved questions',
      AppLocales.ai.actionFusion: 'Fusion with',
      AppLocales.ai.actionFusionSub:
          'Translate or reshape the answer for a different audience',
      AppLocales.ai.actionTasks: 'Generate tasks',
      AppLocales.ai.actionTasksSub:
          'Turn the response into concrete follow-up work',
      AppLocales.ai.actionReport: 'Generate analytic report',
      AppLocales.ai.actionReportSub:
          'Build a longer structured readout with sections',
      AppLocales.ai.noTranscript: 'No transcript yet',
      AppLocales.ai.noTranscriptSub:
          'Start recording or ask a question to generate content.',
      AppLocales.ai.today: 'Today',
      AppLocales.ai.source: 'Source',
      AppLocales.ai.participants: 'Participants',
      AppLocales.ai.askAboutThisAtom: 'Ask About This Note',
      AppLocales.ai.askAboutPerson: 'Ask AI about @name',
      AppLocales.ai.askAboutThisAtomSub:
          'Open the AI workspace with this note as the current context.',
      AppLocales.ai.askNeuronSub: 'Choose the Space to ask this question in.',
      AppLocales.ai.noAssets: 'No files yet',
      AppLocales.ai.noAssetsSub:
          'Attachments and imported files will appear here.',
      AppLocales.ai.addMoreFiles: 'Add more files',
      AppLocales.ai.addMoreFilesSub1:
          'Upload and import previews will surface here next.',
      AppLocales.ai.addMoreFilesSub2:
          'Keep supporting documents connected to this note.',
      AppLocales.ai.generatingOutputs: 'Generating outputs',
      AppLocales.ai.outputsReady: 'Outputs ready',
      AppLocales.ai.attachAsContext: 'Attach as context',
      AppLocales.ai.chooseContext: 'Choose Context',
      AppLocales.ai.chooseContextSub:
          'Pick one of your notes so AtomicOS answers with exact context.',
      AppLocales.ai.noAtomsHere: 'No notes here yet',
      AppLocales.ai.noAtomsHereSub:
          'Save a meeting or note first, then attach it as context.',
      AppLocales.ai.chooseMolecule: 'Choose a Space',
      AppLocales.ai.chooseMoleculeSub:
          'Pick a Space - AtomicOS will search every note inside it.',
      AppLocales.ai.noMoleculesHere:
          'No Spaces yet - create one to get started.',
      AppLocales.ai.workWithAnswer: 'Work With This Answer',
      AppLocales.ai.runActionHint:
          'Run an action to generate a backend response preview.',
      AppLocales.ai.detailsTab: 'Details',
      AppLocales.ai.overview: 'Overview',
      AppLocales.ai.contextCards: 'Context cards',
      AppLocales.ai.attachments: 'Attachments',
      AppLocales.ai.processingPanelSub:
          'Transcript segments, summary blocks, and tasks are being prepared.',
      AppLocales.ai.outputsReadySub:
          'You can now review summary, transcript, note, and file previews.',
      AppLocales.ai.processingPreview: 'Processing preview...',
      AppLocales.ai.readyOpenDetails: 'Ready. Open details.',
      AppLocales.ai.needsRetry: 'Needs retry',

      // Create / details / calendar / recording (round 3)
      AppLocales.create.stagePreview: 'Preview',
      AppLocales.create.stageChoose: 'Choose',
      AppLocales.create.stageDraft: 'Draft',
      AppLocales.create.draftRefineHint:
          'Turn draft notes into clean summaries\nand action items anytime.',
      AppLocales.create.uploadModeHint:
          'Audio, video, PDFs, and documents are\norganized neatly into your chosen Space.',
      AppLocales.create.recordModeHint:
          'Live audio is transcribed and summarized\ninto a searchable note automatically.',
      AppLocales.create.noteOrUpload: 'Add Note or File',
      AppLocales.create.addNoteOrFile: 'Add Note or File',
      AppLocales.create.working: 'Working...',
      AppLocales.create.modeRecord: 'Record',
      AppLocales.create.addNow: 'Start Recording',
      AppLocales.create.uploadAndCreate: 'Upload & Summarize',
      AppLocales.create.createFromShared: 'Create From Shared',
      AppLocales.create.continueLabel: 'Continue',
      AppLocales.create.turnTasksIntoAtom: 'Save Action Plan',
      AppLocales.create.saveNote: 'Save Note',
      AppLocales.create.category: 'Space',
      AppLocales.category.title: 'Spaces',
      AppLocales.category.manage: 'Manage Spaces',
      AppLocales.category.manageSub:
          'Create Spaces to organize your meetings and notes',
      AppLocales.category.nameHint: 'Space name',
      AppLocales.category.nameExampleHint: 'e.g. Work, Product, Personal',
      AppLocales.category.add: 'Add',
      AppLocales.category.empty: 'No Spaces Yet',
      AppLocales.category.deleteTitle: 'Delete Space',
      AppLocales.category.deleteMessage:
          'Delete this Space? Your meetings, notes, and chat history will be kept.',
      AppLocales.category.created: 'Space created',
      AppLocales.category.deleted: 'Space deleted',
      AppLocales.category.quickAdd: 'New',
      AppLocales.category.createNew: 'Create New Space',
      AppLocales.category.none: 'No Space',
      AppLocales.category.selectTitle: 'Move to Space',
      AppLocales.category.updated: 'Space updated',
      AppLocales.category.rename: 'Rename Space',
      AppLocales.category.renameHint: 'Enter a new Space name',
      AppLocales.molecule.empty: 'Start Building This Space',
      AppLocales.molecule.emptySub:
          'Record a meeting, write a quick note, or upload a file here. Ask AtomicOS unlocks once your first note is saved.',
      AppLocales.molecule.ask: 'Ask About This Space',
      AppLocales.molecule.atomsCount: '@count notes',
      AppLocales.molecule.atomsCountOne: '@count note',
      AppLocales.molecule.assignSub:
          'Choose a Space for this note. You can change it anytime.',
      AppLocales.molecule.seeAll: 'See All @count Notes',
      AppLocales.molecule.inlineEmpty: 'No notes here yet',
      AppLocales.molecule.open: 'Open Space',
      AppLocales.molecule.collapse: 'Collapse',
      AppLocales.molecule.expand: 'Expand',
      AppLocales.molecule.loadFailed: 'Could not load this Space',
      AppLocales.molecule.loadFailedSub:
          'Check your connection and try again.',
      AppLocales.create.pickSourceHint:
          'Choose how you want to capture.\nEverything is saved as searchable notes.',
      AppLocales.create.sharedReviewHint:
          'Review your shared content before\nsaving it into your workspace.',
      AppLocales.create.attachedFile: 'Attached File',
      AppLocales.create.tapToBrowse: 'Tap to browse device storage',
      AppLocales.create.readyToUploadHint:
          'Ready to upload and summarize · tap to change',
      AppLocales.create.pickFileHint: 'Pick an audio file, image, or document',
      AppLocales.create.uploadLimitHint:
          'Audio up to @audioMb MB · Docs up to @docMb MB · Images up to @imageMb MB',
      AppLocales.create.pasteSharedHint: 'Paste shared text here...',
      AppLocales.create.noteFieldHint: 'Type or paste a note...',
      AppLocales.atom.setMeetingDate: 'Set Meeting Date',
      AppLocales.atom.setCategory: 'Set Space',
      AppLocales.atom.addFiles: 'Add Files',
      AppLocales.atom.addFromPhotos: 'Photos',
      AppLocales.atom.addFromPhotosSub: 'Choose an image from your Photo Library',
      AppLocales.atom.addFromFiles: 'Files',
      AppLocales.atom.addFromFilesSub:
          'Browse PDFs, documents, spreadsheets, and text files',
      AppLocales.atom.name: 'Atom name',
      AppLocales.calendar.rangeDay: 'Day',
      AppLocales.calendar.rangeWeek: 'Week',
      AppLocales.calendar.rangeMonth: 'Month',
      AppLocales.calendar.dayMon: 'MO',
      AppLocales.calendar.dayTue: 'TU',
      AppLocales.calendar.dayWed: 'WE',
      AppLocales.calendar.dayThu: 'TH',
      AppLocales.calendar.dayFri: 'FR',
      AppLocales.calendar.daySat: 'SA',
      AppLocales.calendar.daySun: 'SU',
      AppLocales.calendar.monthSchedule: 'Month schedule',
      AppLocales.calendar.scheduleFor: 'Schedule for @day',
      AppLocales.recording.noteFieldHint:
          'Jot key points - AtomicOS folds them into your summary...',
      AppLocales.recording.noteSeparateHint:
          'Saved as your manual notes. Atomic adds separate Smart Notes when you finish.',
      AppLocales.recording.transcriptPlaceholder:
          'Live transcript will appear here as you speak…',
      AppLocales.recording.badgeLive: 'LIVE',
      AppLocales.recording.badgeOff: 'OFF',
      AppLocales.recording.captionsOff: 'Live captions are off',
      AppLocales.recording.captionsEnableTitle: 'Enable live captions?',
      AppLocales.recording.captionsEnableMessage:
          'Live transcription will consume more credits while captions are on.',
      AppLocales.recording.captionsEnableConfirm: 'Enable',
      AppLocales.recording.captionsTurnOn: 'Enable Live Captions',
      AppLocales.recording.transcriptOffline:
          'Live transcript is offline - reconnect to stream it.',
      AppLocales.recording.transcriptMicNeeded:
          'Microphone permission is needed for the live transcript.',
      AppLocales.recording.transcriptOfflineRecording:
          'Live transcript is offline - the audio is still being recorded.',
      AppLocales.recording.transcriptUnavailable:
          'Live transcript is unavailable right now.',

      // Home + payment (round 4)
      AppLocales.home.greeting: 'Hello, @name!',
      AppLocales.home.weekInAtoms: 'Your Week in Review',
      AppLocales.home.recentAtoms: 'Recent Notes',
      AppLocales.home.noAtoms: 'No notes yet',
      AppLocales.home.noAtomsFilterSub: 'Try a different search or filter.',
      AppLocales.home.noAtomsEmptySub:
          'Record a meeting or create a note to get started.',
      AppLocales.home.newAtom: 'New Note',
      AppLocales.home.loadFailed: 'Could not load your workspace',
      AppLocales.home.loadFailedSub: 'Check your connection and try again.',
      AppLocales.home.askAtom: 'Ask AtomicOS',
      AppLocales.home.voiceCommand: 'Voice Command',
      AppLocales.home.holdBrainHint: 'Hold brain',
      AppLocales.home.newAtomSheetSub:
          'Choose the fastest way to capture context into AtomicOS.',
      AppLocales.home.devTools: 'Dev tools',
      AppLocales.home.debugContent: 'Content',
      AppLocales.home.debugLoading: 'Loading',
      AppLocales.home.debugEmpty: 'Empty',
      AppLocales.home.openCalendar: 'Open Calendar',
      AppLocales.home.openLiveActivity: 'Open Live Activity',
      AppLocales.home.sendTestLog: 'Send manual test log',
      AppLocales.home.testLogSent: 'Test log sent to backend',
      AppLocales.home.filterAll: 'All',
      AppLocales.home.filterNew: 'New',
      AppLocales.home.filterPersonal: 'Personal',
      AppLocales.payment.plansPricing: 'Plans & Pricing',
      AppLocales.payment.choosePlan: 'Choose Your Plan',
      AppLocales.payment.choosePlanSub:
          'Select the option that works best for you',
      AppLocales.payment.noProducts: 'No products available right now.',
      AppLocales.payment.orderHistory: 'Order History',
      AppLocales.payment.claimed: 'Claimed',
      AppLocales.payment.expiring: 'Expiring',
      AppLocales.payment.ended: 'Ended',
      AppLocales.payment.claimNow: 'Claim Now',
      AppLocales.payment.renewsOn: 'Renews automatically on @date',
      AppLocales.payment.accessUntil: 'Access remains active until @date',
      AppLocales.payment.activePlanEnabled: 'Active Plan Enabled',
      AppLocales.payment.subscribeAgain: 'Subscribe Again',
      AppLocales.payment.buyAgain: 'Buy Again',
      AppLocales.payment.purchasedOnce: 'Purchased once',
      AppLocales.payment.purchasedTimes: 'Purchased @count times',
      AppLocales.payment.buyNow: 'Buy Now',
      AppLocales.payment.paymentLabel: 'Payment',
      AppLocales.payment.paid: 'Paid',
      AppLocales.payment.checkout: 'Checkout',
      AppLocales.payment.mmpayTitle: 'Scan to Pay',
      AppLocales.payment.mmpayScanHint:
          'Scan this QR with any MMQR-enabled banking or wallet app to pay.',
      AppLocales.payment.mmpayExpiresIn: 'Expires in',
      AppLocales.payment.mmpayWaiting: 'Waiting for payment…',
      AppLocales.payment.mmpayExpired: 'This QR has expired.',
      AppLocales.payment.mmpayFailed: 'Payment failed or was canceled.',
      AppLocales.payment.mmpayGetNewQr: 'Get a New QR',
      AppLocales.payment.mmpayDownload: 'Save QR Image',
      AppLocales.payment.mmpayPoweredBy: 'Payment powered by',
      AppLocales.payment.mmpayOrderRef: 'Order Ref',
      AppLocales.payment.mmpayPaid: 'Payment received!',
      AppLocales.payment.mmpaySaved: 'QR image saved',
      AppLocales.payment.mmpaySaveFailed: 'Could not save the QR image',
      AppLocales.payment.payIn: 'Currency',
      AppLocales.payment.usdComingSoon:
          'USD payments are coming soon. Please pay in MMK for now.',
      AppLocales.payment.supportedApps: 'Supported payment apps',
      AppLocales.payment.creditsLeft: 'You have @count credits left',
      AppLocales.payment.creditsIncluded: '@count credits included',
      AppLocales.payment.creditsIncludedRecurring: '@count credits / @period',
      AppLocales.payment.estimatedMeetings: '~@duration of meetings',
      AppLocales.payment.savePercent: 'Save @amount (@percent% off)',
      AppLocales.payment.manageAppStoreRenewal:
          'Manage renewal in App Store settings.',
      AppLocales.payment.manageGooglePlayRenewal:
          'Manage renewal in Google Play settings.',
      AppLocales.payment.activeStatusBanner: '@name · @status',
      AppLocales.ai.sourcePhotoSub: 'Attach a photo',
      AppLocales.ai.sourceFilesSub: 'Attach a file',
      AppLocales.ai.attachedFile: 'Attached @name',
      AppLocales.ai.filePickerFailed: 'Could not open the file picker',
      AppLocales.home.itemsCount: '@count items in this workspace',
      AppLocales.home.molecules: 'Spaces',
      AppLocales.home.moleculesCount: '@count spaces',
      AppLocales.home.moleculesCountOne: '@count space',
      AppLocales.home.welcomeCardTitle: 'Your Workspace Is Ready',
      AppLocales.home.welcomeCardBody:
          'Start with a live recording, a quick note, or a file upload. Everything is summarized and instantly searchable.',
      AppLocales.home.welcomeCardCreditsBody:
          'You have @count free credits ready to transcribe, summarize, and explore your first captures.',
      AppLocales.home.welcomeCreditsBadge: '@count Free Credits',
      AppLocales.home.noMolecules: 'No Spaces Yet',
      AppLocales.home.noMoleculesSub:
          'Create a Space to group related meetings, notes, and files.',
      // Meetings block (top of Home) + agenda.
      AppLocales.home.meetings: 'Meetings',
      AppLocales.home.meetingsUpcoming: 'Upcoming',
      AppLocales.home.meetingsPrevious: 'Previous',
      AppLocales.home.nextUp: 'Next up',
      AppLocales.home.allDay: 'All day',
      AppLocales.home.startingSoon: 'starting soon',
      AppLocales.home.inTime: 'in @time',
      AppLocales.home.noUpcomingMeetings: 'No Upcoming Meetings',
      AppLocales.home.noUpcomingTitle: 'Your Schedule Is Clear',
      AppLocales.home.noUpcomingSub:
          'No upcoming meetings on your calendar. Start a quick recording anytime.',
      AppLocales.home.connectForMeetings: 'Connect Device Calendar',
      AppLocales.home.connectForMeetingsSub:
          'See upcoming meetings here and jump into recording with one tap.',
      AppLocales.home.noPreviousMeetings: 'No previous meetings yet',
      AppLocales.home.noPreviousTitle: 'No Recorded Meetings Yet',
      AppLocales.home.noPreviousSub:
          'Your recorded meetings, transcripts, and AI summaries will appear here.',
      AppLocales.home.writeNoteCta: 'Write a Note',
      AppLocales.home.summaryReady: 'Summary',
      AppLocales.home.processingShort: 'Processing',
      AppLocales.home.summaryFailed: 'Failed',
      AppLocales.home.failedRetryHint: 'Summary failed. Tap to retry.',
      AppLocales.home.speakersCount: '@count speakers',
      AppLocales.home.filesCount: '@count files',
      AppLocales.home.fileCountOne: '1 file',
      AppLocales.home.recordMeeting: 'Record',
      AppLocales.home.openEvent: 'Open',
      AppLocales.home.missedStartTitle:
          'Meeting started - recording isn’t running yet',
      AppLocales.home.missedStartSub:
          'Tap below to start recording now, or dismiss if you don’t need it.',
      AppLocales.home.startRecordingNow: 'Start Recording Now',
      AppLocales.home.dismiss: 'Dismiss',
      AppLocales.home.manualStartHint:
          'Manual start - tap Record when your meeting begins',
      AppLocales.home.seeAllMeetings: 'See All',
      AppLocales.home.today: 'Today',
      AppLocales.home.tomorrow: 'Tomorrow',
      AppLocales.home.yesterday: 'Yesterday',
      AppLocales.home.prep: 'Prep',
      AppLocales.home.prepTitle: 'Pre-Meeting Brief',
      AppLocales.home.prepNoHistory: 'No related past notes yet',
      AppLocales.home.prepNoHistorySub:
          'Record this meeting and AtomicOS will build context for your next sync.',
      AppLocales.home.prepLoadFailed: 'Could not load prep brief',
      AppLocales.home.prepOpenActions: 'Open Action Items',
      AppLocales.home.prepRelatedNotes: 'Related Past Notes',
      AppLocales.home.viewRecap: 'Recap',
      AppLocales.home.timelineTab: 'Timeline',
      AppLocales.home.peopleTab: 'People',
      AppLocales.home.remindersTab: 'Reminders',
      AppLocales.home.showAllDates: 'Show all',
      AppLocales.home.jumpToDate: 'Jump to date',
      AppLocales.home.noMeetingsOnDateTitle: 'No meetings on @date',
      AppLocales.home.noMeetingsOnDateSub:
          'Pick another date or tap Show all to browse upcoming events and past recordings.',
      AppLocales.home.noPeopleTitle: 'No people detected yet',
      AppLocales.home.noPeopleSub:
          'Names and speakers from your meetings will group here automatically.',
      AppLocales.home.meetingsWithCount: '@count meetings',
      AppLocales.home.meetingsWithOne: '1 meeting',
      AppLocales.home.recapWithAi: 'Recap',
      AppLocales.home.remindersActive: 'Active',
      AppLocales.home.allMeetingsLabel: 'All meetings',
      AppLocales.home.remindersCompleted: 'Completed',
      AppLocales.home.noRemindersTitle: 'No reminders yet',
      AppLocales.home.noRemindersSub:
          'Approve action items and follow-up alerts after a meeting to view or edit them here.',
      AppLocales.home.overdue: 'Overdue',
      AppLocales.home.noDueTime: 'No time set',
      AppLocales.atom.shareAction: 'Share',
      AppLocales.atom.followUpAction: 'Follow-Up',
      AppLocales.atom.actionItemsTitle: 'Action Items & Follow-Ups',
      AppLocales.atom.proposedRemindersTitle: 'Suggested Reminders',
      AppLocales.atom.proposedRemindersHint:
          'Uncheck what you don\'t need, or tap one to edit title or time.',
      AppLocales.atom.confirmReminders: 'Confirm (@count)',
      AppLocales.atom.acceptAllReminders: 'Accept All',
      AppLocales.atom.dismissAllReminders: 'Dismiss All',
      AppLocales.atom.remindersConfirmed: 'Reminders confirmed',
      AppLocales.atom.remindersDismissed: 'Reminders dismissed',
      AppLocales.atom.editReminderTitle: 'Edit Reminder',
      AppLocales.atom.reminderTitleLabel: 'Reminder',
      AppLocales.atom.reminderTimeLabel: 'Schedule time',
      AppLocales.atom.dismissReminder: 'Dismiss',
      AppLocales.atom.draftFollowUp: 'Draft Follow-Up',
      AppLocales.atom.followUpSubject: 'Subject',
      AppLocales.atom.followUpBody: 'Message',
      AppLocales.atom.copyMessage: 'Copy Message',
      AppLocales.atom.followUpCopied: 'Follow-up message copied',
      AppLocales.atom.shareNotes: 'Share',
      AppLocales.atom.copyCleanNotes: 'Copy Clean Notes',
      AppLocales.atom.cleanNotesCopied: 'Clean notes copied',
      AppLocales.atom.shareLinkTitle: 'Shareable read-only link',
      AppLocales.atom.shareLinkSub:
          'Anyone with this link can view the summary and action items.',
      AppLocales.atom.enableShareLink: 'Create Share Link',
      AppLocales.atom.copyShareLink: 'Copy Link',
      AppLocales.atom.shareLinkCopied: 'Share link copied',
      AppLocales.atom.openShareLink: 'Open in Browser',
      AppLocales.atom.revokeShareLink: 'Disable Link',
      AppLocales.atom.shareEnabled: 'Share link ready',
      AppLocales.atom.shareRevoked: 'Share link disabled',
      AppLocales.atom.shareMessage: 'Share Message',
      AppLocales.atom.revokeShareConfirmTitle: 'Disable Share Link?',
      AppLocales.atom.revokeShareConfirmMsg:
          'Anyone using this link will no longer be able to view these notes.',
      AppLocales.create.title: 'New Capture',
      AppLocales.create.heading: 'Capture Anything',
      AppLocales.create.headingSub:
          'Upload a file or turn shared text into a searchable note.',
      AppLocales.create.import: 'Import',
      AppLocales.create.openAsk: 'Open Ask AtomicOS',
      AppLocales.create.uploading: 'Uploading…',
      AppLocales.create.uploadQueuedNamed:
          'Uploading @name in the background - we\'ll notify you when it\'s done.',
      AppLocales.create.uploadsInProgress:
          '@count file(s) uploading in the background',
      AppLocales.create.captureLive: 'Capture a live conversation',
      AppLocales.create.captureLiveSub:
          'AtomicOS records, transcribes, and summarizes your meeting automatically.',
      AppLocales.create.sharedPayload: 'Shared payload',
      AppLocales.create.readyToImport: 'Ready to import',
      AppLocales.create.uploadFile: 'Upload a File',
      AppLocales.create.uploadFileSub: 'Audio, images, or documents',
      AppLocales.create.noteTitle: 'Write a Note',
      AppLocales.create.noteSub: 'Type or paste your text',
      AppLocales.create.shareTitle: 'Share from another app',
      AppLocales.create.shareSub: 'From the system share sheet',
      AppLocales.create.sharedItem: 'Shared item',
      AppLocales.create.noteDraft: 'Note draft',
      AppLocales.create.nextSteps: 'Next steps',
      AppLocales.create.generateSummary: 'Generate Summary',
      AppLocales.create.generateSummarySub: 'Create a clean executive version',
      AppLocales.create.extractTasks: 'Extract Tasks',
      AppLocales.create.extractTasksSub: 'Turn the note into next actions',
      AppLocales.create.regenerate: 'Regenerate',
      AppLocales.create.writeNoteFirst:
          'Write or paste a note in Draft first.',
      AppLocales.create.chipAudio: 'Audio',
      AppLocales.create.chipVideo: 'Video',
      AppLocales.create.chipDocuments: 'Documents',
      AppLocales.create.recordNow: 'Record Now',
      AppLocales.create.recordNowSub: 'Start capturing audio with AtomicOS',
      AppLocales.create.noteFromShare: 'Create Note From Share',
      AppLocales.create.noteFromShareSub:
          'Convert the raw text into a structured note',
      AppLocales.create.askAboutThis: 'Ask AtomicOS About This',
      AppLocales.create.askAboutThisSub:
          'Generate summary, decisions, and tasks',
      AppLocales.create.attachExisting: 'Attach to Existing Note',
      AppLocales.create.attachExistingSub:
          'Merge with a previous meeting or note',
      AppLocales.create.destination: 'Destination',
      AppLocales.create.destinationSub: 'New note from shared text',
      AppLocales.create.backendRoute: 'Backend route',
      AppLocales.create.backendRouteSub:
          'Creates via POST /v1/atoms/from-share',
      AppLocales.atom.inPlanner: 'In planner',
      AppLocales.atom.addFilesHint: 'Add files to support your meeting notes.',
      AppLocales.atom.attachmentLimitHint:
          'Images up to @imageMb MB · PDF & Docs up to @docMb MB',
      AppLocales.atom.videoNotSupported:
          'Video uploads are not supported yet. Use documents, PDFs, or images instead.',
      AppLocales.atom.fileTooLarge:
          '@name is too large (@size). Maximum allowed size is @maxMb MB.',
      AppLocales.atom.nothingHere: 'Nothing here yet',
      AppLocales.atom.pullToRetry:
          'Pull to retry the detail request and restore this workspace.',
      AppLocales.calendar.pageHeader: 'Calendar',
      AppLocales.calendar.headerSub:
          'Review upcoming sessions, then jump straight into the live workspace.',
      AppLocales.calendar.metricVisible: 'Visible',
      AppLocales.calendar.metricRange: 'Range',
      AppLocales.calendar.metricDay: 'Day',
      AppLocales.calendar.openLiveView: 'Open live view',
      AppLocales.recording.liveMeeting: 'Live meeting',
      AppLocales.recording.languageTitle: 'Recording language',
      AppLocales.recording.languageSub:
          'Used for the live transcript of this recording.',
      AppLocales.recording.languageUploadTitle: 'Transcription language',
      AppLocales.recording.languageUploadSub:
          'Used to transcribe this audio file.',
      AppLocales.recording.captionsReconnecting:
          'Reconnecting live captions - your audio is still recording.',
      AppLocales.recording.backgroundTip:
          'Audio saves locally even offline. Lock your screen or switch apps freely - keep AtomicOS open in the background.',
      AppLocales.recording.end: 'End',
      // Media
      AppLocales.media.playlistTitle: 'Playlist',
      AppLocales.media.playlistSubtitle: 'Audio, video, images & files',
      AppLocales.media.playlistEmpty: 'No media yet',
      AppLocales.media.playAll: 'Play All',
      AppLocales.media.downloadAll: 'Download All',
      AppLocales.media.downloadAllStarted: 'Started @count download(s)',
      AppLocales.media.downloadAllNone: 'Nothing new to download',
      AppLocales.media.typeAudio: 'Audio',
      AppLocales.media.typeVideo: 'Video',
      AppLocales.media.typeImage: 'Image',
      AppLocales.media.typeAttachment: 'Attachment',
      AppLocales.media.noPlayableMedia: 'No audio or video to play',
      AppLocales.media.openUnsupported: 'This file type cannot be opened here',
      AppLocales.media.openFailed: 'Unable to open this file',
      AppLocales.media.openNoViewer:
          'No app on this device can open this file type',
      AppLocales.media.download: 'Download',
      AppLocales.media.downloading: 'Downloading…',
      AppLocales.media.downloadProgress: 'Downloading… @percent%',
      AppLocales.media.downloadQueued: 'Queued',
      AppLocales.media.downloadPaused: 'Paused · @percent%',
      AppLocales.media.pauseDownload: 'Pause download',
      AppLocales.media.resumeDownload: 'Resume download',
      AppLocales.media.processing: 'Processing…',
      AppLocales.media.downloaded: 'Downloaded',
      AppLocales.media.downloadFailed: 'Download failed',
      AppLocales.media.removeDownload: 'Remove download',
      AppLocales.media.removeDownloadTitle: 'Remove download?',
      AppLocales.media.removeDownloadConfirm:
          'This removes the offline copy from this device. You can download it again later.',
      AppLocales.media.cancelDownload: 'Cancel download',
      AppLocales.media.cancelDownloadTitle: 'Cancel download?',
      AppLocales.media.cancelDownloadConfirm:
          'Progress for this download will be discarded.',
      AppLocales.media.downloadTooMany: 'Too many downloads in progress',
      AppLocales.media.downloadComplete: 'Download complete',
      AppLocales.media.downloadCompleteNamed: '@title downloaded',
      AppLocales.media.notificationChannelName: 'Media downloads',
      AppLocales.media.uploadChannelName: 'Uploads',
      AppLocales.media.uploadChannelDescription:
          'Shows the progress of files uploading in the background.',
      AppLocales.media.uploadComplete: 'Upload complete',
      AppLocales.media.uploadCompleteNamed: '@title uploaded',
      AppLocales.media.uploadFailed: 'Upload failed',
      AppLocales.media.uploading: 'Uploading',
      AppLocales.media.voiceRecording: 'Voice recording',
      AppLocales.media.uploadFailedRetry: 'Upload failed. Tap retry.',
      AppLocales.media.uploadFailedConnection:
          'Could not reach the server. Check your connection and tap retry.',
      AppLocales.media.uploadPendingAttach:
          'Saved, but attaching it to the note failed. Tap retry.',
      AppLocales.media.uploadSessionRenewed:
          'Your session expired. Tap retry to upload again.',
      AppLocales.media.uploadInterrupted:
          'Upload was interrupted. Tap retry.',
      AppLocales.media.uploadFailedTooLarge:
          'Recording file is too large for a single upload. Tap retry to compress and upload.',
      AppLocales.media.uploadFailedRejected:
          'Server rejected this file format or size. Any saved transcript is still kept.',
      AppLocales.media.recordingSavedOffline:
          'Recording saved on device and will sync when you are back online.',
      AppLocales.media.notificationChannelDescription:
          'Offline media download status',
      AppLocales.media.offlineEmptyTitle: 'No Downloaded Media',
      AppLocales.media.offlineEmptyMessage:
          'No downloaded media to open in offline mode. Connect to the internet to stream or download files for offline use.',
      AppLocales.media.removeDownloadStorageConfirm:
          'Remove "@title" from downloaded files? This will free up @size of device storage.',
      AppLocales.media.removeDownloadWithSize: 'Remove (@size)',
      AppLocales.media.freedStorage: 'Removed "@title" and freed @size.',
      AppLocales.media.downloadWithSize: 'Download (@size)',
      AppLocales.media.downloadedWithSize: 'Downloaded · @size',

      // Audio
      AppLocales.audio.title: 'Audio Playlist',
      AppLocales.audio.playAll: 'Play All',
      AppLocales.audio.nowPlaying: 'Now Playing',
      AppLocales.audio.play: 'Play',
      AppLocales.audio.pause: 'Pause',
      AppLocales.audio.next: 'Next',
      AppLocales.audio.previous: 'Previous',
      AppLocales.audio.playlistSubtitle: 'Sample Mix',
      AppLocales.audio.playbackFailed: 'Could not play this track. Try again.',
      AppLocales.audio.close: 'Close',
      AppLocales.audio.empty: 'No audio tracks yet',
      AppLocales.audio.lyrics: 'Lyrics',
      AppLocales.audio.lyricsLoading: 'Loading lyrics…',
      AppLocales.audio.lyricsUnavailable:
          'Lyrics aren\'t available for this track',
      AppLocales.audio.lyricsLoadFailed: 'Could not load lyrics. Try again.',
      AppLocales.audio.lyricsTrack: 'Lyrics track',
      AppLocales.video.title: 'Video Playlist',
      AppLocales.video.playAll: 'Play All',
      AppLocales.video.nowPlaying: 'Now Playing',
      AppLocales.video.play: 'Play',
      AppLocales.video.pause: 'Pause',
      AppLocales.video.next: 'Next',
      AppLocales.video.previous: 'Previous',
      AppLocales.video.playlistSubtitle: 'Stream videos',
      AppLocales.video.playbackFailed: 'Could not play this video. Try again.',
      AppLocales.video.close: 'Close',
      AppLocales.video.empty: 'No videos yet',
      AppLocales.video.settings: 'Settings',
      AppLocales.video.playbackSpeed: 'Playback speed',
      AppLocales.video.speedNormal: 'Normal',
      AppLocales.video.volume: 'Volume',
      AppLocales.video.subtitles: 'Subtitles',
      AppLocales.video.subtitlesOff: 'Off',
      AppLocales.video.subtitlesUnavailable:
          'No subtitle tracks are available for this video',
      AppLocales.video.captions: 'Captions',
      AppLocales.recap.title: 'Your Recap',
      AppLocales.recap.periodWeek: 'Week',
      AppLocales.recap.periodMonth: 'Month',
      AppLocales.recap.periodYear: 'Year',
      AppLocales.recap.firstNumbersTag: 'First, The Numbers',
      AppLocales.recap.meetingsLabel: '@count meetings',
      AppLocales.recap.meetingsLabelOne: '@count meeting',
      AppLocales.recap.notesLabel: '@count notes',
      AppLocales.recap.notesLabelOne: '@count note',
      AppLocales.recap.atomsLabel: '@count notes',
      AppLocales.recap.atomsLabelOne: '@count note',
      AppLocales.recap.minutesLabel: '@count minutes',
      AppLocales.recap.minutesLabelOne: '@count minute',
      AppLocales.recap.busiestDayLabel: '@day was your busiest day',
      AppLocales.recap.peopleMetLabel: 'You met @count people',
      AppLocales.recap.noPeopleYet: 'People appear as you capture meetings',
      AppLocales.recap.topThemesTag: 'Top Spaces & Topics',
      AppLocales.recap.topNeuronLabel: 'Top Space: @name (@count)',
      AppLocales.recap.topKeywordsHeading: 'Top Topics',
      AppLocales.recap.topPeopleHeading: 'People You Met',
      AppLocales.recap.emptyThemesSub:
          'Topics, Spaces, and people will appear here as you capture more meetings and notes.',
      AppLocales.recap.shareCard: 'Share',
      AppLocales.recap.copySummary: 'Copy Text',
      AppLocales.recap.copiedSummary: 'Recap copied to clipboard',
      AppLocales.recap.cardSaved: 'Recap card image saved',
      AppLocales.recap.shareFailed: 'Could not share recap card',
      AppLocales.recap.loadFailed: 'Could not load recap right now',
      AppLocales.recap.emptyTitle: 'Your Recap Starts With One Capture',
      AppLocales.recap.emptySub:
          'Record a meeting, jot a quick note, or upload a file to see your activity, themes, and momentum come alive.',
      AppLocales.recap.startFirstAtom: 'Record a Meeting',
      AppLocales.recap.createAtom: 'Capture a Note',
      AppLocales.recap.personaFreshStart: 'Fresh Slate',
      AppLocales.recap.personaConnector: 'Connector',
      AppLocales.recap.personaDeepFocus: 'Deep Diver',
      AppLocales.recap.personaSparkWriter: 'ThoughtSpark',
      AppLocales.recap.personaSteadyBuilder: 'Steady Builder',
      AppLocales.recap.promoTagline: 'Turn every meeting into clarity',
      AppLocales.recap.promoCta: 'Try @app free',
      AppLocales.recap.shareCaptionWithUrl:
          'My @period recap on @app: @metric. Try it at @url',
      AppLocales.recap.shareCaption: 'My @period recap on @app: @metric',
    },
    'my_MM': {
      // Common
      AppLocales.common.home: 'ပင်မ',
      AppLocales.common.welcomeHome: 'AtomicOS မှ ကြိုဆိုပါတယ်!',
      AppLocales.common.loading: 'ဖွင့်နေသည်...',
      AppLocales.common.ok: 'အိုကေ',
      AppLocales.common.search: 'ရှာပါ...',
      AppLocales.common.somethingWentWrong:
          'တင်ယူနေစဉ် အမှားဖြစ်ပွားပါသည်။',
      AppLocales.common.noRecordsFound: 'မှတ်တမ်း မတွေ့ပါ။',
      AppLocales.common.sourceNote: 'မှတ်စု',
      AppLocales.common.sourceUpload: 'ဖိုင်',
      AppLocales.common.sourceShare: 'မျှဝေ',
      AppLocales.common.sourceMeeting: 'အစည်းအဝေး',
      AppLocales.common.sourceUrl: 'လင့်ခ်',
      AppLocales.common.signOut: 'ထွက်မည်',
      AppLocales.common.goBack: 'နောက်သို့',
      AppLocales.common.submit: 'ပေးပို့',
      AppLocales.common.save: 'သိမ်းမည်',
      AppLocales.common.cancel: 'ပယ်ဖျက်',
      AppLocales.common.close: 'ပိတ်မည်',
      AppLocales.common.rename: 'အမည်ပြောင်း',
      AppLocales.common.delete: 'ဖျက်မည်',
      AppLocales.common.confirm: 'အတည်ပြု',
      AppLocales.common.error: 'အမှား',
      AppLocales.common.success: 'အောင်မြင်',
      AppLocales.common.warning: 'သတိပေး',
      AppLocales.common.info: 'အချက်အလက်',
      AppLocales.common.exit: 'ထွက်မည်',
      AppLocales.common.exitTitle: 'ထွက်မည်',
      AppLocales.common.exitConfirm: 'ထွက်ရန် သေချာပါသလား?',
      AppLocales.common.connectionLost: 'အော့ဖ်လိုင်း',
      AppLocales.common.connectionRestored: 'အင်တာနက် ပြန်ရပါပြီ',
      AppLocales.common.noInternet: 'အင်တာနက် မရှိပါ',
      AppLocales.common.offlineFeatureAlert:
          'အင်တာနက် မရှိပါ။ ချိတ်ဆက်ပြီး ထပ်စမ်းပါ။',
      AppLocales.common.connectionInterrupted:
          'အင်တာနက်ချိတ်ဆက်မှု ပြတ်တောက်သွားပါသည်။ လိုင်းပြန်ကောင်းသည့်အခါ ထပ်စမ်းပါ။',
      AppLocales.common.vpnHint:
          'ချိတ်ဆက်မရပါက အင်တာနက်လိုင်းပေါ်မူတည်၍ VPN ဖွင့် သို့မဟုတ် ပိတ်ကြည့်ပါ။',
      AppLocales.common.startingUp: 'စတင်နေသည်...',

      // Auth Shared
      AppLocales.auth.shared.emailLabel: 'အီးမေးလ်',
      AppLocales.auth.shared.emailHint: 'your@email.com',
      AppLocales.auth.shared.continueButton: 'ဆက်လုပ်မည်',
      AppLocales.auth.shared.useDifferentEmail: 'အခြားအီးမေးလ် သုံးမည်',
      AppLocales.auth.shared.passcodeLength:
          'စကားဝှက်သည် ဂဏန်း ၆ လုံး ဖြစ်ရမည်',
      AppLocales.auth.shared.sessionExpired:
          'အသုံးပြုချိန် ကုန်ဆုံးသွားပါပြီ။ ပြန်ဝင်ပါ။',
      AppLocales.auth.shared.sessionReplaced:
          'ဤစက်ပေါ်တွင် အသစ်ဝင်ရောက်မှုကြောင့် session အစားထိုးခံရပါသည်။',

      // Auth Initial
      AppLocales.auth.initial.title: 'AtomicOS မှ ကြိုဆိုပါသည်',
      AppLocales.auth.initial.subtitle:
          'အစည်းအဝေး၊ မှတ်စုနှင့် အကြံဉာဏ်များကို လွယ်ကူစွာ စုစည်းသိမ်းဆည်းပါ',
      AppLocales.auth.initial.continueWithGoogle: 'Google ဖြင့် ဆက်ရန်',
      AppLocales.auth.initial.or: 'သို့မဟုတ်',
      AppLocales.auth.initial.emailHelper:
          'အကောင့်ဝင်ရန် သို့မဟုတ် အသစ်ဖွင့်ရန် အီးမေးလ် ထည့်ပါ',
      AppLocales.auth.initial.invalidEmail:
          'မှန်ကန်သော အီးမေးလ် ထည့်ပါ (ဥပမာ example@domain.com)',
      AppLocales.auth.initial.checking: 'စစ်ဆေးနေဆဲ...',
      AppLocales.auth.initial.googleFailure: 'Google ဖြင့် အတည်ပြု၍ မရပါ!',
      AppLocales.auth.initial.googleTooManyAttempts:
          'အကြိမ်များလွန်းပါသည်။ @seconds စက္ကန့် စောင့်ပြီး ထပ်စမ်းပါ။',
      AppLocales.auth.initial.connectionFailed: 'ချိတ်ဆက်မှု မရပါ။ ထပ်စမ်းပါ။',
      AppLocales.auth.initial.goBack: 'နောက်သို့',

      // Auth SignIn Passcode
      AppLocales.auth.signInPasscode.title: 'လော့ဂ်အင်',
      AppLocales.auth.signInPasscode.heading: 'စကားဝှက် ထည့်ပါ',
      AppLocales.auth.signInPasscode.subtitle:
          '@email အတွက် ဂဏန်း ၆ လုံး စကားဝှက် ထည့်ပါ',
      AppLocales.auth.signInPasscode.passcodeLabel: 'စကားဝှက်',
      AppLocales.auth.signInPasscode.signingIn: 'ဝင်နေဆဲ...',
      AppLocales.auth.signInPasscode.forgotPasscodeLink:
          'စကားဝှက် မေ့နေပါသလား?',
      AppLocales.auth.signInPasscode.passcode6Digits:
          'ဂဏန်း ၆ လုံး စကားဝှက် ထည့်ပါ',
      AppLocales.auth.signInPasscode.attemptsRemaining:
          'ကျန်ကြိုးစားခွင့်: @left/@total',
      AppLocales.auth.signInPasscode.cooldownMessage:
          'စကားဝှက် မှားလွန်းပါသည်။ @seconds စက္ကန့် စောင့်ပါ။',
      AppLocales.auth.signInPasscode.tryAgainIn:
          '@seconds⁠s အကြာတွင် ထပ်စမ်းပါ',
      AppLocales.auth.signInPasscode.signInFailed:
          'လော့ဂ်အင် မအောင်မြင်ပါ။ ထပ်စမ်းပါ။',

      // Auth SignUp Passcode Create
      AppLocales.auth.signUpPasscodeCreate.title: 'အကောင့်ဖွင့်မည်',
      AppLocales.auth.signUpPasscodeCreate.heading: 'စကားဝှက် သတ်မှတ်ပါ',
      AppLocales.auth.signUpPasscodeCreate.subtitle:
          'လော့ဂ်အင်ဝင်ရန် ဤဂဏန်း ၆ လုံး စကားဝှက်ကို သုံးပါမည်',
      AppLocales.auth.signUpPasscodeCreate.googleHeading: 'နောက်ဆုံးအဆင့်',
      AppLocales.auth.signUpPasscodeCreate.googleSubtitle:
          'Google အကောင့်ဖွင့်ရန် စကားဝှက် သတ်မှတ်အတည်ပြုပါ',
      AppLocales.auth.signUpPasscodeCreate.instruction:
          'အကောင့်သို့ အမြန်ဝင်ရန် ဤကုဒ်ကို သုံးပါမည်။',

      // Auth SignUp Passcode Confirm
      AppLocales.auth.signUpPasscodeConfirm.title: 'စကားဝှက် အတည်ပြုပါ',
      AppLocales.auth.signUpPasscodeConfirm.heading: 'စကားဝှက် အတည်ပြုပါ',
      AppLocales.auth.signUpPasscodeConfirm.fieldLabel:
          'ဂဏန်း ၆ လုံး စကားဝှက် ထပ်ရိုက်ပါ',
      AppLocales.auth.signUpPasscodeConfirm.subtitle: 'စကားဝှက်ကို အတည်ပြုပါ။',
      AppLocales.auth.signUpPasscodeConfirm.confirm: 'အတည်ပြု',
      AppLocales.auth.signUpPasscodeConfirm.changePasscode:
          'စကားဝှက် ပြောင်းမည်',
      AppLocales.auth.signUpPasscodeConfirm.passcodesMismatch:
          'စကားဝှက်များ မကိုက်ညီပါ',
      AppLocales.auth.signUpPasscodeConfirm.sendingCode: 'ကုဒ် ပို့နေဆဲ...',

      // Auth SignUp Info
      AppLocales.auth.signUpInfo.title: 'ပရိုဖိုင် ဖြည့်ပါ',
      AppLocales.auth.signUpInfo.heading: 'သင့်အကြောင်း ပြောပြပါ',
      AppLocales.auth.signUpInfo.fullNameLabel: 'အမည်',
      AppLocales.auth.signUpInfo.fullNameHint: 'မောင်မောင်',
      AppLocales.auth.signUpInfo.usernameLabel: 'အသုံးပြုသူအမည်',
      AppLocales.auth.signUpInfo.usernameHint: 'maung_maung',
      AppLocales.auth.signUpInfo.createAccountButton: 'အကောင့်ဖွင့်မည်',
      AppLocales.auth.signUpInfo.creatingAccount: 'အကောင့် ဖွင့်နေဆဲ...',
      AppLocales.auth.signUpInfo.enterFullName: 'အမည် ထည့်ပါ',
      AppLocales.auth.signUpInfo.fullNameMaxLength:
          'နာမည် အများဆုံး အလုံး ၅၀ သာ ဖြစ်ရပါမည်',
      AppLocales.auth.signUpInfo.fullNameForbiddenChars:
          'နာမည်တွင် ခွင့်မပြုသော စာလုံးများ (<, >, :, ;, ?) မပါဝင်ရပါ',
      AppLocales.auth.signUpInfo.usernameMinLength:
          'Username အနည်းဆုံး ၃ လုံး ရှိရမည်',
      AppLocales.auth.signUpInfo.usernameMaxLength:
          'Username အများဆုံး အလုံး ၃၀ သာ ဖြစ်ရမည်',
      AppLocales.auth.signUpInfo.usernameCharset:
          'Username တွင် စာလုံး၊ ဂဏန်းနှင့် _ သာ ရပါမည်',
      AppLocales.auth.signUpInfo.registrationFailed: 'အကောင့်ဖွင့်၍ မရပါ',

      // Auth Confirm Email
      AppLocales.auth.confirmEmail.title: 'အီးမေးလ် အတည်ပြုပါ',
      AppLocales.auth.confirmEmail.heading: 'အီးမေးလ်ကို အတည်ပြုပါ',
      AppLocales.auth.confirmEmail.subtitle:
          '@email သို့ ဂဏန်း ၆ လုံး ကုဒ် ပို့ထားပါသည်',
      AppLocales.auth.confirmEmail.confirmCodeButton: 'ကုဒ် အတည်ပြုမည်',
      AppLocales.auth.confirmEmail.verifying: 'အတည်ပြုနေဆဲ...',
      AppLocales.auth.confirmEmail.resendCode: 'ကုဒ် ပြန်ပို့မည်',
      AppLocales.auth.confirmEmail.resendCodeIn:
          '@seconds⁠s အတွင်း ပြန်ပို့နိုင်သည်',
      AppLocales.auth.confirmEmail.enter6DigitCode: 'ဂဏန်း ၆ လုံး ကုဒ် ထည့်ပါ',
      AppLocales.auth.confirmEmail.verificationFailed:
          'အတည်ပြုမှု မအောင်မြင်ပါ',
      AppLocales.auth.confirmEmail.sendCodeFailed: 'အတည်ပြုကုဒ် ပို့၍မရပါ',

      // Auth Forgot Passcode
      AppLocales.auth.forgotPasscode.title: 'စကားဝှက် မေ့နေပါသလား',
      AppLocales.auth.forgotPasscode.subtitle:
          'အီးမေးလ်ထည့်ပါ။ စကားဝှက် လင့်ခ် ပို့ပေးပါမည်။',
      AppLocales.auth.forgotPasscode.sendResetLink: 'လင့်ခ် ပို့မည်',
      AppLocales.auth.forgotPasscode.resendLinkIn:
          '@seconds⁠s အတွင်း လင့်ခ် ပြန်ပို့နိုင်သည်',
      AppLocales.auth.forgotPasscode.sending: 'ပို့နေဆဲ...',
      AppLocales.auth.forgotPasscode.backToSignIn: 'လော့ဂ်အင်သို့ ပြန်သွားမည်',
      AppLocales.auth.forgotPasscode.resetFailed: 'လမ်းညွှန်ချက် ပို့၍မရပါ',

      // Settings
      AppLocales.setting.settings: 'ဆက်တင်များ',
      AppLocales.setting.preferences: 'အထွေထွေ',
      AppLocales.setting.workspace: 'အလုပ်ခွင်',
      AppLocales.setting.theme: 'အပြင်အဆင်',
      AppLocales.setting.themeDark: 'အမှောင်',
      AppLocales.setting.themeLight: 'အလင်း',
      AppLocales.setting.language: 'ဘာသာစကား',
      AppLocales.setting.integrations: 'ချိတ်ဆက်မှုများ',
      AppLocales.setting.account: 'အကောင့်',
      AppLocales.setting.logoutConfirmation: 'ထွက်ရန် သေချာပါသလား?',
      AppLocales.setting.appInfo: 'အက်ပ် အချက်အလက်',
      AppLocales.setting.confirmDelete: 'ဖျက်မည်',
      AppLocales.setting.confirmClear: 'ရှင်းမည်',
      AppLocales.setting.clearHistoryTitle: 'မှတ်တမ်းရှင်း',
      AppLocales.setting.clearHistoryConfirmMsg:
          'ဤစကားဝိုင်းရှိ မက်ဆေ့ဂျ်များ အားလုံး အပြီးဖျက်ပါမည်။',
      AppLocales.setting.deleteRoomTitle: 'အခန်းဖျက်',
      AppLocales.setting.deleteRoomConfirmMsg:
          'ဤအခန်းနှင့် မက်ဆေ့ဂျ်များ အားလုံး အပြီးဖျက်ပါမည်။',
      AppLocales.setting.cancelSubTitle: 'စာရင်းသွင်း ပယ်ဖျက်',
      AppLocales.setting.cancelSubConfirmMsg:
          'ကာလကုန်သည်အထိ စာရင်းသွင်းမှု ဆက်လက်သုံးနိုင်ပါမည်။',

      // AI
      AppLocales.ai.title: 'AI လက်ထောက်',
      AppLocales.ai.rooms: 'စကားဝိုင်းများ',
      AppLocales.ai.newChat: 'စကားဝိုင်းသစ်',
      AppLocales.ai.newChatInSpace: '@name တွင် စကားဝိုင်းသစ်',
      AppLocales.ai.defaultGreeting:
          'မင်္ဂလာပါ! ကျွန်တော်သည် AI လက်ထောက် ဖြစ်ပါသည်။ ဘာများ ကူညီပေးရမလဲ?',
      AppLocales.ai.messagesCount: '@count စောင်',
      AppLocales.ai.listen: 'နားထောင်',
      AppLocales.ai.cancelListening: 'ရပ်မည်',
      AppLocales.ai.voiceCommandListening: 'နားထောင်နေသည်...',
      AppLocales.ai.voiceCommandUnderstanding: 'နားလည်အောင် စိစစ်နေသည်...',
      AppLocales.ai.voiceCommandHint:
          '၃ စက္ကန့်ရပ်၊ "Atom go" ပြော သို့မဟုတ် ပို့ခလုတ်နှိပ်ပါ။',
      AppLocales.ai.voiceMaxDurationReached:
          '၂ မိနစ် ပြည့်သွားပါပြီ။ ဆက်ပြောရန် မိုက်ခရိုဖုန်းကို ထပ်နှိပ်ပါ။',
      AppLocales.ai.voiceAppendHint: 'အသံဖြင့် ထပ်ထည့်မည်',
      AppLocales.ai.thinking: 'AtomicOS စဉ်းစားနေသည်…',
      AppLocales.ai.actionItems: 'လုပ်ဆောင်ရန်',
      AppLocales.ai.typeMessage: 'မက်ဆေ့ဂျ် ရေးပါ...',
      AppLocales.ai.send: 'ပို့မည်',
      AppLocales.ai.composerHint: 'AtomicOS ကို စာရေးပါ…',
      AppLocales.ai.retry: 'ထပ်စမ်းမည်',
      AppLocales.ai.searchAtomsHint: 'အစည်းအဝေး၊ မှတ်စု သို့မဟုတ် လူများ ရှာပါ…',
      AppLocales.ai.attachSheetTitle: 'သင့်မက်ဆေ့ဂျ်နှင့် တွဲပါ',
      AppLocales.ai.sourceAtomSub: 'အစည်းအဝေး သို့မဟုတ် မှတ်စုတစ်ခု ပူးတွဲမေးပါ',
      AppLocales.ai.usingAsContext: '"@name" ကို context အဖြစ် သုံးမည်',
      AppLocales.ai.usingMoleculeAsContext:
          '"@name" Space တစ်ခုလုံးကို context အဖြစ် သုံးမည်',
      AppLocales.ai.selected: 'ရွေးထားသည်',
      AppLocales.ai.processing: 'AI စဉ်းစားနေဆဲ...',
      AppLocales.ai.clearHistory: 'မှတ်တမ်းရှင်း',
      AppLocales.ai.micPermissionTitle: 'မိုက်ခရိုဖုန်း ခွင့်ပြုချက် လိုအပ်သည်',
      AppLocales.ai.micPermissionMessage:
          'အသံဖြင့် ရိုက်ထည့်ရန် မိုက်ခရိုဖုန်း ခွင့်ပြုချက် လိုအပ်ပါသည်။ Settings မှ ဖွင့်ပေးပါ။',
      AppLocales.ai.openSettings: 'Settings ဖွင့်မည်',
      AppLocales.ai.askSourcePhoto: 'ဓာတ်ပုံ',
      AppLocales.ai.askSourceFiles: 'ဖိုင်များ',
      AppLocales.ai.askSourceAtom: 'မှတ်စု ထည့်မည်',
      AppLocales.ai.askSourceMolecule: 'Space ထည့်မည်',
      AppLocales.ai.sourceMoleculeSub: 'Space တစ်ခုလုံးအပေါ် မေးမြန်းပါ',
      AppLocales.ai.aiSendMessageFailed: 'မက်ဆေ့ဂျ် ပို့၍မရပါ',
      AppLocales.ai.aiResponseFailed: 'AI အဖြေ မရပါ',
      AppLocales.ai.aiHistoryCleared: 'မှတ်တမ်း ရှင်းပြီးပါပြီ',
      AppLocales.ai.aiClearHistoryFailed: 'မှတ်တမ်း ရှင်း၍မရပါ',
      AppLocales.ai.aiStartRecordingFailed: 'အသံဖမ်း၍ မရပါ',
      AppLocales.ai.aiTranscriptionFailed: 'အသံကို စာသားပြောင်း၍ မရပါ',
      AppLocales.ai.aiTtsFailed: 'အသံဖွင့်၍ မရပါ',
      AppLocales.ai.aiTtsEmpty: 'ဖွင့်ရန် စာသားမရှိပါ',
      AppLocales.ai.keyPoints: 'အဓိကအချက်များ',
      AppLocales.ai.risks: 'အန္တရာယ်များ',
      AppLocales.ai.spacesAndChats: 'Spaces နှင့် စကားဝိုင်း',
      AppLocales.ai.generalAllSpaces: 'Space အားလုံးရှာမည်',
      AppLocales.ai.generalSpaceName: 'အထွေထွေ',
      AppLocales.ai.searchChatsSpaces: 'Space / စကားဝိုင်း ရှာရန်...',
      AppLocales.ai.loadMoreChats: 'ထပ်ပြရန်',
      AppLocales.ai.newSpace: 'Space သစ်',
      AppLocales.ai.moveToSpace: 'Space ပြောင်းရန်',
      AppLocales.ai.noChatsInSpace: 'ဤ Space တွင် စကားဝိုင်းမရှိသေးပါ',
      AppLocales.ai.spaceNameHint: 'ဥပမာ - Q4 စီမံကိန်း',
      AppLocales.ai.spacesCount: 'Spaces (@count)',
      AppLocales.ai.chatsCount: 'စကားဝိုင်း @count ခု',
      AppLocales.ai.renameChatHint: 'စကားဝိုင်းအမည် ထည့်ပါ',

      // Feedback
      AppLocales.feedback.title: 'အကြံပြုချက်',
      AppLocales.feedback.description:
          'AtomicOS ပိုမိုကောင်းမွန်စေရန် သင့်အကြံပြုချက်ကို ကြိုဆိုပါသည်။',
      AppLocales.feedback.rateExperience: 'အဆင့်သတ်မှတ်ပါ (၁ - ၁၀)',
      AppLocales.feedback.tellUsMore: 'သင့်အကြံပြုချက် ရေးပါ',
      AppLocales.feedback.placeholder:
          'ချို့ယွင်းချက်၊ အကြံပြုချက် သို့မဟုတ် စိတ်ကူးသစ်များ ရေးသားနိုင်ပါသည်။',
      AppLocales.feedback.submit: 'ပေးပို့မည်',
      AppLocales.feedback.submitting: 'ပို့နေဆဲ...',
      AppLocales.feedback.successMessage: 'အကြံပြုချက်အတွက် ကျေးဇူးတင်ပါသည်!',
      AppLocales.feedback.ratingNeedsWork: 'ပြင်ရန်လို',
      AppLocales.feedback.ratingCouldBeBetter: 'သင့်တင့်',
      AppLocales.feedback.ratingNeutral: 'သာမန်',
      AppLocales.feedback.ratingGood: 'ကောင်းမွန်',
      AppLocales.feedback.ratingExceptional: 'အထူးကောင်း!',
      AppLocales.feedback.ratingLow: '@value (နိမ့်)',
      AppLocales.feedback.ratingHigh: '@value (မြင့်)',

      // Payment
      AppLocales.payment.title: 'ငွေပေးချေမှု',
      AppLocales.payment.subscriptions: 'စာရင်းသွင်း',
      AppLocales.payment.purchases: 'ဝယ်ယူမှုများ',
      AppLocales.payment.upgradePlan: 'အဆင့်မြှင့်',
      AppLocales.payment.active: 'သုံးစွဲဆဲ',
      AppLocales.payment.canceled: 'ပယ်ဖျက်ပြီး',
      AppLocales.payment.cancelSubscription: 'ပယ်ဖျက်မည်',
      AppLocales.payment.resumeSubscription: 'ပြန်စမည်',
      AppLocales.payment.subscribeNow: 'စာရင်းသွင်း',
      AppLocales.payment.successTitle: 'ငွေပေးချေမှု အောင်မြင်!',
      AppLocales.payment.successDesc:
          'ငွေပေးချေမှု ပြီးမြောက်ပြီး ဝန်ဆောင်မှု စတင်သုံးနိုင်ပါပြီ။',
      AppLocales.payment.cancelTitle: 'ငွေပေးချေမှု ပယ်ဖျက်ပြီး',
      AppLocales.payment.cancelDesc:
          'ငွေပေးချေမှု ပယ်ဖျက်လိုက်ပြီး မည်သည့်ငွေမှ မဖြတ်တောက်ပါ။',
      AppLocales.payment.promoCode: 'ပရိုမိုကုဒ်',
      AppLocales.payment.promoCodeHint: 'ဥပမာ - SAVE20',
      AppLocales.payment.apply: 'သုံးမည်',
      AppLocales.payment.remove: 'ဖယ်မည်',
      AppLocales.payment.couponApplied: 'ကူပွန် ထည့်ပြီး',
      AppLocales.payment.discount: 'လျှော့စျေး',
      AppLocales.payment.totalDue: 'ကျသင့်ငွေ',
      AppLocales.payment.claimFreeAccess: 'အခမဲ့ ရယူ',
      AppLocales.payment.proceedToCheckout: 'ငွေပေးချေမည်',
      AppLocales.payment.free: 'အခမဲ့',
      AppLocales.payment.orderSummary: 'အော်ဒါ အကျဉ်းချုပ်',
      AppLocales.payment.discountApplied:
          '@discount လျှော့စျေး ထည့်သွင်းပြီးပါပြီ',
      AppLocales.payment.accessGranted:
          'အသုံးပြုခွင့် အောင်မြင်စွာ ပေးအပ်ပြီးပါပြီ!',
      AppLocales.payment.invalidCheckout:
          'ငွေပေးချေမှု တုံ့ပြန်ချက် မမှန်ကန်ပါ',
      AppLocales.payment.checkoutFailed: 'ငွေပေးချေမှု မအောင်မြင်ပါ: @error',
      AppLocales.payment.cancelFailed: 'စာရင်းသွင်းမှု ပယ်ဖျက်ရန် မအောင်မြင်ပါ',
      AppLocales.payment.resumeFailed: 'စာရင်းသွင်းမှု ပြန်စရန် မအောင်မြင်ပါ',
      AppLocales.payment.couponValidationFailed:
          'ကူပွန် စစ်ဆေးရန် မအောင်မြင်ပါ: @error',
      AppLocales.payment.retryCheckout: 'ထပ်မံကြိုးစားမည်',
      AppLocales.payment.openInBrowser: 'ဘရောက်ဇာတွင် ဖွင့်မည်',
      AppLocales.payment.noPurchases: 'ဝယ်ယူမှု မှတ်တမ်း မရှိသေးပါ',
      AppLocales.payment.noPurchasesSub:
          'အော်ဒါတစ်ခု ပြီးမြောက်သည်နှင့် သင့်အစီအစဉ်နှင့် ခရက်ဒစ် ဝယ်ယူမှုများ ဤနေရာတွင် ပေါ်လာပါမည်။',
      AppLocales.payment.explorePlans: 'အစီအစဉ်များ ကြည့်မည်',
      AppLocales.payment.noProductsSub:
          'အစီအစဉ်အသစ်များ မကြာမီ ပေါ်လာပါမည်။ ပြန်လည်စစ်ဆေးရန် အောက်သို့ ဆွဲချပါ သို့မဟုတ် နှိပ်ပါ။',
      AppLocales.payment.refreshPlans: 'ပြန်လည်စစ်ဆေးမည်',
      AppLocales.payment.enterCouponCode: 'ကူပွန်ကုဒ် ထည့်ပါ',
      AppLocales.payment.couponMinLength:
          'ကူပွန်ကုဒ်သည် အနည်းဆုံး စာလုံး/ဂဏန်း ၆ လုံး ရှိရမည်',
      AppLocales.payment.endOfPeriod: 'ငွေပေးချေမှု ကာလအကုန်',
      AppLocales.payment.statusPending: 'စောင့်ဆိုင်းနေသည်',
      AppLocales.payment.statusFailed: 'မအောင်မြင်ပါ',
      AppLocales.payment.payWithStore: '@store ဖြင့် ပေးချေမည်',

      // Payment - IAP
      AppLocales.payment.iap.failed: 'အက်ပ်တွင်း ဝယ်ယူမှု မအောင်မြင်ပါ',
      AppLocales.payment.iap.verifySuccess:
          'ဝယ်ယူမှု အတည်ပြုခြင်း အောင်မြင်ပါသည်!',
      AppLocales.payment.iap.verifyFailed:
          'ဆာဗာဖြင့် ဝယ်ယူမှု အတည်ပြုရန် မအောင်မြင်ပါ',
      AppLocales.payment.iap.disabled:
          'အက်ပ်တွင်း ဝယ်ယူမှုများကို လက်ရှိတွင် ပိတ်ထားပါသည်',
      AppLocales.payment.iap.storeUnavailable:
          'ဤစက်တွင် App Store / Google Play အသုံးပြု၍ မရပါ',
      AppLocales.payment.iap.productNotFound:
          'ထုတ်ကုန် "@id" အား စတိုးတွင် ရှာမတွေ့ပါ',
      AppLocales.payment.iap.initiateFailed:
          'ဝယ်ယူမှု စတင်ရန် မအောင်မြင်ပါ: @error',
      AppLocales.payment.iap.restoringPurchases:
          'ယခင် ဝယ်ယူမှုများကို ပြန်လည်ရယူနေပါသည်... ကျေးဇူးပြု၍ စောင့်ပါ',
      AppLocales.payment.iap.restoreFailed:
          'ဝယ်ယူမှုများ ပြန်လည်ရယူရန် မအောင်မြင်ပါ: @error',
      AppLocales.payment.iap.serviceUnavailable:
          'အက်ပ်တွင်း ဝယ်ယူမှု ဝန်ဆောင်မှုကို အသုံးပြု၍ မရပါ',

      // User
      AppLocales.user.profile: 'ပရိုဖိုင်',
      AppLocales.user.changeAvatar: 'ပုံပြောင်းမည်',
      AppLocales.user.avatarHint: 'ပရိုဖိုင်ပုံ အသစ်တင်ပါ (PNG, JPG, WebP)',
      AppLocales.user.selectImage: 'ပုံရွေးပါ',
      AppLocales.user.uploadAvatar: 'ပုံတင်မည်',
      AppLocales.user.takePhoto: 'ကင်မရာ',
      AppLocales.user.chooseFromGallery: 'ပြခန်းမှ ရွေးရန်',
      AppLocales.user.cameraPermissionTitle: 'ကင်မရာ ခွင့်ပြုချက် လိုအပ်သည်',
      AppLocales.user.cameraPermissionMessage:
          'ပရိုဖိုင်ပုံ ရိုက်ရန် ကင်မရာ ခွင့်ပြုချက် လိုအပ်သည်။ Settings တွင် ဤအက်ပ်အတွက် ဖွင့်ပါ။',
      AppLocales.user.photosPermissionTitle:
          'ဓာတ်ပုံပြခန်း ခွင့်ပြုချက် လိုအပ်သည်',
      AppLocales.user.photosPermissionMessage:
          'ပရိုဖိုင်ပုံ ရွေးရန် ဓာတ်ပုံပြခန်း ခွင့်ပြုချက် လိုအပ်သည်။ Settings တွင် ဤအက်ပ်အတွက် ဖွင့်ပါ။',
      AppLocales.user.uploadAvatarFailed: 'ပရိုဖိုင်ပုံ တင်၍ မရပါ',
      AppLocales.user.updateSuccess: 'ပရိုဖိုင် သိမ်းပြီးပါပြီ',
      AppLocales.user.updateFailed: 'ပရိုဖိုင် ပြင်၍ မရပါ',
      AppLocales.user.accountInfo: 'အကောင့် အချက်အလက်',
      AppLocales.user.roles: 'ရာထူးများ',
      AppLocales.user.permissions: 'ခွင့်ပြုချက်များ',
      AppLocales.user.deleteAccount: 'အကောင့်ဖျက်မည်',
      AppLocales.user.deleteConfirmTitle: 'အကောင့်ဖျက်ရန် အတည်ပြုပါ',
      AppLocales.user.deleteConfirmMessage:
          'သင့်အကောင့်ကို ဖျက်ရန် သေချာပါသလား? ဤအီးမေးလ်ဖြင့် အကောင့်အသစ် ပြန်လည်ဖွင့်၍ ရတော့မည် မဟုတ်ပါ။ အကူအညီ လိုအပ်ပါက သို့မဟုတ် အကောင့်ပြန်ဖွင့်လိုပါက @email သို့ ဆက်သွယ်ပါ။',
      AppLocales.user.deleteSuccess: 'အကောင့်ကို အောင်မြင်စွာ ဖျက်ပြီးပါပြီ',
      AppLocales.user.deleteFailed: 'အကောင့်ဖျက်ရန် မအောင်မြင်ပါ',

      // Notification
      AppLocales.notification.title: 'အသိပေးချက်များ',
      AppLocales.notification.all: 'အားလုံး',
      AppLocales.notification.unread: 'မဖတ်ရသေး',
      AppLocales.notification.read: 'ဖတ်ပြီး',
      AppLocales.notification.markAllAsRead: 'အားလုံး ဖတ်ပြီး',
      AppLocales.notification.markAsRead: 'ဖတ်ပြီး',
      AppLocales.notification.empty: 'အသိပေးချက် မရှိသေးပါ',
      AppLocales.notification.emptyAllTitle: 'အားလုံး ဖတ်ပြီးပါပြီ',
      AppLocales.notification.emptyAllSub:
          'အစည်းအဝေး အနှစ်ချုပ်များ၊ မျှဝေမှတ်စုများနှင့် သတိပေးချက်များ ဤနေရာတွင် ပေါ်လာပါမည်။',
      AppLocales.notification.emptyUnreadTitle: 'မဖတ်ရသေးသော အသိပေးချက် မရှိပါ',
      AppLocales.notification.emptyUnreadSub:
          'သင့်အဝင်စာများ အားလုံးကို ဖတ်ရှုပြီးပါပြီ။',
      AppLocales.notification.emptyReadTitle: 'ဖတ်ပြီးသော အသိပေးချက် မရှိသေးပါ',
      AppLocales.notification.emptyReadSub:
          'သင်ဖွင့်ကြည့်ပြီးသော အသိပေးချက်များ ဤနေရာတွင် ပေါ်လာပါမည်။',
      AppLocales.notification.loadMore: 'ထပ်ကြည့်',
      AppLocales.notification.deleted: 'ဖျက်ပြီး',
      AppLocales.notification.deleteTitle: 'အသိပေးချက် ဖျက်မလား?',
      AppLocales.notification.deleteConfirm:
          'ဤအသိပေးချက်ကို ဖျက်ရန် သေချာပါသလား? ပြန်ယူ၍မရပါ။',
      AppLocales.notification.failedToLoad: 'အသိပေးချက် ဖွင့်၍မရပါ',
      AppLocales.notification.viewAll: 'အားလုံးကြည့်',
      AppLocales.notification.today: 'ယနေ့',
      AppLocales.notification.yesterday: 'မနေ့က',
      AppLocales.notification.webOnlyTitle: 'AtomicOS Web တွင် ရနိုင်သည်',
      AppLocales.notification.webOnlyMessage:
          'ဤအပြောင်းအလဲကို AtomicOS Web admin portal တွင် စီမံထားသည်။ အသေးစိတ်ကို ထိုနေရာတွင် ကြည့်ပါ။',
      AppLocales.notification.webOnlyConfirm: 'နားလည်ပါပြီ',
      AppLocales.notification.externalTitle: 'ပြင်ပ ဝဘ်ဆိုက်ကို ဖွင့်မလား?',
      AppLocales.notification.externalMessage:
          'ဤလင့်ခ်သည် AtomicOS မှထွက်ပြီး browser တွင် ဖွင့်ပါမည်။',
      AppLocales.notification.externalConfirm: 'ဆိုက် ဖွင့်',
      AppLocales.notification.openLink: 'လင့်ခ်ဖွင့်',
      AppLocales.notification.readMore: 'ထပ်ဖတ်ရန်',
      AppLocales.notification.timeJustNow: 'ယခုလေးတင်',
      AppLocales.notification.timeMinutesAgo: '@count မိနစ်အကြာ',
      AppLocales.notification.timeHoursAgo: '@count နာရီအကြာ',
      AppLocales.notification.timeDaysAgo: '@count ရက်အကြာ',

      // Update
      AppLocales.update.title: 'အက်ပ်ကို အပ်ဒိတ်လုပ်မလား?',
      AppLocales.update.message: 'အက်ပ်ဗားရှင်း အသစ် ရရှိပါသည်။',
      AppLocales.update.prompt: 'ယခု အပ်ဒိတ်လုပ်လိုပါသလား?',
      AppLocales.update.update: 'ယခု အပ်ဒိတ်',
      AppLocales.update.later: 'နောက်မှ',

      // Atom
      AppLocales.atom.title: 'မှတ်တမ်း',
      AppLocales.atom.summary: 'အနှစ်ချုပ်',
      AppLocales.atom.transcript: 'စာသား',
      AppLocales.atom.note: 'မှတ်စု',
      AppLocales.atom.assets: 'ဖိုင်များ',
      AppLocales.atom.noSummary: 'အနှစ်ချုပ် မရှိသေး',
      AppLocales.atom.noTranscript: 'စာသား မရှိသေး',
      AppLocales.atom.noNote: 'မှတ်စု ရေးပါ',
      AppLocales.atom.noNoteSub:
          'အဓိကအချက်များ၊ ဆုံးဖြတ်ချက်များ သို့မဟုတ် နောက်ဆက်တွဲ မှတ်သားချက်များကို အချိန်မရွေး ရေးသားနိုင်ပါသည်။',
      AppLocales.atom.notePlaceholder:
          'မှတ်စုများ၊ အဓိကအချက်များ ရေးသားပါ...',
      AppLocales.atom.addNote: 'မှတ်စု ထည့်ရန်',
      AppLocales.atom.editNote: 'မှတ်စု ပြင်ရန်',
      AppLocales.atom.smartNotes: 'စမတ်မှတ်စု',
      AppLocales.atom.smartNotesAuto: 'အလိုအလျောက်',
      AppLocales.atom.yourNotes: 'သင့်မှတ်စု',
      AppLocales.atom.smartNotesHint:
          'စမတ်မှတ်စုကို အလိုအလျောက်ထုတ်ပေးသည်။ သင့်မှတ်စုကို မဖျက်ဘဲ သီးခြားသိမ်းထားသည်။',
      AppLocales.atom.smartNotesEditHint:
          'သင့်မှတ်စုတွင်သာ သိမ်းမည်။ စမတ်မှတ်စုများ မပြောင်းလဲပါ။',
      AppLocales.atom.smartNotesGenerating:
          'အနှစ်ချုပ်နှင့်အတူ အချက်တိုများ ထုတ်နေသည်...',
      AppLocales.atom.smartNotesCopied: 'စမတ်မှတ်စု ကူးယူပြီး',
      AppLocales.atom.noteSaved: 'မှတ်စု သိမ်းပြီးပါပြီ',
      AppLocales.atom.noteSaveFailed: 'မှတ်စု သိမ်း၍ မရပါ',
      AppLocales.atom.noAssets: 'ဖိုင် မရှိသေးပါ',
      AppLocales.atom.loadFailed: 'ဤမှတ်တမ်းကို ရယူ၍မရပါ',
      AppLocales.atom.retry: 'ထပ်စမ်းမည်',
      AppLocales.atom.copiedToClipboard: 'ကလစ်ဘုတ်သို့ ကူးယူပြီးပါပြီ',
      AppLocales.atom.copy: 'ကူးယူမည်',
      AppLocales.atom.deleteAtom: 'မှတ်စု ဖျက်',
      AppLocales.atom.deleteTitle: 'ဤမှတ်စု ဖျက်မလား?',
      AppLocales.atom.deleteConfirmMsg:
          '“@title” ကို အပြီး ဖယ်ရှားပါမည်။ ပြန်ယူ၍ မရနိုင်ပါ။',
      AppLocales.atom.deleted: 'ဖျက်ပြီး',
      AppLocales.atom.deleteFailed: 'ဤမှတ်တမ်းကို ဖျက်၍ မရပါ',
      AppLocales.atom.processingTitle: 'အစည်းအဝေးကို အနှစ်ချုပ်နေသည်',
      AppLocales.atom.processingSub:
          'သင့်အသံမှ အနှစ်ချုပ်နှင့် စကားပြောစာသားကို AtomicOS ဖန်တီးနေသည်။ စောင့်နေစဉ် ဖွင့်နားနိုင်သလို မှတ်စု ထည့်နိုင်ပါသည်။',
      AppLocales.atom.processingStagePreparing: 'အသံဖိုင် ပြင်ဆင်နေသည်…',
      AppLocales.atom.processingStageTranscribing:
          'စကားပြောစာသားနှင့် ပြောသူများကို ခွဲခြားနေသည်…',
      AppLocales.atom.processingStageSummarizing:
          'အနှစ်ချုပ်နှင့် သတိပေးချက်များ ရေးသားနေသည်…',
      AppLocales.atom.processingEtaMins: 'ခန့်မှန်း ~@mins မိနစ် ကျန်သေးသည်',
      AppLocales.atom.processingEtaSoon: 'မကြာမီ ပြီးစီးတော့မည်',
      AppLocales.atom.processingSafeToLeave:
          'အက်ပ်မှ ထွက်ထားနိုင်ပါသည် - အနှစ်ချုပ် ပြီးစီးသည်နှင့် ချက်ချင်း အသိပေးပါမည်။',
      AppLocales.atom.failedTitle: 'လုပ်ဆောင်မှု မပြီးမြောက်ပါ',
      AppLocales.atom.failedSub:
          'သင့်အသံဖိုင် ရှိနေသေးပါသည်။ AI အနှစ်ချုပ် ထပ်မံလုပ်ဆောင်ရန် Retry ကို နှိပ်ပါ။',
      AppLocales.atom.failedCreditsTitle: 'အနှစ်ချုပ်ရန် ခရက်ဒစ် ထပ်ဖြည့်ပါ',
      AppLocales.atom.failedCreditsSub:
          'သင့်အသံဖိုင် ရှိနေသေးပါသည်။ ခရက်ဒစ်ဖြည့်ပြီး Retry ကို နှိပ်ပါ။',
      AppLocales.atom.getCredits: 'ပက်ကေ့ချ်များ',
      AppLocales.atom.identifyingSpeakers: 'ပြောသူ ခွဲခြားနေဆဲ...',
      AppLocales.atom.identifyingSpeakersSub:
          'အဆင်သင့်ဖြစ်သည်နှင့် စကားပြောသူအမည်များ အလိုအလျောက် ပြောင်းလဲပေးပါမည်။',

      // Calendar
      AppLocales.calendar.title: 'ပြက္ခဒိန်',
      AppLocales.calendar.scheduleLoadFailed: 'အချိန်ဇယား ရယူ၍မရပါ',
      AppLocales.calendar.noEvents: 'ရွေးထားသော အချိန်တွင် အစီအစဉ် မရှိပါ',
      AppLocales.calendar.scheduled: 'စီစဉ်ထားသည်',
      AppLocales.calendar.addedToCalendar: 'သင့်စက်၏ ပြက္ခဒိန်ထဲသို့ ထည့်ပြီးပါပြီ',
      AppLocales.calendar.removedFromCalendar: 'သင့်ပြက္ခဒိန်မှ ဖယ်ရှားပြီးပါပြီ',
      AppLocales.calendar.syncFailed: 'ပြက္ခဒိန်ကို မွမ်းမံ၍ မရပါ',
      AppLocales.calendar.noWritableCalendar:
          'ဤစက်တွင် ရေးသားနိုင်သော ပြက္ခဒိန် မတွေ့ပါ',
      AppLocales.calendar.saveInCalendarApp:
          'သင့်ပြက္ခဒိန်အက်ပ်တွင် ဖြစ်ရပ်ကို သိမ်းဆည်းပါ',
      AppLocales.calendar.updateDateTime: 'ရက်/အချိန် ပြင်ရန်',
      AppLocales.calendar.clearDate: 'ရက်စွဲ ဖျက်',
      AppLocales.calendar.dateSaved: 'ရက်စွဲ သိမ်းပြီး',
      AppLocales.calendar.dateCleared: 'ရက်စွဲ ဖျက်ပြီး',
      AppLocales.calendar.changeCalendar: 'ပြက္ခဒိန် ပြောင်း',
      AppLocales.calendar.removeFromCalendar: 'ပြက္ခဒိန်မှ ဖယ်',
      AppLocales.calendar.openCalendarApp: 'ပြက္ခဒိန် ဖွင့်',
      AppLocales.calendar.appTitle: 'ဖုန်း ပြက္ခဒိန်',
      AppLocales.calendar.connected: 'ချိတ်ဆက်ပြီး',
      AppLocales.calendar.connectedSub: 'စက်ပစ္စည်း ပြက္ခဒိန်နှင့် ချိတ်ဆက်ထားသည်။',
      AppLocales.calendar.finishInBrowser:
          'စက်ပစ္စည်း ဆက်တင်တွင် ပြက္ခဒိန် ခွင့်ပြုချက် ဖွင့်ပြီး အက်ပ်ထဲ ပြန်လာပါ။',
      // Sweep (Nov 2026): previously-hardcoded strings.
      AppLocales.common.noFilePath: 'ဖိုင်လမ်းကြောင်း မရရှိပါ',
      AppLocales.feedback.emptyWarning: 'သင့်အမြင်ကို ဦးစွာ ရေးပါ',
      AppLocales.feedback.submitFailed:
          'Feedback ပို့၍မရပါ။ ထပ်ကြိုးစားပါ။',
      AppLocales.ai.addPromptFirst: 'Action မလုပ်ဆောင်မီ prompt ထည့်ပါ',
      AppLocales.ai.runFailed: 'ဤလုပ်ဆောင်ချက်ကို လုပ်၍မရပါ။ ထပ်ကြိုးစားပါ။',
      AppLocales.ai.recordingSaved:
          'အစည်းအဝေး သိမ်းဆည်းပြီးပါပြီ။ ယခု ခွဲခြမ်းစိတ်ဖြာနေပြီး အသင့်ဖြစ်သည်နှင့် အကြောင်းကြားပါမည်။',
      AppLocales.ai.filterMeetings: 'အစည်းအဝေးများ',
      AppLocales.ai.filterLinks: 'လင့်များ',
      AppLocales.ai.filterNotes: 'မှတ်စုများ',
      AppLocales.ai.seedQuestion: '"@title" မှ အဓိကအချက်များကား အဘယ်နည်း?',
      AppLocales.ai.stillWorking:
          'လုပ်ဆောင်နေဆဲဖြစ်ပါသည် - ခဏအကြာတွင် အောက်သို့ဆွဲ၍ ပြန်စစ်ကြည့်ပါ။',
      AppLocales.ai.noStructuredResult:
          'ဤလုပ်ဆောင်ချက်အတွက် ရလဒ် မရရှိသေးပါ။',
      AppLocales.ai.unlockBadge: 'ပထမဆုံး မှတ်တမ်းဖြင့် ဖွင့်မည်',
      AppLocales.ai.unlockTitle: 'ပထမဆုံး မှတ်တမ်းဖြင့် AI မေးမြန်းနိုင်မည်',
      AppLocales.ai.unlockSub:
          'အစည်းအဝေး မှတ်တမ်းတင်ပါ၊ မှတ်စုရေးပါ သို့မဟုတ် ဖိုင်တစ်ခု တင်ပါ။ သိမ်းဆည်းပြီးသည်နှင့် AI ကို မေးခွန်းများ မေးနိုင်ပါပြီ။',
      AppLocales.ai.unlockNeuronTitle: '@name သည် ပထမဆုံး မှတ်တမ်းအတွက် အသင့်ဖြစ်နေပါပြီ',
      AppLocales.ai.unlockNeuronSub:
          'ဤ Space အတွက် AI အမေးအဖြေ ဖွင့်ရန် @name ထဲသို့ အစည်းအဝေး၊ မှတ်စု သို့မဟုတ် ဖိုင်တစ်ခု ထည့်ပါ။',
      AppLocales.ai.slashPresetsTitle: 'CEO Slash ညွှန်ကြား',
      AppLocales.ai.slashPresetsHint: 'ပုံစံရွေးပါ သို့မဟုတ် ဆက်ရိုက်ပါ',
      AppLocales.ai.focusNeuronSub: 'Space တစ်ခုတည်းမှ မေးရန်',
      AppLocales.ai.globalAskSub: 'မှတ်တမ်းအားလုံးမှ ရှာနေသည်',
      AppLocales.ai.askAboutAtomHint: 'မေးပါ သို့မဟုတ် / ရိုက်ပါ...',
      AppLocales.ai.chipWhatMissed: 'ဘာလွတ်သွားသလဲ?',
      AppLocales.ai.chipDecisions: 'ဆုံးဖြတ်ချက်များ',
      AppLocales.ai.chipRisksNext: 'အန္တရာယ်/ရှေ့ဆက်ရန်',
      AppLocales.ai.recapPersonPrompt:
          '@name နှင့် ပြုလုပ်ခဲ့သော အစည်းအဝေးအားလုံး၏ အနှစ်ချုပ် (အကြိမ်ရေ၊ ရက်စွဲ၊ ဆုံးဖြတ်ချက်နှင့် ကျန်ရှိသော လုပ်ဆောင်ရန်များ) ကို ဖော်ပြပါ။',
      AppLocales.payment.allPlans: 'အစီအစဉ် အားလုံး',
      AppLocales.payment.oneTime: 'တစ်ကြိမ်တည်း',
      AppLocales.payment.searchHint: 'အစီအစဉ်များ ရှာပါ...',
      AppLocales.recording.statusRecording: 'အသံဖမ်းနေဆဲ',
      AppLocales.recording.statusPaused: 'ခေတ္တရပ်ထားသည်',
      AppLocales.atom.renamed: 'အမည်ပြောင်းပြီး',
      AppLocales.atom.renameFailed: 'အမည်ပြောင်း၍မရပါ',
      AppLocales.atom.moleculeUpdateFailed:
          'Space သို့ ရွှေ့၍မရပါ',
      AppLocales.atom.playFailed: 'ဖွင့်၍မရပါ',
      AppLocales.atom.attachFailed: 'ဖိုင်ထည့်မရပါ။ ထပ်စမ်းပါ။',
      AppLocales.atom.speakersCount: 'ပြောသူ @count ဦး',
      AppLocales.atom.speakersCountOne: 'ပြောသူ @count ဦး',
      AppLocales.atom.retrySummary: 'ထပ်စမ်းမည်',
      AppLocales.create.noteEmpty: 'မှတ်စု ဗလာဖြစ်နေသည်',
      AppLocales.create.urlEmpty: 'URL ဗလာဖြစ်နေသည်',
      AppLocales.create.assetMissing: 'ဖိုင် မရှိပါ',
      AppLocales.create.sharedTextEmpty: 'မျှဝေထားသော စာ ဗလာဖြစ်နေသည်',
      AppLocales.create.noSummary: 'အနှစ်ချုပ် မရရှိပါ',
      AppLocales.create.noTasks: 'လုပ်ငန်းစာရင်း မရရှိပါ',
      AppLocales.create.noTasksTitle: 'လုပ်ဆောင်ရန် အချက်မတွေ့ပါ',
      AppLocales.create.noTasksSub:
          'မှတ်စုတွင် လုပ်ဆောင်ရန်အချက် မရှိသေးပါ။ ပြင်ဆင်ပြီး ပြန်စစ်နိုင်ပါသည်။',
      AppLocales.create.rescanTasks: 'ထပ်စစ်မည်',
      AppLocales.create.uploadStartFailed: 'အပ်လုဒ် စတင်၍မရပါ',
      AppLocales.create.pickFailed: 'ဖိုင်ရွေးချယ်မှု ဖွင့်၍မရပါ',
      AppLocales.create.actionFailed:
          'တစ်ခုခု မှားယွင်းသွားပါသည်။ ထပ်ကြိုးစားပါ။',
      // First-run welcome intro.
      AppLocales.welcome.title: 'AtomicOS မှ ကြိုဆိုပါသည်',
      AppLocales.welcome.subtitle: 'အဆင့်သုံးဆင့် ကြည့်ပြီး စတင်လိုက်ပါ။',
      AppLocales.welcome.step1Title: 'အစည်းအဝေးတိုင်း မမေ့မလျော့ မှတ်မိစေမည်',
      AppLocales.welcome.step1Body:
          'အစည်းအဝေး မှတ်တမ်းတင်ပါ၊ မှတ်စုတိုရေးပါ သို့မဟုတ် ဖိုင်ထည့်ပါ။ AtomicOS က အလိုအလျောက် အနှစ်ချုပ်ပြီး သိမ်းပေးပါသည်။',
      AppLocales.welcome.step2Title: 'အလိုအလျောက် စနစ်တကျ စီစဉ်ပေးသည်',
      AppLocales.welcome.step2Body:
          'AtomicOS က မှတ်တမ်းများကို သင့်အတွက် Space များထဲ ခွဲခြားပေးပြီး အချိန်မရွေး ကိုယ်တိုင်လည်း စီစဉ်နိုင်ပါသည်။',
      AppLocales.welcome.step3Title: 'မည်သည့်အရာမဆို ချက်ချင်း မေးပါ',
      AppLocales.welcome.step3Body:
          'ဖိုင်တွဲများ ရှာစရာမလိုဘဲ အစည်းအဝေး၊ မှတ်စုနှင့် လူတိုင်းအကြောင်းကို စက္ကန့်ပိုင်းအတွင်း ပြန်မေးနိုင်ပါသည်။',
      AppLocales.welcome.next: 'ရှေ့သို့',
      AppLocales.welcome.skip: 'ကျော်မည်',
      AppLocales.welcome.freeCreditsBadge: 'အခမဲ့ ခရက်ဒစ် @count ခု ပါဝင်သည်',
      AppLocales.welcome.ctaRecord: 'ပထမဆုံး အစည်းအဝေး မှတ်တမ်းတင်ပါ',
      AppLocales.welcome.ctaNote: 'မှတ်စု အမြန်ရေးပါ',
      AppLocales.calendar.disconnect: 'ဖြုတ်မည်',
      AppLocales.calendar.disconnected: 'ပြက္ခဒိန် ဖြုတ်ပြီး',
      AppLocales.calendar.manageCalendars: 'ပြက္ခဒိန်များ စီမံ',
      AppLocales.calendar.chooseCalendarsTitle: 'ပြက္ခဒိန် ရွေးရန်',
      AppLocales.calendar.chooseCalendarsSubtitle:
          'သင့်အကောင့်အီးမေးလ်နှင့် ကိုက်ညီသော ပြက္ခဒိန် မတွေ့ပါ။ AtomicOS ချိတ်ဆက်မည့် ပြက္ခဒိန်များကို ရွေးချယ်ပါ။',
      AppLocales.calendar.settingsSubtitle:
          'လာမည့် အစည်းအဝေးများနှင့် သတိပေးချက်များအတွက် စက်ပစ္စည်း ပြက္ခဒိန်များကို ရွေးချယ်ပါ။',
      AppLocales.calendar.syncedCalendarsSection: 'ချိတ်ထားသော ပြက္ခဒိန်',
      AppLocales.calendar.syncedCount: 'ပြက္ခဒိန် @count ခု',
      AppLocales.calendar.syncedSingle: 'ပြက္ခဒိန် ၁ ခု',
      AppLocales.calendar.noCalendarsFound:
          'ဤစက်တွင် ပြက္ခဒိန် မတွေ့ပါ။ ပြက္ခဒိန်အက်ပ် သို့မဟုတ် ဆက်တင်တွင် အကောင့်ထည့်ပါ။',
      AppLocales.calendar.selectAtLeastOne:
          'ပြက္ခဒိန် အနည်းဆုံးတစ်ခု ရွေးပါ',
      AppLocales.calendar.readOnlyLabel: 'ဖတ်ရန်သာ',
      AppLocales.calendar.saveCalendars: 'သိမ်းမည်',
      AppLocales.calendar.connectSelected: 'ရွေးထားသည် ချိတ်',
      AppLocales.calendar.reconnect: 'ပြန်စစ်မည်',
      AppLocales.calendar.deviceAccountFallback: 'စက်ပစ္စည်း',
      AppLocales.calendar.alertsTitle: 'အစည်းအဝေး သတိပေး',
      AppLocales.calendar.alertsSub: 'အစည်းအဝေး မစမီ အသိပေးမည်',
      AppLocales.calendar.alertsLead: 'သတိပေးချိန်',
      AppLocales.calendar.leadMinutes: '@count မိနစ် အလိုတွင်',
      AppLocales.calendar.chooseCalendar: 'ပြက္ခဒိန် ရွေးချယ်ပါ',
      AppLocales.calendar.connectTitle: 'စက်ပစ္စည်း ပြက္ခဒိန် ချိတ်ဆက်ရန်',
      AppLocales.calendar.connectSubtitle:
          'အစည်းအဝေးများ ဖတ်ရှုပြီး သတိပေးချက် ရယူပါ',
      AppLocales.calendar.connectMessage:
          'လာမည့် အစည်းအဝေးများ ပြသနိုင်ရန်နှင့် မစမီ သတိပေးနိုင်ရန် ပြက္ခဒိန် ခွင့်ပြုချက် ပေးပါ။',
      AppLocales.calendar.connectAction: 'ခွင့်ပြုမည်',
      AppLocales.calendar.notNow: 'နောက်မှ',
      AppLocales.calendar.storeOpened:
          'ဆက်တင်ကို ဖွင့်နေသည် - ပြက္ခဒိန် ခွင့်ပြုချက် ဖွင့်ပြီး ပြန်လာပါ။',
      AppLocales.calendar.appOpened: 'ပြက္ခဒိန် ဖွင့်ပြီးပါပြီ',
      AppLocales.calendar.connectDone:
          'ပြက္ခဒိန် ချိတ်ဆက်ပြီးပါပြီ - လာမည့် အစည်းအဝေး သတိပေးချက် @count ခု ပြင်ဆင်ပြီးပါပြီ',
      AppLocales.calendar.permissionDenied:
          'ပြက္ခဒိန် ခွင့်ပြုချက် ငြင်းပယ်ခံရသည် - စက်ပစ္စည်း ဆက်တင်တွင် ဖွင့်ပေးပါ။',
      AppLocales.calendar.connectFailed: 'ပြက္ခဒိန် ခွင့်ပြုချက် ဖွင့်၍ မရပါ',
      AppLocales.calendar.reminderTitle: 'အစည်းအဝေး နီးလာပါပြီ',
      AppLocales.calendar.reminderBody: '@title - @time တွင် စတင်ပါမည်',
      AppLocales.calendar.channelName: 'အစည်းအဝေး သတိပေးချက်များ',
      AppLocales.calendar.channelDescription:
          'ပြက္ခဒိန်မှ အစည်းအဝေး မစမီ သတိပေးပါမည်။',
      AppLocales.calendar.nextMeetingEventTitle: 'လာမည့် အစည်းအဝေး · @title',
      AppLocales.calendar.nextMeetingEventDescription:
          'AtomicOS အစည်းအဝေး အနှစ်ချုပ်မှ ဖန်တီးထားသည်။',
      AppLocales.calendar.nextMeetingAdded:
          'လာမည့် အစည်းအဝေးကို ပြက္ခဒိန်သို့ ထည့်ပြီးပါပြီ - @date',
      AppLocales.calendar.nextMeetingConnectMessage:
          'ဤအနှစ်ချုပ်တွင် လာမည့် အစည်းအဝေးကို @date တွင် ဖော်ပြထားသည်။ အလိုအလျောက် ထည့်ရန် ပြက္ခဒိန် ခွင့်ပြုချက် ပေးပါ။',

      // Permission
      AppLocales.permission.title: 'ခွင့်ပြုချက်များ',
      AppLocales.permission.subtitle:
          'အစည်းအဝေး မှတ်တမ်းတင်ရန်၊ မီဒီယာ ရိုက်ကူးရန်နှင့် ဖိုင်ချိတ်ရန် ခွင့်ပြုပေးပါ။',
      AppLocales.permission.grantAll: 'အားလုံးခွင့်ပြု',
      AppLocales.permission.done: 'ပြီးပြီ',
      AppLocales.permission.notificationTitle: 'အသိပေးချက်များ ဖွင့်ပါ',
      AppLocales.permission.notificationMessage:
          'အသံဖမ်းနေစဉ် နောက်ခံတွင် ဆက်လက်လည်ပတ်နိုင်ရန်နှင့် အသိပေးချက်မှ ခေတ္တရပ်/ရပ်နိုင်ရန် အသိပေးချက်များကို ခွင့်ပြုပေးပါ။',
      AppLocales.permission.notificationEnable: 'ဖွင့်မည်',
      AppLocales.permission.notificationSettingsMessage:
          'Atomic အတွက် အသိပေးချက်များကို ဖွင့်ပါ - ဖွင့်လာသည့် ဆက်တင်တွင် Notifications ကို ရွေးပြီး \'Allow Notifications\' ကို ဖွင့်ပေးပါ။',
      AppLocales.permission.onboardMicSub:
          'အစည်းအဝေးများ မှတ်တမ်းတင်ပြီး တိုက်ရိုက်စာသားပြောင်းရန်။',
      AppLocales.permission.onboardCameraSub:
          'ဓာတ်ပုံနှင့် စာရွက်စာတမ်းများကို Atom ထဲသို့ တိုက်ရိုက်ရိုက်ထည့်ရန်။',
      AppLocales.permission.onboardPhotosSub:
          'ဓာတ်ပုံပြခန်းမှ ပုံများနှင့် အသံဖိုင်များကို တွဲဖက်သိမ်းဆည်းရန်။',

      // Search
      AppLocales.search.placeholder: 'အစည်းအဝေး၊ မှတ်စု သို့မဟုတ် လူများ ရှာပါ',
      AppLocales.search.actionLabel: 'ရှာမည်',
      AppLocales.search.emptyTitle: 'ကိုက်ညီသော မှတ်တမ်း မတွေ့ပါ',
      AppLocales.search.emptyMessage:
          'ထိုရှာဖွေမှုနှင့် ကိုက်ညီသော မှတ်တမ်း မရှိပါ။ အခြားစကားလုံး သို့မဟုတ် filter ကို စမ်းကြည့်ပါ။',
      AppLocales.search.workspaceEmptyTitle: 'သင့်အလုပ်ခွင် အသင့်ဖြစ်နေပါပြီ',
      AppLocales.search.workspaceEmptyMessage:
          'အစည်းအဝေး မှတ်တမ်းတင်ပါ၊ မှတ်စုရေးပါ သို့မဟုတ် ဖိုင်တင်ပြီး ဤနေရာတွင် ချက်ချင်း ရှာဖွေနိုင်ပါသည်။',
      AppLocales.search.clearSearch: 'ရှာဖွေ ရှင်း',
      AppLocales.search.showAll: 'အားလုံး ပြ',

      // Recording
      AppLocales.recording.endTitle: 'အသံဖမ်း ရပ်မလား?',
      AppLocales.recording.endMessage:
          'အသံဖမ်းခြင်းကို ရပ်ပြီး အနှစ်ချုပ်နှင့် စကားပြောစာသား ဖန်တီးပေးပါမည်။ နောက်မှ ပြန်လည်ပြင်ဆင်နိုင်ပါသည်။',
      AppLocales.recording.endConfirm: 'ရပ်ပြီး အနှစ်ချုပ်',
      AppLocales.recording.discardTitle: 'အသံဖမ်း ဖျက်မလား?',
      AppLocales.recording.discardMessage:
          'မသိမ်းဆည်းဘဲ ထွက်ပါမည်။ ဖမ်းထားသော အသံဖိုင်ကို ဖျက်ပစ်ပါမည်။',
      AppLocales.recording.discardConfirm: 'ဖျက်ပြီး ထွက်',
      AppLocales.recording.finishFailed:
          'အသံဖမ်းခြင်းကို ပြီးဆုံးအောင် မလုပ်ဆောင်နိုင်ပါ။ တစ်ခါထပ် ကြိုးစားပါ။',
      AppLocales.recording.savedLocallySyncing:
          'ပြီးဆုံးချိန်တွင် အင်တာနက် အနှောင့်အယှက်ဖြစ်သွားပါသည်။ သင့်အသံဖမ်းမှုကို စက်ထဲတွင် သိမ်းဆည်းထားပြီး အလိုအလျောက် ပြန်ချိတ်ဆက်ပေးပါမည်။',
      AppLocales.recording.speakerLabel: 'ပြောသူ',

      // AI workspace (ask + recording)
      AppLocales.ai.meetingNoteHint: 'အစည်းအဝေး မှတ်စု ရေးသားပါ...',
      AppLocales.ai.processingMeeting: 'အစည်းအဝေး လုပ်ဆောင်နေသည်',
      AppLocales.ai.processingMeetingSub:
          'ဖမ်းယူထားသော အသံမှ အနှစ်ချုပ်၊ စကားပြောစာသားနှင့် လုပ်ဆောင်ချက်များကို AtomicOS ဖန်တီးနေသည်။',
      AppLocales.ai.meetingReady: 'အစည်းအဝေး အဆင်သင့်ဖြစ်ပြီ',
      AppLocales.ai.meetingReadySub:
          'ဖန်တီးထားသော ရလဒ်များကို ကြည့်ရှုပြီး အသေးစိတ်စာမျက်နှာသို့ ဆက်သွားပါ။',
      AppLocales.ai.recordingPausedTitle: 'အသံဖမ်းခြင်း ခေတ္တရပ်ထားသည်',
      AppLocales.ai.recordingPausedSub:
          'မိုက်ခေတ္တရပ်ထားစဉ် မှတ်စုများ ရေးသားနိုင်သည်။ အစည်းအဝေး ဆက်လုပ်သည့်အခါ ပြန်စပါ။',
      AppLocales.ai.askTitle: 'AtomicOS ကို မေး',
      AppLocales.ai.filterAll: 'အားလုံး',
      AppLocales.atom.renameSpeakerTitle: 'ပြောသူအမည် ပြင်',
      AppLocales.atom.renameSpeakerHint: 'ပြောသူအမည် ထည့်ပါ',
      AppLocales.atom.suggestedSpeakers: 'အကြံပြု အမည်',
      AppLocales.atom.renameAllTurns: 'ဤပြောသူ၏ စာပိုဒ်အားလုံးတွင် ပြောင်းမည်',
      AppLocales.atom.speakerRenamed: 'အမည်ပြောင်းပြီး',
      AppLocales.atom.meLabel: 'မိမိ',
      AppLocales.atom.thatsMe: 'ကျွန်ုပ်ဖြစ်သည်',
      AppLocales.atom.emailOptional: 'အီးမေးလ် (ရွေးချယ်နိုင်)',
      AppLocales.atom.emailOptionalHint: 'အီးမေးလ် သို့မဟုတ် AtomicOS အကောင့် ချိတ်ရန်',
      AppLocales.atom.linkedEmailChangeHint:
          'ချိတ်ဆက်ထားသော အီးမေးလ်ကို ပြထားပါသည်။ ပြောင်းရန် အပေါ်တွင် ပြင်ပါ။',
      AppLocales.atom.voiceMatched: 'အသံမှတ်မိပြီး',
      AppLocales.atom.atomicUserBadge: 'AtomicOS',
      AppLocales.atom.searchTranscript: 'စာသားတွင် ရှာပါ...',
      AppLocales.ai.askNamed: '@name ကို မေး',
      AppLocales.ai.askSubtitle:
          'မေးခွန်းတစ်ခုဖြင့် စတင်ပါ၊ အကြောင်းအရာ ပူးတွဲပါ၊ အဖြေကို စနစ်တကျ နောက်ဆက်တွဲ အဆင့်များအဖြစ် ပြောင်းလဲပါ။',
      AppLocales.ai.resultSummary: 'အနှစ်ချုပ်',
      AppLocales.ai.resultDecisions: 'ဆုံးဖြတ်ချက်',
      AppLocales.ai.resultTasks: 'လုပ်ငန်းစဉ်',
      AppLocales.ai.actionSummarySub:
          'အဖြေကို အတိုဆုံး အသုံးဝင်သည့်ပုံစံသို့ ချုံ့ပါ',
      AppLocales.ai.actionDecisionsSub:
          'ဆုံးဖြတ်ချက်များ၊ အတည်ပြုချက်များနှင့် ဖြေရှင်းပြီးသော မေးခွန်းများကို ထုတ်ယူပါ',
      AppLocales.ai.actionFusion: 'ပေါင်းစပ်မည်',
      AppLocales.ai.actionFusionSub:
          'အဖြေကို အခြားပရိသတ်အတွက် ဘာသာပြန်ပါ သို့မဟုတ် ပြန်လည်ဖွဲ့စည်းပါ',
      AppLocales.ai.actionTasks: 'လုပ်ငန်းစဉ် ဖန်တီး',
      AppLocales.ai.actionTasksSub:
          'အဖြေကို တိကျသော နောက်ဆက်တွဲ အလုပ်များအဖြစ် ပြောင်းပါ',
      AppLocales.ai.actionReport: 'အစီရင်ခံစာ ဖန်တီး',
      AppLocales.ai.actionReportSub:
          'အခန်းများပါသော ပိုရှည်သည့် ဖွဲ့စည်းထားသော အစီရင်ခံစာ ဖန်တီးပါ',
      AppLocales.ai.noTranscript: 'စကားပြောစာသား မရှိသေးပါ',
      AppLocales.ai.noTranscriptSub:
          'အကြောင်းအရာ ဖန်တီးရန် အသံဖမ်းပါ သို့မဟုတ် မေးခွန်းမေးပါ။',
      AppLocales.ai.today: 'ယနေ့',
      AppLocales.ai.source: 'အရင်းအမြစ်',
      AppLocales.ai.participants: 'ပါဝင်သူများ',
      AppLocales.ai.askAboutThisAtom: 'ဤမှတ်တမ်းအကြောင်း မေးမည်',
      AppLocales.ai.askAboutPerson: '@name အကြောင်း AI ကို မေးမည်',
      AppLocales.ai.askAboutThisAtomSub:
          'ဤမှတ်စုကို အကြောင်းအရာအဖြစ် ထည့်သွင်း၍ AI workspace ဖွင့်ပါ။',
      AppLocales.ai.askNeuronSub: 'ဤမေးခွန်းကို ဘယ် Space တွင် မေးမလဲ ရွေးပါ။',
      AppLocales.ai.noAssets: 'ဖိုင် မရှိသေးပါ',
      AppLocales.ai.noAssetsSub:
          'ပူးတွဲဖိုင်များနှင့် တင်သွင်းထားသော ဖိုင်များ ဤနေရာတွင် ပေါ်လာမည်။',
      AppLocales.ai.addMoreFiles: 'ဖိုင်များ ထပ်ထည့်ပါ',
      AppLocales.ai.addMoreFilesSub1:
          'တင်လိုက်သော ဖိုင်များ၏ preview များ ဤနေရာတွင် ပေါ်လာမည်။',
      AppLocales.ai.addMoreFilesSub2:
          'ဤမှတ်တမ်းနှင့် ဆက်စပ်ထားသော စာရွက်စာတမ်းများကို ထိန်းသိမ်းထားပါ။',
      AppLocales.ai.generatingOutputs: 'ရလဒ်များ ဖန်တီးနေသည်',
      AppLocales.ai.outputsReady: 'ရလဒ်များ အဆင်သင့်ဖြစ်ပြီ',
      AppLocales.ai.attachAsContext: 'အကြောင်းအရာအဖြစ် ပူးတွဲမည်',
      AppLocales.ai.chooseContext: 'Context ရွေး',
      AppLocales.ai.chooseContextSub:
          'AtomicOS အဖြေများ တိကျစေရန် သင့်မှတ်တမ်းတစ်ခုကို ရွေးချယ်ပါ။',
      AppLocales.ai.noAtomsHere: 'မှတ်တမ်း မရှိသေး',
      AppLocales.ai.noAtomsHereSub:
          'အစည်းအဝေး သို့မဟုတ် မှတ်စုတစ်ခု အရင်သိမ်းပြီးမှ အကြောင်းအရာအဖြစ် ပူးတွဲပါ။',
      AppLocales.ai.chooseMolecule: 'Space ရွေး',
      AppLocales.ai.chooseMoleculeSub:
          'Space တစ်ခုကို ရွေးပါ - အတွင်းရှိ မှတ်တမ်းတိုင်းကို AtomicOS ရှာဖွေမည်။',
      AppLocales.ai.noMoleculesHere:
          'Space မရှိသေးပါ - စတင်ရန် တစ်ခု ဖန်တီးပါ။',
      AppLocales.ai.workWithAnswer: 'ဤအဖြေဖြင့် ဆက်လုပ်ပါ',
      AppLocales.ai.runActionHint:
          'အဖြေ preview ဖန်တီးရန် လုပ်ဆောင်ချက်တစ်ခု လုပ်ဆောင်ပါ။',
      AppLocales.ai.detailsTab: 'အသေးစိတ်',
      AppLocales.ai.overview: 'ခြုံငုံကြည့်',
      AppLocales.ai.contextCards: 'Context ကတ်များ',
      AppLocales.ai.attachments: 'ပူးတွဲဖိုင်များ',
      AppLocales.ai.processingPanelSub:
          'စကားပြောစာသား၊ အနှစ်ချုပ်နှင့် လုပ်ဆောင်ချက်များကို ပြင်ဆင်နေသည်။',
      AppLocales.ai.outputsReadySub:
          'အနှစ်ချုပ်၊ စကားပြောစာသား၊ မှတ်စုနှင့် ဖိုင် preview များကို ယခု ကြည့်ရှုနိုင်ပါပြီ။',
      AppLocales.ai.processingPreview: 'preview ပြုလုပ်နေသည်...',
      AppLocales.ai.readyOpenDetails: 'အသင့်ဖြစ်ပြီ။ ဖွင့်ကြည့်ပါ။',
      AppLocales.ai.needsRetry: 'ထပ်စမ်းရန်',

      // Create / details / calendar / recording (round 3)
      AppLocales.create.stagePreview: 'အစမ်းကြည့်',
      AppLocales.create.stageChoose: 'ရွေးပါ',
      AppLocales.create.stageDraft: 'မူကြမ်း',
      AppLocales.create.draftRefineHint:
          'မူကြမ်းများကို အနှစ်ချုပ်နှင့်\nလုပ်ဆောင်ချက်စာရင်းအဖြစ် အချိန်မရွေး ပြင်နိုင်သည်။',
      AppLocales.create.uploadModeHint:
          'အသံ၊ ဗီဒီယို၊ PDF နှင့် စာရွက်စာတမ်းများကို\nသင်ရွေးထားသော Space ထဲ စနစ်တကျ သိမ်းပေးပါမည်။',
      AppLocales.create.recordModeHint:
          'တိုက်ရိုက်အသံကို အလိုအလျောက် စာသားပြောင်းပြီး\nရှာဖွေနိုင်သော မှတ်တမ်းအဖြစ် အနှစ်ချုပ်ပေးပါမည်။',
      AppLocales.create.noteOrUpload: 'မှတ်စု သို့မဟုတ် ဖိုင်ထည့်မည်',
      AppLocales.create.addNoteOrFile: 'မှတ်စု သို့မဟုတ် ဖိုင်ထည့်မည်',
      AppLocales.create.working: 'လုပ်ဆောင်နေသည်...',
      AppLocales.create.modeRecord: 'ဖမ်းယူမည်',
      AppLocales.create.addNow: 'ယခု ထည့်မည်',
      AppLocales.create.uploadAndCreate: 'တင်ပြီး အနှစ်ချုပ်မည်',
      AppLocales.create.createFromShared: 'မျှဝေစာသားမှ ဖန်တီးမည်',
      AppLocales.create.continueLabel: 'ဆက်လုပ်မည်',
      AppLocales.create.turnTasksIntoAtom: 'လုပ်ဆောင်ချက်စာရင်း သိမ်းမည်',
      AppLocales.create.saveNote: 'မှတ်စု သိမ်းမည်',
      AppLocales.create.category: 'Space',
      AppLocales.category.title: 'Space များ',
      AppLocales.category.manage: 'Spaces စီမံ',
      AppLocales.category.manageSub:
          'အစည်းအဝေးနှင့် မှတ်စုများ စုစည်းရန် Space များ ဖန်တီးပါ',
      AppLocales.category.nameHint: 'Space အမည်',
      AppLocales.category.nameExampleHint: 'ဥပမာ - အလုပ်၊ စီမံကိန်း၊ ကိုယ်ပိုင်',
      AppLocales.category.add: 'ထည့်မည်',
      AppLocales.category.empty: 'Space မရှိသေးပါ',
      AppLocales.category.deleteTitle: 'Space ဖျက်မည်',
      AppLocales.category.deleteMessage:
          'ဤ Space ကို ဖျက်မည်လား? သင့်အစည်းအဝေး၊ မှတ်စုနှင့် စကားဝိုင်းမှတ်တမ်းများ အားလုံး ဆက်လက်ရှိနေပါမည်။',
      AppLocales.category.created: 'Space ဖန်တီးပြီးပါပြီ',
      AppLocales.category.deleted: 'Space ဖျက်ပြီးပါပြီ',
      AppLocales.category.quickAdd: 'အသစ်',
      AppLocales.category.createNew: 'Space အသစ် ဖန်တီးမည်',
      AppLocales.category.none: 'Space မရှိ',
      AppLocales.category.selectTitle: 'Space ရွှေ့မည်',
      AppLocales.category.updated: 'Space ပြင်ပြီး',
      AppLocales.category.rename: 'Space အမည်ပြောင်း',
      AppLocales.category.renameHint: 'Space အမည်အသစ် ထည့်ပါ',
      AppLocales.molecule.empty: 'Space တွင် မှတ်တမ်း မရှိသေး',
      AppLocales.molecule.emptySub:
          'ဤ Space ထဲ ထည့်ထားသော မှတ်တမ်းများ ဤနေရာတွင် ပေါ်လာမည်။',
      AppLocales.molecule.ask: 'Space ကို မေး',
      AppLocales.molecule.atomsCount: '@count မှတ်စု',
      AppLocales.molecule.atomsCountOne: '@count မှတ်စု',
      AppLocales.molecule.assignSub:
          'ဤမှတ်တမ်းကို ဘယ် Space ထဲ ထည့်မလဲ? အချိန်မရွေး ပြောင်းနိုင်ပါသည်။',
      AppLocales.molecule.seeAll: '@count ခုလုံး ကြည့်',
      AppLocales.molecule.inlineEmpty: 'မှတ်တမ်း မရှိသေး',
      AppLocales.molecule.open: 'Space ဖွင့်',
      AppLocales.molecule.collapse: 'ခေါက်သိမ်းပါ',
      AppLocales.molecule.expand: 'ချဲ့ပါ',
      AppLocales.molecule.loadFailed: 'ဤ Space ကို မဖွင့်နိုင်ပါ',
      AppLocales.molecule.loadFailedSub: 'ချိတ်ဆက်မှု စစ်ပြီး ထပ်စမ်းပါ။',
      AppLocales.create.pickSourceHint:
          'အထက်မှ ရင်းမြစ်တစ်ခု ရွေးပြီး သင့် workspace ထဲ ထည့်ပါ။',
      AppLocales.create.sharedReviewHint:
          'မျှဝေထားသော အကြောင်းအရာများကို မသိမ်းမီ ပြန်စစ်နိုင်သည်။',
      AppLocales.create.attachedFile: 'ပူးတွဲဖိုင်',
      AppLocales.create.tapToBrowse: 'စက်ထဲမှ ရွေးရန် နှိပ်ပါ',
      AppLocales.create.readyToUploadHint:
          'တင်ရန် အသင့်ဖြစ်ပြီ · ပြောင်းရန် နှိပ်ပါ',
      AppLocales.create.pickFileHint:
          'အသံဖိုင်၊ ပုံ သို့မဟုတ် စာရွက်စာတမ်း ရွေးပါ',
      AppLocales.create.uploadLimitHint:
          'အသံ @audioMb MB · စာရွက်စာတမ်း @docMb MB · ပုံ @imageMb MB အထိ',
      AppLocales.create.pasteSharedHint:
          'မျှဝေစာသားကို ဤနေရာတွင် paste လုပ်ပါ...',
      AppLocales.create.noteFieldHint: 'မှတ်စု ရေးပါ သို့မဟုတ် paste လုပ်ပါ...',
      AppLocales.atom.setMeetingDate: 'အစည်းအဝေး ရက်စွဲ သတ်မှတ်ပါ',
      AppLocales.atom.setCategory: 'Space သတ်မှတ်ပါ',
      AppLocales.atom.addFiles: 'ဖိုင်များ ထည့်ပါ',
      AppLocales.atom.addFromPhotos: 'ဓာတ်ပုံများ',
      AppLocales.atom.addFromPhotosSub: 'သင့် ဓာတ်ပုံများထဲမှ ရွေးချယ်ပါ',
      AppLocales.atom.addFromFiles: 'ဖိုင်များ',
      AppLocales.atom.addFromFilesSub:
          'PDF၊ စာရွက်စာတမ်းများနှင့် စာသားဖိုင်များကို ရှာဖွေပါ',
      AppLocales.atom.name: 'မှတ်တမ်း အမည်',
      AppLocales.calendar.rangeDay: 'နေ့',
      AppLocales.calendar.rangeWeek: 'အပတ်',
      AppLocales.calendar.rangeMonth: 'လ',
      AppLocales.calendar.dayMon: 'တန',
      AppLocales.calendar.dayTue: 'အင်္ဂါ',
      AppLocales.calendar.dayWed: 'ဗုဒ္ဓ',
      AppLocales.calendar.dayThu: 'ကြာ',
      AppLocales.calendar.dayFri: 'သော',
      AppLocales.calendar.daySat: 'စနေ',
      AppLocales.calendar.daySun: 'နွေ',
      AppLocales.calendar.monthSchedule: 'လအလိုက် အစီအစဉ်',
      AppLocales.calendar.scheduleFor: '@day အတွက် အစီအစဉ်',
      AppLocales.recording.noteFieldHint:
          'မှတ်စုတိုများ ရေးထားပါ - Atom မှ အနှစ်ချုပ်ထဲ ထည့်သွင်းပေးပါမည်…',
      AppLocales.recording.noteSeparateHint:
          'သင့်မှတ်စုအဖြစ် သိမ်းမည်။ ပြီးလျှင် စမတ်မှတ်စု သီးခြားထည့်ပေးမည်။',
      AppLocales.recording.transcriptPlaceholder:
          'သင်ပြောနေစဉ် တိုက်ရိုက်စာသား ဤနေရာတွင် ပေါ်လာမည်…',
      AppLocales.recording.badgeLive: 'တိုက်ရိုက်',
      AppLocales.recording.badgeOff: 'ပိတ်',
      AppLocales.recording.captionsOff: 'တိုက်ရိုက် စာတန်းထိုးများ ပိတ်ထားသည်',
      AppLocales.recording.captionsEnableTitle: 'တိုက်ရိုက် စာတန်းထိုးများ ဖွင့်မလား?',
      AppLocales.recording.captionsEnableMessage:
          'စာတန်းထိုးများ ဖွင့်ထားစဉ် တိုက်ရိုက် စကားမှစာသား ပြောင်းလဲမှုသည် ခရက်ဒစ် ပိုမို သုံးစွဲပါမည်။',
      AppLocales.recording.captionsEnableConfirm: 'ဖွင့်မည်',
      AppLocales.recording.captionsTurnOn: 'တိုက်ရိုက် စာတန်းထိုးများ ဖွင့်မည်',
      AppLocales.recording.transcriptOffline:
          'တိုက်ရိုက်စာသား အော့ဖ်လိုင်း - ပြန်ချိတ်ဆက်ပါ။',
      AppLocales.recording.transcriptMicNeeded:
          'တိုက်ရိုက်စာသားအတွက် မိုက်ခရိုဖုန်း ခွင့်ပြုချက် လိုအပ်သည်။',
      AppLocales.recording.transcriptOfflineRecording:
          'တိုက်ရိုက်စာသား အော့ဖ်လိုင်း - အသံကို ဆက်လက်ဖမ်းယူနေသည်။',
      AppLocales.recording.transcriptUnavailable:
          'တိုက်ရိုက်စာသား ယခုအချိန် မရနိုင်ပါ။',

      // Home + payment (round 4)
      AppLocales.home.greeting: 'မင်္ဂလာပါ၊ @name!',
      AppLocales.home.weekInAtoms: 'သင့်အပတ်စဉ် အနှစ်ချုပ်',
      AppLocales.home.recentAtoms: 'လတ်တလော မှတ်စု',
      AppLocales.home.noAtoms: 'မှတ်စု မရှိသေး',
      AppLocales.home.noAtomsFilterSub:
          'အခြား ရှာဖွေမှု သို့မဟုတ် filter စမ်းပါ။',
      AppLocales.home.noAtomsEmptySub:
          'စတင်ရန် အစည်းအဝေး မှတ်တမ်းတင်ပါ သို့မဟုတ် မှတ်စု ရေးပါ။',
      AppLocales.home.newAtom: 'မှတ်တမ်းအသစ်',
      AppLocales.home.loadFailed: 'သင့် workspace ကို မတင်နိုင်ပါ',
      AppLocales.home.loadFailedSub: 'ချိတ်ဆက်မှု စစ်ပြီး ပြန်စမ်းပါ။',
      AppLocales.home.askAtom: 'မေးမည်',
      AppLocales.home.voiceCommand: 'အသံဖြင့် ခိုင်းစေမည်',
      AppLocales.home.holdBrainHint: 'Brain ကို ဖိထားပါ',
      AppLocales.home.newAtomSheetSub:
          'AtomicOS ထဲ အမြန်ဆုံး ထည့်နည်းကို ရွေးပါ။',
      AppLocales.home.devTools: 'Dev tools',
      AppLocales.home.debugContent: 'အကြောင်းအရာ',
      AppLocales.home.debugLoading: 'Load နေသည်',
      AppLocales.home.debugEmpty: 'ဗလာ',
      AppLocales.home.openCalendar: 'ပြက္ခဒိန် ဖွင့်ပါ',
      AppLocales.home.openLiveActivity: 'Live Activity ဖွင့်ပါ',
      AppLocales.home.sendTestLog: 'Test log ပို့မည်',
      AppLocales.home.testLogSent: 'Test log ပို့ပြီးပါပြီ',
      AppLocales.home.filterAll: 'အားလုံး',
      AppLocales.home.filterNew: 'အသစ်',
      AppLocales.home.filterPersonal: 'ကိုယ်ပိုင်',
      AppLocales.payment.plansPricing: 'အစီအစဉ်နှင့် စျေးနှုန်း',
      AppLocales.payment.choosePlan: 'သင့်အစီအစဉ် ရွေးပါ',
      AppLocales.payment.choosePlanSub:
          'သင့်အတွက် အကောင်းဆုံး ရွေးချယ်မှုကို ရွေးပါ',
      AppLocales.payment.noProducts: 'ယခုအချိန် ထုတ်ကုန် မရှိပါ။',
      AppLocales.payment.orderHistory: 'အမှာစာ မှတ်တမ်း',
      AppLocales.payment.claimed: 'ရယူပြီး',
      AppLocales.payment.expiring: 'သက်တမ်းကုန်ခါနီး',
      AppLocales.payment.ended: 'ပြီးဆုံး',
      AppLocales.payment.claimNow: 'ယခု ရယူမည်',
      AppLocales.payment.renewsOn: '@date တွင် အလိုအလျောက် သက်တမ်းတိုးမည်',
      AppLocales.payment.accessUntil: '@date အထိ အသုံးပြုခွင့် ရှိမည်',
      AppLocales.payment.activePlanEnabled: 'လက်ရှိအစီအစဉ် ဖွင့်ထားပြီးဖြစ်သည်',
      AppLocales.payment.subscribeAgain: 'ထပ်မံ စာရင်းသွင်းမည်',
      AppLocales.payment.buyAgain: 'ထပ်မံ ဝယ်မည်',
      AppLocales.payment.purchasedOnce: 'တစ်ကြိမ် ဝယ်ယူပြီး',
      AppLocales.payment.purchasedTimes: '@count ကြိမ် ဝယ်ယူပြီး',
      AppLocales.payment.buyNow: 'ယခု ဝယ်မည်',
      AppLocales.payment.paymentLabel: 'ငွေပေးချေမှု',
      AppLocales.payment.paid: 'ပေးပြီး',
      AppLocales.payment.checkout: 'ငွေရှင်းရန်',
      AppLocales.payment.mmpayTitle: 'ငွေပေးချေရန် စကင်ဖတ်ပါ',
      AppLocales.payment.mmpayScanHint:
          'MMQR ပံ့ပိုးထားသော ဘဏ် သို့မဟုတ် ဝေါလက် အက်ပ် မည်သည့်ခုနှင့်မဆို ဤ QR ကို စကင်ဖတ်ပါ။',
      AppLocales.payment.mmpayExpiresIn: 'သက်တမ်းကုန်ဆုံးရန်',
      AppLocales.payment.mmpayWaiting: 'စောင့်ဆိုင်းနေဆဲ…',
      AppLocales.payment.mmpayExpired: 'QR သက်တမ်းကုန်ပြီး',
      AppLocales.payment.mmpayFailed:
          'ငွေပေးချေမှု မအောင်မြင်ပါ။',
      AppLocales.payment.mmpayGetNewQr: 'QR အသစ်ယူ',
      AppLocales.payment.mmpayDownload: 'QR သိမ်း',
      AppLocales.payment.mmpayPoweredBy: 'ပံ့ပိုးသူ',
      AppLocales.payment.mmpayOrderRef: 'အော်ဒါ အမှတ်',
      AppLocales.payment.mmpayPaid: 'ငွေလက်ခံရရှိပြီး',
      AppLocales.payment.mmpaySaved: 'QR သိမ်းပြီး',
      AppLocales.payment.mmpaySaveFailed: 'QR သိမ်းမရပါ',
      AppLocales.payment.payIn: 'ငွေကြေး',
      AppLocales.payment.usdComingSoon:
          'USD ဖြင့် ငွေပေးချေမှုကို မကြာမီ ရရှိနိုင်ပါမည်။ ကျေးဇူးပြု၍ ယခုအချိန်တွင် MMK ဖြင့် ပေးချေပါ။',
      AppLocales.payment.supportedApps: 'ပံ့ပိုးထားသော ငွေပေးချေမှု အက်ပ်များ',
      AppLocales.payment.creditsLeft: 'သင့်တွင် ခရက်ဒစ် @count ကျန်ရှိပါသည်',
      AppLocales.payment.creditsIncluded: 'ခရက်ဒစ် @count ပါဝင်သည်',
      AppLocales.payment.creditsIncludedRecurring: '@period လျှင် ခရက်ဒစ် @count',
      AppLocales.payment.estimatedMeetings: 'အစည်းအဝေး ခန့်မှန်း @duration',
      AppLocales.payment.savePercent: '@amount သက်သာမည် (@percent% လျှော့ဈေး)',
      AppLocales.payment.manageAppStoreRenewal:
          'သက်တမ်းတိုးခြင်းကို App Store ဆက်တင်များတွင် စီမံပါ။',
      AppLocales.payment.manageGooglePlayRenewal:
          'သက်တမ်းတိုးခြင်းကို Google Play ဆက်တင်များတွင် စီမံပါ။',
      AppLocales.payment.activeStatusBanner: '@name · @status',
      AppLocales.ai.sourcePhotoSub: 'ဓာတ်ပုံ ပူးတွဲပါ',
      AppLocales.ai.sourceFilesSub: 'ဖိုင် ပူးတွဲပါ',
      AppLocales.ai.attachedFile: '@name ပူးတွဲပြီးပါပြီ',
      AppLocales.ai.filePickerFailed: 'ဖိုင်ရွေးချယ်ရေး ကို ဖွင့်၍မရပါ',
      AppLocales.home.itemsCount: 'ဤ workspace တွင် @count ခု',
      AppLocales.home.molecules: 'Space များ',
      AppLocales.home.moleculesCount: 'Space @count ခု',
      AppLocales.home.moleculesCountOne: 'Space @count ခု',
      AppLocales.home.welcomeCardTitle: 'သင့်အလုပ်ခွင် အသင့်ဖြစ်နေပါပြီ',
      AppLocales.home.welcomeCardBody:
          'အစည်းအဝေး မှတ်တမ်းတင်ခြင်း၊ မှတ်စုရေးခြင်း သို့မဟုတ် ဖိုင်တင်ခြင်းဖြင့် စတင်လိုက်ပါ။ အားလုံးကို အလွယ်တကူ ရှာဖွေနိုင်ပါမည်။',
      AppLocales.home.welcomeCardCreditsBody:
          'သင့်ပထမဆုံး မှတ်တမ်းများကို စာသားပြောင်းရန်နှင့် အနှစ်ချုပ်ရန် အခမဲ့ ခရက်ဒစ် @count ခု အသင့်ရှိနေပါသည်။',
      AppLocales.home.welcomeCreditsBadge: 'အခမဲ့ ခရက်ဒစ် @count',
      AppLocales.home.noMolecules: 'Space မရှိသေးပါ',
      AppLocales.home.noMoleculesSub:
          'အစည်းအဝေး၊ မှတ်စုနှင့် ဖိုင်များ စုစည်းရန် ပထမဆုံး Space ဖန်တီးပါ။',
      // Meetings block (top of Home) + agenda.
      AppLocales.home.meetings: 'အစည်းအဝေးများ',
      AppLocales.home.meetingsUpcoming: 'လာမည့်',
      AppLocales.home.meetingsPrevious: 'ပြီးခဲ့သည်',
      AppLocales.home.nextUp: 'နောက်တစ်ခု',
      AppLocales.home.allDay: 'တစ်နေ့လုံး',
      AppLocales.home.startingSoon: 'မကြာမီ စတင်တော့မည်',
      AppLocales.home.inTime: 'နောက် @time',
      AppLocales.home.noUpcomingMeetings: 'လာမည့် အစည်းအဝေး မရှိပါ',
      AppLocales.home.noUpcomingTitle: 'အစီအစဉ် ရှင်းလင်းနေပါသည်',
      AppLocales.home.noUpcomingSub:
          'သင့်ပြက္ခဒိန်တွင် လာမည့် အစည်းအဝေး မရှိပါ။ အချိန်မရွေး အသံဖမ်းယူနိုင်ပါသည်။',
      AppLocales.home.connectForMeetings: 'စက်ပစ္စည်း ပြက္ခဒိန် ချိတ်ဆက်ရန်',
      AppLocales.home.connectForMeetingsSub:
          'လာမည့် အစည်းအဝေးများ ကြည့်ပြီး တစ်ချက်နှိပ်ရုံဖြင့် မှတ်တမ်းတင်ပါ။',
      AppLocales.home.noPreviousMeetings: 'ပြီးခဲ့သော အစည်းအဝေး မရှိသေးပါ',
      AppLocales.home.noPreviousTitle: 'မှတ်တမ်းတင်ထားသော အစည်းအဝေး မရှိသေးပါ',
      AppLocales.home.noPreviousSub:
          'သင်မှတ်တမ်းတင်ထားသော အစည်းအဝေးနှင့် AI အနှစ်ချုပ်များ ဤနေရာတွင် ပေါ်လာပါမည်။',
      AppLocales.home.writeNoteCta: 'မှတ်စု ရေးမည်',
      AppLocales.home.summaryReady: 'အနှစ်ချုပ်',
      AppLocales.home.processingShort: 'စီစဉ်နေဆဲ',
      AppLocales.home.summaryFailed: 'မအောင်မြင်',
      AppLocales.home.failedRetryHint:
          'အနှစ်ချုပ် မအောင်မြင်ပါ။ ထပ်စမ်းရန် နှိပ်ပါ။',
      AppLocales.home.speakersCount: 'ပြောသူ @count ဦး',
      AppLocales.home.filesCount: 'ဖိုင် @count ခု',
      AppLocales.home.fileCountOne: 'ဖိုင် ၁ ခု',
      AppLocales.home.recordMeeting: 'အသံဖမ်းမည်',
      AppLocales.home.openEvent: 'ဖွင့်မည်',
      AppLocales.home.missedStartTitle:
          'အစည်းအဝေး စတင်နေပါပြီ - မှတ်တမ်းတင်ခြင်း မစတင်ရသေးပါ',
      AppLocales.home.missedStartSub:
          'ယခု မှတ်တမ်းတင်ရန် အောက်ပါခလုတ်ကို နှိပ်ပါ သို့မဟုတ် မလိုအပ်ပါက ပိတ်ပါ။',
      AppLocales.home.startRecordingNow: 'ယခု အသံဖမ်း',
      AppLocales.home.dismiss: 'ပိတ်',
      AppLocales.home.manualStartHint:
          'ကိုယ်တိုင် စတင်ရမည် - အစည်းအဝေး စသည်နှင့် မှတ်တမ်းတင်မည် ကို နှိပ်ပါ',
      AppLocales.home.seeAllMeetings: 'အားလုံးကြည့်',
      AppLocales.home.today: 'ယနေ့',
      AppLocales.home.tomorrow: 'မနက်ဖြန်',
      AppLocales.home.yesterday: 'မနေ့',
      AppLocales.home.prep: 'အကြို',
      AppLocales.home.prepTitle: 'အကြို အကျဉ်း',
      AppLocales.home.prepNoHistory: 'ဆက်စပ်မှတ်စု မရှိသေးပါ',
      AppLocales.home.prepNoHistorySub:
          'ဤအစည်းအဝေးကို မှတ်တမ်းတင်ထားပါက နောက်တစ်ကြိမ်အတွက် Atom မှ ပြင်ဆင်ပေးပါမည်။',
      AppLocales.home.prepLoadFailed: 'အကြိုအကျဉ်း ဖွင့်၍မရပါ',
      AppLocales.home.prepOpenActions: 'ကျန်လုပ်ဆောင်ရန်',
      AppLocales.home.prepRelatedNotes: 'ဆက်စပ် မှတ်စုများ',
      AppLocales.home.viewRecap: 'အနှစ်ချုပ်',
      AppLocales.home.timelineTab: 'အချိန်စဉ်',
      AppLocales.home.peopleTab: 'လူများ',
      AppLocales.home.remindersTab: 'သတိပေး',
      AppLocales.home.showAllDates: 'အားလုံးပြ',
      AppLocales.home.jumpToDate: 'ရက်စွဲရွေး',
      AppLocales.home.noMeetingsOnDateTitle: '@date တွင် အစည်းအဝေး မရှိပါ',
      AppLocales.home.noMeetingsOnDateSub:
          'အခြားရက်စွဲ ရွေးပါ သို့မဟုတ် အားလုံးပြ ကို နှိပ်ပါ။',
      AppLocales.home.noPeopleTitle: 'လူအမည် မရှိသေးပါ',
      AppLocales.home.noPeopleSub:
          'အစည်းအဝေးများမှ တွေ့ရှိသော လူအမည်နှင့် ပြောကြားသူများ ဤနေရာတွင် ပေါ်လာပါမည်။',
      AppLocales.home.meetingsWithCount: 'အစည်းအဝေး @count ခု',
      AppLocales.home.meetingsWithOne: 'အစည်းအဝေး ၁ ခု',
      AppLocales.home.recapWithAi: 'အနှစ်ချုပ်',
      AppLocales.home.remindersActive: 'လုပ်ရန်',
      AppLocales.home.allMeetingsLabel: 'အစည်းအဝေးအားလုံး',
      AppLocales.home.remindersCompleted: 'ပြီးစီးပြီး',
      AppLocales.home.noRemindersTitle: 'သတိပေး မရှိသေး',
      AppLocales.home.noRemindersSub:
          'အစည်းအဝေးအပြီး သတိပေးချက်များကို အတည်ပြုပြီးသည်နှင့် ဤနေရာတွင် စုစည်းကြည့်ရှုပြင်ဆင်နိုင်ပါမည်။',
      AppLocales.home.overdue: 'အချိန်ကျော်',
      AppLocales.home.noDueTime: 'အချိန်မရှိ',
      AppLocales.atom.shareAction: 'မျှဝေ',
      AppLocales.atom.followUpAction: 'နောက်ဆက်တွဲ',
      AppLocales.atom.actionItemsTitle: 'လုပ်ဆောင်ရန်များ',
      AppLocales.atom.proposedRemindersTitle: 'အကြံပြု သတိပေး',
      AppLocales.atom.proposedRemindersHint:
          'မလိုအပ်သည်များကို ဖြုတ်ထားနိုင်သည်၊ ခေါင်းစဉ်/အချိန် ပြင်ရန် နှိပ်ပါ။',
      AppLocales.atom.confirmReminders: 'အတည်ပြု (@count)',
      AppLocales.atom.acceptAllReminders: 'အားလုံးလက်ခံ',
      AppLocales.atom.dismissAllReminders: 'အားလုံးပယ်ဖျက်',
      AppLocales.atom.remindersConfirmed: 'သတိပေးများ အတည်ပြုပြီး',
      AppLocales.atom.remindersDismissed: 'သတိပေးများ ပယ်ဖျက်ပြီး',
      AppLocales.atom.editReminderTitle: 'သတိပေး ပြင်ဆင်',
      AppLocales.atom.reminderTitleLabel: 'သတိပေးချက်',
      AppLocales.atom.reminderTimeLabel: 'သတိပေးချိန်',
      AppLocales.atom.dismissReminder: 'ပယ်ဖျက်',
      AppLocales.atom.draftFollowUp: 'နောက်ဆက်တွဲ စာရေး',
      AppLocales.atom.followUpSubject: 'ခေါင်းစဉ်',
      AppLocales.atom.followUpBody: 'စာသား',
      AppLocales.atom.copyMessage: 'စာသားကူး',
      AppLocales.atom.followUpCopied: 'ကူးယူပြီးပါပြီ',
      AppLocales.atom.shareNotes: 'မျှဝေ',
      AppLocales.atom.copyCleanNotes: 'မှတ်စု ကူး',
      AppLocales.atom.cleanNotesCopied: 'မှတ်စု ကူးပြီး',
      AppLocales.atom.shareLinkTitle: 'ဖတ်ရှုနိုင်ရုံသာ လင့်ခ်',
      AppLocales.atom.shareLinkSub:
          'ဤလင့်ခ်ရှိသူတိုင်း အကောင့်ဝင်ရန်မလိုဘဲ အနှစ်ချုပ်ကို ဖတ်ရှုနိုင်ပါသည်။',
      AppLocales.atom.enableShareLink: 'မျှဝေလင့်ခ် ဖန်တီးမည်',
      AppLocales.atom.copyShareLink: 'လင့်ခ်ကူးမည်',
      AppLocales.atom.shareLinkCopied: 'မျှဝေလင့်ခ် ကူးယူပြီးပါပြီ',
      AppLocales.atom.openShareLink: 'Browser တွင် ဖွင့်မည်',
      AppLocales.atom.revokeShareLink: 'လင့်ခ် ပိတ်မည်',
      AppLocales.atom.shareEnabled: 'မျှဝေလင့်ခ် အသင့်ဖြစ်ပါပြီ',
      AppLocales.atom.shareRevoked: 'မျှဝေလင့်ခ် ပိတ်လိုက်ပါပြီ',
      AppLocales.atom.shareMessage: 'စာသားမျှဝေမည်',
      AppLocales.atom.revokeShareConfirmTitle: 'မျှဝေလင့်ခ် ပိတ်မည်လား?',
      AppLocales.atom.revokeShareConfirmMsg:
          'ဤလင့်ခ်ရှိသူများ မှတ်စုကို ဆက်လက်ဖတ်ရှုနိုင်တော့မည် မဟုတ်ပါ။',
      AppLocales.create.title: 'မှတ်တမ်းအသစ်',
      AppLocales.create.heading: 'မည်သည့်အရာမဆို သိမ်းဆည်းပါ',
      AppLocales.create.headingSub:
          'ဖိုင်တင်ပါ သို့မဟုတ် မျှဝေထားသော စာသားကို ရှာဖွေနိုင်သော မှတ်တမ်းအဖြစ် သိမ်းဆည်းပါ။',
      AppLocales.create.import: 'တင်သွင်းမည်',
      AppLocales.create.openAsk: 'Ask AtomicOS ဖွင့်ပါ',
      AppLocales.create.uploading: 'တင်နေသည်…',
      AppLocales.create.uploadQueuedNamed:
          '@name ကို နောက်ခံတွင် အပ်လုဒ်တင်နေပါသည် - ပြီးပါက အသိပေးပါမည်။',
      AppLocales.create.uploadsInProgress:
          'ဖိုင် @count ခု နောက်ခံတွင် အပ်လုဒ်တင်နေသည်',
      AppLocales.create.captureLive: 'တိုက်ရိုက် စကားပြောကို ဖမ်းယူပါ',
      AppLocales.create.captureLiveSub:
          'AtomicOS က အစည်းအဝေးကို ဖမ်းယူ၊ စာသားပြောင်းပြီး အလိုအလျောက် အနှစ်ချုပ်ပေးသည်။',
      AppLocales.create.sharedPayload: 'မျှဝေထားသော အကြောင်းအရာ',
      AppLocales.create.readyToImport: 'တင်သွင်းရန် အသင့်ဖြစ်ပြီ',
      AppLocales.create.uploadFile: 'ဖိုင် တင်ပါ',
      AppLocales.create.uploadFileSub:
          'အသံ၊ ပုံ သို့မဟုတ် စာရွက်စာတမ်းများ',
      AppLocales.create.noteTitle: 'မှတ်စု',
      AppLocales.create.noteSub: 'စာသား ရေးပါ သို့မဟုတ် paste လုပ်ပါ',
      AppLocales.create.shareTitle: 'အခြား app မှ မျှဝေပါ',
      AppLocales.create.shareSub: 'system share sheet မှတစ်ဆင့်',
      AppLocales.create.sharedItem: 'မျှဝေထားသော အရာ',
      AppLocales.create.noteDraft: 'မှတ်စု မူကြမ်း',
      AppLocales.create.nextSteps: 'နောက်ဆက်တွဲ အဆင့်များ',
      AppLocales.create.generateSummary: 'အနှစ်ချုပ် ဖန်တီးပါ',
      AppLocales.create.generateSummarySub: 'အကျဉ်းချုပ် ဗားရှင်း ဖန်တီးပါ',
      AppLocales.create.extractTasks: 'လုပ်ဆောင်ချက်များ ထုတ်ယူပါ',
      AppLocales.create.extractTasksSub:
          'မှတ်စုကို နောက်လုပ်ဆောင်ချက်များအဖြစ် ပြောင်းပါ',
      AppLocales.create.regenerate: 'ပြန်ထုတ်မည်',
      AppLocales.create.writeNoteFirst: 'မူကြမ်းထဲတွင် မှတ်စု အရင်ရေးပါ။',
      AppLocales.create.chipAudio: 'အသံ',
      AppLocales.create.chipVideo: 'ဗီဒီယို',
      AppLocales.create.chipDocuments: 'စာရွက်စာတမ်းများ',
      AppLocales.create.recordNow: 'ယခု ဖမ်းယူမည်',
      AppLocales.create.recordNowSub: 'AtomicOS ဖြင့် အသံ စတင်ဖမ်းယူပါ',
      AppLocales.create.noteFromShare: 'မျှဝေမှုမှ မှတ်စု ဖန်တီးပါ',
      AppLocales.create.noteFromShareSub:
          'စာသားအကြမ်းကို စနစ်တကျ မှတ်စုအဖြစ် ပြောင်းလဲပါ',
      AppLocales.create.askAboutThis: 'ဤအကြောင်း AtomicOS ကို မေးမည်',
      AppLocales.create.askAboutThisSub:
          'အနှစ်ချုပ်၊ ဆုံးဖြတ်ချက်နှင့် လုပ်ဆောင်ချက်များ ဖန်တီးပါ',
      AppLocales.create.attachExisting: 'ရှိပြီးသား မှတ်တမ်းနှင့် ချိတ်ဆက်ပါ',
      AppLocales.create.attachExistingSub:
          'ယခင် အစည်းအဝေး သို့မဟုတ် မှတ်စုနှင့် ပေါင်းစပ်ပါ',
      AppLocales.create.destination: 'ဦးတည်ရာ',
      AppLocales.create.destinationSub: 'မျှဝေစာသားမှ မှတ်တမ်းအသစ်',
      AppLocales.create.backendRoute: 'Backend လမ်းကြောင်း',
      AppLocales.create.backendRouteSub:
          'Creates via POST /v1/atoms/from-share',
      AppLocales.atom.inPlanner: 'Planner တွင် ရှိသည်',
      AppLocales.atom.addFilesHint: 'သင့်မှတ်စုများအတွက် ဖိုင်များ ထည့်ပါ။',
      AppLocales.atom.attachmentLimitHint:
          'ပုံ @imageMb MB အထိ · PDF နှင့် စာရွက်စာတမ်း @docMb MB အထိ',
      AppLocales.atom.videoNotSupported:
          'ဗီဒီယိုဖိုင် တင်ခြင်းကို မပံ့ပိုးသေးပါ။ PDF၊ စာရွက်စာတမ်း သို့မဟုတ် ပုံများကို ရွေးချယ်ပါ။',
      AppLocales.atom.fileTooLarge:
          '@name သည် ဖိုင်အရွယ်အစား ကြီးလွန်းသည် (@size)။ အများဆုံး @maxMb MB အထိသာ ခွင့်ပြုထားပါသည်။',
      AppLocales.atom.nothingHere: 'ဤနေရာတွင် ဘာမှ မရှိသေးပါ',
      AppLocales.atom.pullToRetry: 'ပြန်လည်စမ်းသပ်ရန် အောက်သို့ ဆွဲပါ။',
      AppLocales.calendar.pageHeader: 'ပြက္ခဒိန်',
      AppLocales.calendar.headerSub:
          'လာမည့် အစည်းအဝေးများကို ကြည့်ရှုပြီး live workspace သို့ တိုက်ရိုက်ဝင်ပါ။',
      AppLocales.calendar.metricVisible: 'မြင်နေရ',
      AppLocales.calendar.metricRange: 'အပိုင်းအခြား',
      AppLocales.calendar.metricDay: 'နေ့',
      AppLocales.calendar.openLiveView: 'တိုက်ရိုက်ကြည့်ရန် ဖွင့်ပါ',
      AppLocales.recording.liveMeeting: 'တိုက်ရိုက် အစည်းအဝေး',
      AppLocales.recording.languageTitle: 'မှတ်တမ်းတင်မည့် ဘာသာစကား',
      AppLocales.recording.languageSub:
          'ဤအသံဖမ်းမှု၏ တိုက်ရိုက်စာသားအတွက် အသုံးပြုသည်။',
      AppLocales.recording.languageUploadTitle: 'စာသားပြောင်းမည့် ဘာသာစကား',
      AppLocales.recording.languageUploadSub:
          'ဤအသံဖိုင် စာသားပြောင်းရန် အသုံးပြုသည်။',
      AppLocales.recording.captionsReconnecting:
          'တိုက်ရိုက်စာသား ပြန်လည်ချိတ်ဆက်နေသည် - အသံဖမ်းယူမှု ဆက်လက်လုပ်ဆောင်နေပါသည်။',
      AppLocales.recording.backgroundTip:
          'အော့ဖ်လိုင်းဖြစ်နေချိန်တွင်ပင် အသံကို စက်ထဲတွင် သိမ်းဆည်းထားပါသည်။ ဖန်သားပြင်ပိတ်ခြင်း သို့မဟုတ် အခြားအက်ပ်သို့ ပြောင်းသုံးနိုင်သော်လည်း AtomicOS ကို နောက်ခံတွင် ဖွင့်ထားပါ။',
      AppLocales.recording.end: 'ရပ်မည်',
      // Media
      AppLocales.media.playlistTitle: 'စာရင်း',
      AppLocales.media.playlistSubtitle: 'အသံ၊ ဗီဒီယို၊ ပုံနှင့် ဖိုင်များ',
      AppLocales.media.playlistEmpty: 'မီဒီယာ မရှိသေးပါ',
      AppLocales.media.playAll: 'အားလုံးဖွင့်',
      AppLocales.media.downloadAll: 'အားလုံး ဒေါင်း',
      AppLocales.media.downloadAllStarted: 'ဒေါင်းလုဒ် @count ခု စတင်ပြီး',
      AppLocales.media.downloadAllNone: 'ဒေါင်းလုဒ်အသစ် မရှိ',
      AppLocales.media.typeAudio: 'အသံ',
      AppLocales.media.typeVideo: 'ဗီဒီယို',
      AppLocales.media.typeImage: 'ပုံ',
      AppLocales.media.typeAttachment: 'ပူးတွဲဖိုင်',
      AppLocales.media.noPlayableMedia: 'ဖွင့်ရန် အသံ/ဗီဒီယို မရှိပါ',
      AppLocales.media.openUnsupported:
          'ဤဖိုင်အမျိုးအစားကို ဤနေရာတွင် ဖွင့်မရပါ',
      AppLocales.media.openFailed: 'ဖိုင်ကို ဖွင့်မရပါ',
      AppLocales.media.openNoViewer:
          'ဤဖိုင်အမျိုးအစားကို ဖွင့်မည့် အက်ပ် မရှိပါ',
      AppLocales.media.download: 'ဒေါင်းလုဒ်',
      AppLocales.media.downloading: 'ဒေါင်းနေသည်…',
      AppLocales.media.downloadProgress: 'ဒေါင်းနေသည်… @percent%',
      AppLocales.media.downloadQueued: 'စောင့်ဆိုင်းဆဲ',
      AppLocales.media.downloadPaused: 'ရပ်ထား · @percent%',
      AppLocales.media.pauseDownload: 'ခေတ္တရပ်',
      AppLocales.media.resumeDownload: 'ပြန်စမည်',
      AppLocales.media.processing: 'စီစဉ်နေသည်…',
      AppLocales.media.downloaded: 'ဒေါင်းပြီး',
      AppLocales.media.downloadFailed: 'ဒေါင်းမရပါ',
      AppLocales.media.removeDownload: 'ဒေါင်းလုဒ်ဖယ်ရှားမည်',
      AppLocales.media.removeDownloadTitle: 'ဒေါင်းလုဒ်ဖယ်ရှားမည်?',
      AppLocales.media.removeDownloadConfirm:
          'ဤစက်မှ offline မိတ္တူကို ဖယ်ရှားပါမည်။ နောက်မှ ပြန်ဒေါင်းလုဒ်လုပ်နိုင်ပါသည်။',
      AppLocales.media.cancelDownload: 'ဒေါင်းလုဒ်ပယ်ဖျက်မည်',
      AppLocales.media.cancelDownloadTitle: 'ဒေါင်းလုဒ်ပယ်ဖျက်မည်?',
      AppLocales.media.cancelDownloadConfirm:
          'ဤဒေါင်းလုဒ်၏ တိုးတက်မှုကို ပယ်ဖျက်ပါမည်။',
      AppLocales.media.downloadTooMany: 'ဒေါင်းလုဒ်များလွန်းနေသည်',
      AppLocales.media.downloadComplete: 'ဒေါင်းလုဒ်ပြီးပါပြီ',
      AppLocales.media.downloadCompleteNamed: '@title ဒေါင်းလုဒ်ပြီးပါပြီ',
      AppLocales.media.notificationChannelName: 'မီဒီယာ ဒေါင်းလုဒ်များ',
      AppLocales.media.uploadChannelName: 'အပ်လုဒ်များ',
      AppLocales.media.uploadChannelDescription:
          'နောက်ခံတွင် ဖိုင်များ အပ်လုဒ်တင်နေသည့် အခြေအနေကို ပြသသည်။',
      AppLocales.media.uploadComplete: 'အပ်လုဒ် ပြီးပါပြီ',
      AppLocales.media.uploadCompleteNamed: '@title အပ်လုဒ်တင်ပြီးပါပြီ',
      AppLocales.media.uploadFailed: 'အပ်လုဒ် မအောင်မြင်ပါ',
      AppLocales.media.uploading: 'အပ်လုဒ်တင်နေသည်',
      AppLocales.media.voiceRecording: 'အသံဖမ်းယူမှု',
      AppLocales.media.uploadFailedRetry:
          'အပ်လုဒ် မအောင်မြင်ပါ။ ထပ်စမ်းရန် နှိပ်ပါ။',
      AppLocales.media.uploadFailedConnection:
          'ဆာဗာသို့ မချိတ်ဆက်နိုင်ပါ။ အင်တာနက် စစ်ဆေးပြီး ထပ်စမ်းပါ။',
      AppLocales.media.uploadPendingAttach:
          'သိမ်းဆည်းပြီးပါပြီ၊ မှတ်တမ်းနှင့် ချိတ်ဆက်မှု မအောင်မြင်ပါ။ ထပ်စမ်းပါ။',
      AppLocales.media.uploadSessionRenewed:
          'သင့် session သက်တမ်းကုန်သွားပါပြီ။ ထပ်စမ်းရန် နှိပ်ပါ။',
      AppLocales.media.uploadInterrupted:
          'အပ်လုဒ် ရပ်တန့်ခံခဲ့ရပါသည်။ ထပ်စမ်းပါ။',
      AppLocales.media.uploadFailedTooLarge:
          'ဖိုင်အရွယ်အစား ကြီးလွန်းပါသည်။ ချုံ့၍ ပြန်ပို့ရန် ထပ်စမ်းပါ။',
      AppLocales.media.uploadFailedRejected:
          'ဆာဗာမှ ဤဖိုင်အမျိုးအစား သို့မဟုတ် အရွယ်အစားကို လက်မခံပါ။ သိမ်းထားသော စာသားကို ဆက်လက်ထိန်းသိမ်းထားပါသည်။',
      AppLocales.media.recordingSavedOffline:
          'အသံဖမ်းမှုကို စက်ထဲတွင် သိမ်းဆည်းထားပြီး အင်တာနက်ပြန်ရချိန်တွင် အလိုအလျောက် ပို့ပေးပါမည်။',
      AppLocales.media.notificationChannelDescription:
          'Offline မီဒီယာ ဒေါင်းလုဒ်အခြေအနေ',
      AppLocales.media.offlineEmptyTitle: 'ဒေါင်းလုဒ်လုပ်ထားသော ဗီဒီယို မရှိပါ',
      AppLocales.media.offlineEmptyMessage:
          'အင်တာနက်မရှိချိန်တွင် ကြည့်ရှုရန် ဒေါင်းလုဒ်လုပ်ထားသော ဗီဒီယို မရှိသေးပါ။ အင်တာနက်ဖွင့်၍ တိုက်ရိုက်ကြည့်ရှုပါ သို့မဟုတ် အော့ဖ်လိုင်းကြည့်ရှုရန် ဒေါင်းလုဒ်လုပ်ပါ။',
      AppLocales.media.removeDownloadStorageConfirm:
          '"@title" ကို ဒေါင်းလုဒ်စာရင်းမှ ဖယ်ရှားမည်လား? စက်တွင်းနေရာ @size လွတ်သွားပါမည်။',
      AppLocales.media.removeDownloadWithSize: 'ဖယ်ရှားမည် (@size)',
      AppLocales.media.freedStorage:
          '"@title" ကို ဖယ်ရှားပြီး @size နေရာလွတ်ရရှိခဲ့သည်။',
      AppLocales.media.downloadWithSize: 'ဒေါင်းလုဒ် (@size)',
      AppLocales.media.downloadedWithSize: 'ဒေါင်းပြီး · @size',

      // Audio
      AppLocales.audio.title: 'အသံစာရင်း',
      AppLocales.audio.playAll: 'အားလုံးဖွင့်',
      AppLocales.audio.nowPlaying: 'ဖွင့်နေသည်',
      AppLocales.audio.play: 'ဖွင့်',
      AppLocales.audio.pause: 'ရပ်',
      AppLocales.audio.next: 'ရှေ့',
      AppLocales.audio.previous: 'နောက်',
      AppLocales.audio.playlistSubtitle: 'နမူနာ',
      AppLocales.audio.playbackFailed: 'ဖွင့်၍မရပါ။ ထပ်စမ်းပါ။',
      AppLocales.audio.close: 'ပိတ်',
      AppLocales.audio.empty: 'အသံဖိုင် မရှိသေး',
      AppLocales.audio.lyrics: 'သီချင်းစာသား',
      AppLocales.audio.lyricsLoading: 'စာသား ဖွင့်နေသည်…',
      AppLocales.audio.lyricsUnavailable: 'သီချင်းစာသား မရှိပါ',
      AppLocales.audio.lyricsLoadFailed:
          'စာသား ဖွင့်၍မရပါ။ ထပ်စမ်းပါ။',
      AppLocales.audio.lyricsTrack: 'စာသား',
      AppLocales.video.title: 'ဗီဒီယိုစာရင်း',
      AppLocales.video.playAll: 'အားလုံးဖွင့်',
      AppLocales.video.nowPlaying: 'ဖွင့်နေသည်',
      AppLocales.video.play: 'ဖွင့်',
      AppLocales.video.pause: 'ရပ်',
      AppLocales.video.next: 'ရှေ့',
      AppLocales.video.previous: 'နောက်',
      AppLocales.video.playlistSubtitle: 'ဗီဒီယိုများ',
      AppLocales.video.playbackFailed:
          'ဤဗီဒီယိုကို ဖွင့်၍မရပါ။ ထပ်စမ်းကြည့်ပါ။',
      AppLocales.video.close: 'ပိတ်မည်',
      AppLocales.video.empty: 'ဗီဒီယိုများ မရှိသေးပါ',
      AppLocales.video.settings: 'ဆက်တင်များ',
      AppLocales.video.playbackSpeed: 'ဖွင့်နှုန်း',
      AppLocales.video.speedNormal: 'ပုံမှန်',
      AppLocales.video.volume: 'အသံအတိုး',
      AppLocales.video.subtitles: 'စာတန်းထိုး',
      AppLocales.video.subtitlesOff: 'ပိတ်မည်',
      AppLocales.video.subtitlesUnavailable: 'ဤဗီဒီယိုအတွက် စာတန်းထိုး မရှိပါ',
      AppLocales.video.captions: 'စာတန်းထိုး',
      AppLocales.recap.title: 'သင့်အနှစ်ချုပ်',
      AppLocales.recap.periodWeek: 'အပတ်',
      AppLocales.recap.periodMonth: 'လ',
      AppLocales.recap.periodYear: 'နှစ်',
      AppLocales.recap.firstNumbersTag: 'ပထမဆုံး ကိန်းဂဏန်းများ',
      AppLocales.recap.meetingsLabel: 'အစည်းအဝေး @count ခု',
      AppLocales.recap.meetingsLabelOne: 'အစည်းအဝေး @count ခု',
      AppLocales.recap.notesLabel: 'မှတ်စု @count ခု',
      AppLocales.recap.notesLabelOne: 'မှတ်စု @count ခု',
      AppLocales.recap.atomsLabel: 'မှတ်တမ်း @count ခု',
      AppLocales.recap.atomsLabelOne: 'မှတ်တမ်း @count ခု',
      AppLocales.recap.minutesLabel: '@count မိနစ်',
      AppLocales.recap.minutesLabelOne: '@count မိနစ်',
      AppLocales.recap.busiestDayLabel: '@day အလုပ်အများဆုံးနေ့',
      AppLocales.recap.peopleMetLabel: 'လူ @count ဦးနှင့် တွေ့ဆုံခဲ့',
      AppLocales.recap.noPeopleYet: 'အစည်းအဝေး မှတ်တမ်းများမှ လူများ ပေါ်လာပါမည်',
      AppLocales.recap.topThemesTag: 'ထိပ်တန်း Space နှင့် ခေါင်းစဉ်များ',
      AppLocales.recap.topNeuronLabel: 'ထိပ်တန်း Space - @name (@count)',
      AppLocales.recap.topKeywordsHeading: 'အဓိက ခေါင်းစဉ်များ',
      AppLocales.recap.topPeopleHeading: 'တွေ့ဆုံသူများ',
      AppLocales.recap.emptyThemesSub:
          'အစည်းအဝေးနှင့် မှတ်စုများ ပိုမိုသိမ်းဆည်းလာသည်နှင့်အမျှ ခေါင်းစဉ်နှင့် လူများ ဤနေရာတွင် ပေါ်လာပါမည်။',
      AppLocales.recap.shareCard: 'မျှဝေ',
      AppLocales.recap.copySummary: 'စာကူး',
      AppLocales.recap.copiedSummary: 'ကူးယူပြီး',
      AppLocales.recap.cardSaved: 'ကတ်ပုံ သိမ်းပြီး',
      AppLocales.recap.shareFailed: 'မျှဝေ၍မရပါ',
      AppLocales.recap.loadFailed: 'ဖွင့်၍မရပါ',
      AppLocales.recap.emptyTitle: 'သင့်အနှစ်ချုပ်သည် မှတ်တမ်းတစ်ခုမှ စတင်သည်',
      AppLocales.recap.emptySub:
          'အစည်းအဝေး မှတ်တမ်းတင်ပါ၊ မှတ်စုရေးပါ သို့မဟုတ် ဖိုင်တင်ပြီး သင့်တိုးတက်မှုကို ကြည့်ရှုပါ။',
      AppLocales.recap.startFirstAtom: 'အသံဖမ်းမည်',
      AppLocales.recap.createAtom: 'မှတ်စု ရေးမည်',
      AppLocales.recap.personaFreshStart: 'အစပြုသူ',
      AppLocales.recap.personaConnector: 'ဆက်သွယ်သူ',
      AppLocales.recap.personaDeepFocus: 'နက်ရှိုင်းလေ့လာသူ',
      AppLocales.recap.personaSparkWriter: 'အတွေးဖန်တီးသူ',
      AppLocales.recap.personaSteadyBuilder: 'တည်ငြိမ်တည်ဆောက်သူ',
      AppLocales.recap.promoTagline:
          'အစည်းအဝေးတိုင်းကို ရှင်းလင်းသော မှတ်စုဖြစ်စေပါ',
      AppLocales.recap.promoCta: '@app ကို အခမဲ့ စမ်းသုံးပါ',
      AppLocales.recap.shareCaptionWithUrl:
          '@app တွင် ကျွန်ုပ်၏ @period အနှစ်ချုပ် - @metric။ @url တွင် စမ်းသုံးကြည့်ပါ',
      AppLocales.recap.shareCaption:
          '@app တွင် ကျွန်ုပ်၏ @period အနှစ်ချုပ် - @metric',
    },
  };
}
