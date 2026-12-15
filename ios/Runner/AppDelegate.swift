import AVFoundation
import BackgroundTasks
import EventKit
import Flutter
import MediaPlayer
import UIKit
import background_downloader

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var mediaDownloadLiveActivityChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    application.beginReceivingRemoteControlEvents()

    BDPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }

    // Background calendar sync - BGTaskScheduler handlers must be registered
    // before the app finishes launching.
    BGTaskScheduler.shared.register(
      forTaskWithIdentifier: CalendarBackgroundSync.taskIdentifier,
      using: nil
    ) { task in
      guard let refreshTask = task as? BGAppRefreshTask else { return }
      CalendarBackgroundSync.shared.handle(task: refreshTask)
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ application: UIApplication,
    handleEventsForBackgroundURLSession identifier: String,
    completionHandler: @escaping () -> Void
  ) {
    if BDPlugin.handleEventsForBackgroundURLSession(
      identifier: identifier,
      completionHandler: completionHandler
    ) {
      return
    }
    super.application(
      application,
      handleEventsForBackgroundURLSession: identifier,
      completionHandler: completionHandler
    )
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()

    let nowPlayingChannel = FlutterMethodChannel(
      name: "atomicos/now_playing",
      binaryMessenger: messenger
    )
    nowPlayingChannel.setMethodCallHandler { call, result in
      let center = MPNowPlayingInfoCenter.default()
      switch call.method {
      case "setPlaybackState":
        let playing = (call.arguments as? [String: Any])?["playing"] as? Bool ?? false
        if #available(iOS 13.0, *) {
          center.playbackState = playing ? .playing : .paused
        }
        if var info = center.nowPlayingInfo {
          info[MPNowPlayingInfoPropertyPlaybackRate] = playing ? 1.0 : 0.0
          center.nowPlayingInfo = info
        }
        result(nil)
      case "clear":
        center.nowPlayingInfo = nil
        if #available(iOS 13.0, *) {
          center.playbackState = .stopped
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    let mediaChannel = FlutterMethodChannel(
      name: "atomicos/media_download_live_activity",
      binaryMessenger: messenger
    )
    mediaDownloadLiveActivityChannel = mediaChannel
    mediaChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "takePending":
        result(MediaDownloadLiveActivityActionStore.takePending())
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    NotificationCenter.default.addObserver(
      forName: MediaDownloadLiveActivityActionStore.didEnqueueNotification,
      object: nil,
      queue: .main
    ) { [weak self] notification in
      self?.mediaDownloadLiveActivityChannel?.invokeMethod(
        "action",
        arguments: notification.userInfo
      )
    }

    // ===== Google Calendar integration - same channel contract as Android =====
    CalendarBackgroundSync.shared.attach(mainMessenger: messenger)

    FlutterMethodChannel(name: "atomicos/calendar", binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        CalendarBridge.shared.handle(call: call, result: result)
      }

    CalendarWatcher.shared.attach(
      FlutterMethodChannel(name: "atomicos/calendar_events", binaryMessenger: messenger)
    )

    FlutterMethodChannel(name: "atomicos/audio_session", binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        switch call.method {
        case "configureFarField":
          result(self.configureFarFieldAudioSession())
        case "compressWavToM4a":
          guard let args = call.arguments as? [String: Any],
                let inputPath = args["inputPath"] as? String,
                let outputPath = args["outputPath"] as? String else {
            result(nil)
            return
          }
          let bitRate = (args["bitRate"] as? Int) ?? 32_000
          self.compressWavToM4a(
            inputPath: inputPath,
            outputPath: outputPath,
            bitRate: bitRate,
            completion: { path in
              DispatchQueue.main.async {
                result(path)
              }
            }
          )
        default:
          result(FlutterMethodNotImplemented)
        }
      }
  }

  private func compressWavToM4a(
    inputPath: String,
    outputPath: String,
    bitRate: Int,
    completion: @escaping (String?) -> Void
  ) {
    DispatchQueue.global(qos: .userInitiated).async {
      let inputUrl = URL(fileURLWithPath: inputPath)
      let outputUrl = URL(fileURLWithPath: outputPath)
      try? FileManager.default.removeItem(at: outputUrl)

      let asset = AVURLAsset(url: inputUrl)
      guard let track = asset.tracks(withMediaType: .audio).first,
            let reader = try? AVAssetReader(asset: asset),
            let writer = try? AVAssetWriter(outputURL: outputUrl, fileType: .m4a) else {
        completion(nil)
        return
      }

      let readerSettings: [String: Any] = [
        AVFormatIDKey: kAudioFormatLinearPCM,
        AVSampleRateKey: 16_000,
        AVNumberOfChannelsKey: 1,
        AVLinearPCMBitDepthKey: 16,
        AVLinearPCMIsFloatKey: false,
        AVLinearPCMIsBigEndianKey: false,
        AVLinearPCMIsNonInterleaved: false
      ]
      let readerOutput = AVAssetReaderTrackOutput(track: track, outputSettings: readerSettings)
      readerOutput.alwaysCopiesSampleData = false
      guard reader.canAdd(readerOutput) else {
        completion(nil)
        return
      }
      reader.add(readerOutput)

      let writerSettings: [String: Any] = [
        AVFormatIDKey: kAudioFormatMPEG4AAC,
        AVSampleRateKey: 16_000,
        AVNumberOfChannelsKey: 1,
        AVEncoderBitRateKey: bitRate
      ]
      let writerInput = AVAssetWriterInput(mediaType: .audio, outputSettings: writerSettings)
      writerInput.expectsMediaDataInRealTime = false
      guard writer.canAdd(writerInput) else {
        completion(nil)
        return
      }
      writer.add(writerInput)

      guard writer.startWriting(), reader.startReading() else {
        completion(nil)
        return
      }
      writer.startSession(atSourceTime: .zero)

      let queue = DispatchQueue(label: "com.rex9.atomicos.audio.compress")
      writerInput.requestMediaDataWhenReady(on: queue) {
        while writerInput.isReadyForMoreMediaData {
          if let sampleBuffer = readerOutput.copyNextSampleBuffer() {
            if !writerInput.append(sampleBuffer) {
              reader.cancelReading()
              writer.cancelWriting()
              completion(nil)
              return
            }
          } else {
            writerInput.markAsFinished()
            writer.finishWriting {
              if writer.status == .completed && FileManager.default.fileExists(atPath: outputPath) {
                completion(outputPath)
              } else {
                try? FileManager.default.removeItem(at: outputUrl)
                completion(nil)
              }
            }
            return
          }
        }
      }
    }
  }

  private func configureFarFieldAudioSession() -> Bool {
    let session = AVAudioSession.sharedInstance()
    do {
      try session.setCategory(
        .playAndRecord,
        mode: .measurement,
        options: [.defaultToSpeaker, .allowBluetooth, .allowBluetoothA2DP, .mixWithOthers]
      )
      try session.setActive(true)
      if session.isInputGainSettable {
        try session.setInputGain(1.0)
      }
      return true
    } catch {
      return false
    }
  }
}

// MARK: - Google Calendar (EventKit) - twin of the Android CalendarBridge

/// EventKit-backed calendar bridge. Method names and payload shapes mirror
/// `CalendarBridge.kt` so the Dart layer is platform-agnostic.
final class CalendarBridge {
  static let shared = CalendarBridge()
  private let store = EKEventStore()

  func handle(call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "hasPermissions":
      result(hasPermissions())
    case "requestPermissions":
      requestPermissions(result: result)
    case "listCalendars":
      result(listCalendars())
    case "listUpcomingEvents":
      result(listUpcomingEvents(call: call))
    case "createOrUpdateEvent":
      result(upsertEvent(call: call))
    case "deleteEvent":
      result(deleteEvent(call: call))
    case "startWatching":
      CalendarWatcher.shared.start()
      result(true)
    case "stopWatching":
      CalendarWatcher.shared.stop()
      result(true)
    case "scheduleBackgroundSync":
      CalendarBackgroundSync.shared.schedule()
      result(true)
    case "cancelBackgroundSync":
      CalendarBackgroundSync.shared.cancel()
      result(true)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func hasPermissions() -> Bool {
    let status = EKEventStore.authorizationStatus(for: .event)
    if #available(iOS 17.0, *) {
      return status == .fullAccess
    }
    return status == .authorized
  }

  private func requestPermissions(result: @escaping FlutterResult) {
    if #available(iOS 17.0, *) {
      store.requestFullAccessToEvents { granted, _ in
        DispatchQueue.main.async { result(granted) }
      }
    } else {
      store.requestAccess(to: .event) { granted, _ in
        DispatchQueue.main.async { result(granted) }
      }
    }
  }

  private func listCalendars() -> [[String: Any?]] {
    store.calendars(for: .event).map { calendar in
      [
        "id": calendar.calendarIdentifier,
        "name": calendar.title,
        "accountName": calendar.source?.title ?? "",
        "isReadOnly": !calendar.allowsContentModifications,
      ]
    }
  }

  private func listUpcomingEvents(call: FlutterMethodCall) -> [[String: Any?]] {
    let args = call.arguments as? [String: Any]
    let startMillis = (args?["startMillis"] as? NSNumber)?.doubleValue
      ?? Date().timeIntervalSince1970 * 1000
    let endMillis = (args?["endMillis"] as? NSNumber)?.doubleValue
      ?? startMillis + 7 * 24 * 60 * 60 * 1000
    let start = Date(timeIntervalSince1970: startMillis / 1000)
    let end = Date(timeIntervalSince1970: endMillis / 1000)
    let calendars = store.calendars(for: .event).filter {
      $0.allowsContentModifications && $0.type != .birthday && $0.type != .subscription
    }
    if calendars.isEmpty { return [] }
    let predicate = store.predicateForEvents(withStart: start, end: end, calendars: calendars)
    return store.events(matching: predicate)
      .filter { event in
        guard event.status != .canceled, !event.isAllDay else { return false }
        let declined = event.attendees?.contains {
          $0.isCurrentUser && $0.participantStatus == .declined
        } ?? false
        return !declined
      }
      .sorted { $0.startDate < $1.startDate }
      .map { event in
        [
          "eventId": event.eventIdentifier ?? "",
          "calendarId": event.calendar?.calendarIdentifier ?? "",
          "title": event.title ?? "",
          "startMillis": Int(event.startDate.timeIntervalSince1970 * 1000),
          "endMillis": Int(event.endDate.timeIntervalSince1970 * 1000),
          "allDay": event.isAllDay,
          "contacts": extractContacts(from: event),
        ]
      }
  }

  private func extractContacts(from event: EKEvent) -> [[String: Any]] {
    guard let rawAttendees = event.attendees, !rawAttendees.isEmpty else {
      return []
    }

    var results: [[String: Any]] = []
    for participant in rawAttendees {
      if participant.participantType != .person && participant.participantType != .unknown {
        continue
      }
      let email = extractEmail(from: participant)
      guard !email.isEmpty else { continue }

      results.append([
        "email": email,
        "name": participant.name ?? "",
        "rsvp_status": mapParticipantStatus(participant.participantStatus),
        "is_current_user": participant.isCurrentUser,
      ])
    }
    return results
  }

  private func extractEmail(from participant: EKParticipant) -> String {
    let rawUrl = participant.url.absoluteString
    guard rawUrl.lowercased().hasPrefix("mailto:") else { return "" }
    let stripped = String(rawUrl.dropFirst("mailto:".count))
    let decoded = (stripped.removingPercentEncoding ?? stripped)
      .trimmingCharacters(in: .whitespacesAndNewlines)
      .lowercased()
    return decoded.contains("@") ? decoded : ""
  }

  private func mapParticipantStatus(_ status: EKParticipantStatus) -> String {
    switch status {
    case .accepted:
      return "accepted"
    case .tentative:
      return "tentative"
    case .declined:
      return "declined"
    default:
      return "needs_action"
    }
  }

  private func upsertEvent(call: FlutterMethodCall) -> String? {
    let args = call.arguments as? [String: Any]
    guard
      let calendarId = args?["calendarId"] as? String,
      let startMillis = (args?["startMillis"] as? NSNumber)?.doubleValue,
      let endMillis = (args?["endMillis"] as? NSNumber)?.doubleValue
    else { return nil }

    let title = args?["title"] as? String ?? "AtomicOS meeting"
    let description = args?["description"] as? String
    let reminderMinutes = (args?["reminderMinutes"] as? NSNumber)?.intValue

    let event: EKEvent
    var isNew = false
    if let eventId = args?["eventId"] as? String, !eventId.isEmpty,
       let existing = store.event(withIdentifier: eventId) {
      event = existing
    } else {
      event = EKEvent(eventStore: store)
      isNew = true
    }

    if let calendar = store.calendar(withIdentifier: calendarId) {
      event.calendar = calendar
    } else if let fallback = store.defaultCalendarForNewEvents {
      event.calendar = fallback
    } else {
      return nil
    }

    event.title = title
    event.notes = description
    event.startDate = Date(timeIntervalSince1970: startMillis / 1000)
    event.endDate = Date(timeIntervalSince1970: endMillis / 1000)
    if isNew, let minutes = reminderMinutes, minutes >= 0 {
      event.addAlarm(EKAlarm(relativeOffset: TimeInterval(-minutes * 60)))
    }

    do {
      try store.save(event, span: .thisEvent)
      return event.eventIdentifier
    } catch {
      return nil
    }
  }

  private func deleteEvent(call: FlutterMethodCall) -> Bool {
    guard
      let eventId = (call.arguments as? [String: Any])?["eventId"] as? String,
      let event = store.event(withIdentifier: eventId)
    else { return false }
    do {
      try store.remove(event, span: .thisEvent)
      return true
    } catch {
      return false
    }
  }
}

// MARK: - Live calendar observer (EKEventStoreChanged)

/// Notifies Dart when the calendar store changes (debounced), so reminders
/// re-arm within seconds while the app is alive - the twin of CalendarWatcher.kt.
final class CalendarWatcher {
  static let shared = CalendarWatcher()
  private var channel: FlutterMethodChannel?
  private var observer: NSObjectProtocol?
  private var pending: DispatchWorkItem?

  func attach(_ methodChannel: FlutterMethodChannel) {
    channel = methodChannel
  }

  func start() {
    guard observer == nil else { return }
    observer = NotificationCenter.default.addObserver(
      forName: .EKEventStoreChanged,
      object: nil,
      queue: .main
    ) { [weak self] _ in
      self?.schedule()
    }
  }

  func stop() {
    if let observer = observer {
      NotificationCenter.default.removeObserver(observer)
      self.observer = nil
    }
    pending?.cancel()
    pending = nil
  }

  private func schedule() {
    pending?.cancel()
    let work = DispatchWorkItem { [weak self] in
      self?.channel?.invokeMethod("calendarChanged", arguments: nil)
    }
    pending = work
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: work)
  }
}

// MARK: - Background calendar sync (BGAppRefreshTask)

/// Opportunistic background refresh - iOS decides when it runs (typically
/// every few hours, not a fixed 15-minute cadence). If the app process is
/// alive it pokes the main engine; otherwise it boots a headless engine and
/// runs the same `calendarSyncMain` entry point as Android.
final class CalendarBackgroundSync {
  static let shared = CalendarBackgroundSync()
  static let taskIdentifier = "com.rex9.atomicos.calendar-sync"

  private var mainMessenger: FlutterBinaryMessenger?
  private var headlessEngine: FlutterEngine?

  func attach(mainMessenger: FlutterBinaryMessenger) {
    self.mainMessenger = mainMessenger
  }

  func schedule() {
    let request = BGAppRefreshTaskRequest(identifier: Self.taskIdentifier)
    request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)
    do {
      try BGTaskScheduler.shared.submit(request)
    } catch {
      // Background refresh unavailable (simulator, disabled in settings) -
      // the app-open refresh still covers the user.
    }
  }

  func cancel() {
    BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: Self.taskIdentifier)
  }

  func handle(task: BGAppRefreshTask) {
    // BG tasks are one-shot - re-arm for the next window immediately.
    schedule()

    // Process alive (suspended, not killed): the main engine is there - just
    // poke it and let the Dart layer re-arm reminders.
    if let messenger = mainMessenger {
      FlutterMethodChannel(
        name: "atomicos/calendar_events",
        binaryMessenger: messenger
      ).invokeMethod("calendarChanged", arguments: nil)
      task.setTaskCompleted(success: true)
      return
    }

    runHeadlessSync(task: task)
  }

  private func runHeadlessSync(task: BGAppRefreshTask) {
    DispatchQueue.main.async { [weak self] in
      guard let self = self, self.headlessEngine == nil else {
        task.setTaskCompleted(success: false)
        return
      }

      let engine = FlutterEngine(name: "atomicos-calendar-sync", project: nil)
      GeneratedPluginRegistrant.register(with: engine)
      let messenger = engine.binaryMessenger

      FlutterMethodChannel(name: "atomicos/calendar", binaryMessenger: messenger)
        .setMethodCallHandler { call, result in
          CalendarBridge.shared.handle(call: call, result: result)
        }

      FlutterMethodChannel(name: "atomicos/calendar_sync", binaryMessenger: messenger)
        .setMethodCallHandler { [weak self] call, result in
          if call.method == "done" {
            result(nil)
            self?.headlessEngine?.destroyContext()
            self?.headlessEngine = nil
            task.setTaskCompleted(success: true)
          } else {
            result(FlutterMethodNotImplemented)
          }
        }

      self.headlessEngine = engine
      engine.run(withEntrypoint: "calendarSyncMain", libraryURI: nil)

      // Safety net - never leave the BG task hanging.
      DispatchQueue.main.asyncAfter(deadline: .now() + 90) { [weak self] in
        if self?.headlessEngine != nil {
          self?.headlessEngine?.destroyContext()
          self?.headlessEngine = nil
          task.setTaskCompleted(success: false)
        }
      }
    }
  }
}
