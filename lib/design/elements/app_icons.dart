// lib/design/elements/app_icons.dart
import 'package:flutter/material.dart';

/// Central icon registry. Every icon used anywhere in the app MUST be
/// declared here and accessed via [Design.icons]. Never reference [Icons]
/// directly outside of this file.
class AppIcons {
  const AppIcons();

  // ── Feedback ───────────────────────────────────────────────────
  IconData get error => Icons.error_outline_rounded;
  IconData get warning => Icons.warning_amber_rounded;
  IconData get success => Icons.check_circle_outline_rounded;
  IconData get info => Icons.info_outline_rounded;
  IconData get check => Icons.check_circle_outline_rounded;

  // ── Theme ──────────────────────────────────────────────────────
  IconData get lightMode => Icons.light_mode_rounded;
  IconData get darkMode => Icons.dark_mode_rounded;
  IconData get brightness => Icons.brightness_auto_rounded;

  // ── Navigation / Actions ───────────────────────────────────────
  IconData get backArrow => Icons.arrow_back_rounded;
  IconData get arrowForward => Icons.arrow_forward_rounded;
  IconData get leftArrow => Icons.chevron_left_rounded;
  IconData get rightArrow => Icons.chevron_right_rounded;
  IconData get downArrow => Icons.arrow_drop_down_rounded;
  IconData get close => Icons.close_rounded;
  IconData get add => Icons.add_rounded;
  IconData get menu => Icons.menu_rounded;
  IconData get more => Icons.more_horiz_rounded;
  IconData get search => Icons.search_rounded;
  IconData get filter => Icons.tune_rounded;
  IconData get bolt => Icons.bolt_rounded;
  IconData get route => Icons.alt_route_rounded;
  IconData get task => Icons.task_alt_rounded;
  IconData get report => Icons.insert_chart_outlined_rounded;
  IconData get atomAdd => Icons.widgets_outlined;
  IconData get link => Icons.link_rounded;
  IconData get shareIos => Icons.ios_share_rounded;
  IconData get clipboard => Icons.event_note_outlined;
  IconData get send => Icons.send_rounded;
  IconData get feedback => Icons.feedback_outlined;
  IconData get delete => Icons.delete_outline;
  IconData get deleteForever => Icons.delete_forever_outlined;
  IconData get deleteSweep => Icons.delete_sweep_outlined;
  IconData get upload => Icons.upload_file_rounded;
  IconData get import => Icons.file_download_outlined;
  IconData get attachment => Icons.attach_file_rounded;
  IconData get note => Icons.sticky_note_2_outlined;
  IconData get sparkles => Icons.auto_awesome_rounded;
  IconData get brain => Icons.psychology_rounded;
  IconData get audioWave => Icons.graphic_eq_rounded;
  IconData get pause => Icons.pause_rounded;
  IconData get clock => Icons.access_time_rounded;
  IconData get calendar => Icons.calendar_month_rounded;
  IconData get folder => Icons.folder_copy_outlined;
  IconData get category => Icons.sell_outlined;
  IconData get space => Icons.view_in_ar_outlined;
  IconData get emptyBox => Icons.inventory_2_outlined;
  IconData get inbox => Icons.inbox_outlined;
  IconData get micOutline => Icons.mic_none_rounded;
  IconData get home => Icons.home_outlined;
  IconData get history => Icons.history_rounded;
  IconData get receipt => Icons.receipt_long_rounded;
  IconData get premium => Icons.workspace_premium_outlined;
  IconData get refresh => Icons.refresh_rounded;
  IconData get replay10 => Icons.replay_10_rounded;
  IconData get forward10 => Icons.forward_10_rounded;
  IconData get pictureAsPdf => Icons.picture_as_pdf_rounded;
  IconData get docFile => Icons.description_outlined;
  IconData get imageFile => Icons.image_outlined;
  IconData get videoFile => Icons.movie_outlined;
  IconData get voiceOver => Icons.record_voice_over_rounded;
  IconData get checkCircle => Icons.check_circle_rounded;
  IconData get personOutline => Icons.person_outline_rounded;
  IconData get radioUnchecked => Icons.radio_button_unchecked_rounded;

  // ── User / Auth ────────────────────────────────────────────────
  IconData get logout => Icons.logout_rounded;
  IconData get person => Icons.person_rounded;
  IconData get lock => Icons.lock_rounded;
  IconData get mailCheck => Icons.mark_email_read_outlined;
  IconData get edit => Icons.edit_rounded;
  IconData get camera => Icons.photo_camera_rounded;
  IconData get gallery => Icons.photo_library_rounded;

  // ── Settings / UI ─────────────────────────────────────────────
  IconData get settings => Icons.settings_outlined;
  IconData get language => Icons.language_rounded;
  IconData get bell => Icons.notifications_outlined;
  IconData get bellActive => Icons.notifications_rounded;
  IconData get bellAlert => Icons.notifications_active_outlined;
  IconData get checkAll => Icons.done_all_rounded;
  IconData get openLink => Icons.open_in_new_rounded;

  // ── Chat / AI ─────────────────────────────────────────────────
  IconData get forum => Icons.forum_outlined;
  IconData get chat => Icons.chat_bubble_outline;
  IconData get mic => Icons.mic_rounded;
  IconData get stop => Icons.stop_rounded;
  IconData get play => Icons.play_arrow_rounded;
  IconData get speaker => Icons.volume_up_rounded;
  IconData get volumeOff => Icons.volume_off_rounded;
  IconData get volumeDown => Icons.volume_down_rounded;
  IconData get listCheck => Icons.check_rounded;

  // ── Audio ─────────────────────────────────────────────────────
 
  IconData get skipNext => Icons.skip_next_rounded;
  IconData get skipPrevious => Icons.skip_previous_rounded;
  IconData get musicNote => Icons.music_note_rounded;
  IconData get playlist => Icons.queue_music_rounded;
  IconData get chevronDown => Icons.expand_more_rounded;
  IconData get videoLibrary => Icons.video_library_rounded;
  IconData get captions => Icons.closed_caption_outlined;
  IconData get captionsActive => Icons.closed_caption;
  IconData get lyrics => Icons.lyrics_outlined;
  IconData get lyricsActive => Icons.lyrics;
  IconData get download => Icons.download_rounded;
  IconData get downloadDone => Icons.download_done_rounded;
  IconData get downloadCancel => Icons.cancel_outlined;
  IconData get downloadResume => Icons.play_arrow_rounded;
  IconData get image => Icons.image_outlined;
  IconData get arrowUp => Icons.arrow_upward_rounded;
  IconData get northEast => Icons.north_east_rounded;

  // ── Payment / Subscription ────────────────────────────────────
  IconData get activeSubscription => Icons.check_circle_outline;
  IconData get scheduledCancel => Icons.access_time;
  IconData get canceledSubscription => Icons.cancel_outlined;
  IconData get coupon => Icons.local_offer_outlined;
  IconData get discount => Icons.percent_rounded;

  // ── Network / Connectivity ─────────────────────────────────────
  IconData get wifi => Icons.wifi_rounded;
  IconData get wifiOff => Icons.wifi_off_rounded;

  // ── Dev / Debug ───────────────────────────────────────────────
  IconData get bug => Icons.bug_report_outlined;
}
