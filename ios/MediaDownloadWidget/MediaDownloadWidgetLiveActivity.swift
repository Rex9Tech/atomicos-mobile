//
//  MediaDownloadWidgetLiveActivity.swift
//  MediaDownloadWidget
//

import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

@available(iOSApplicationExtension 16.1, *)
struct MediaDownloadWidgetLiveActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: LiveActivitiesAppAttributes.self) { context in
      let kind = Self.kind(from: context.attributes)
      if kind == "recording" {
        Self.recordingLockScreenView(attributes: context.attributes)
      } else {
        Self.downloadLockScreenView(attributes: context.attributes)
      }
    } dynamicIsland: { context in
      let kind = Self.kind(from: context.attributes)
      if kind == "recording" {
        return Self.recordingDynamicIsland(attributes: context.attributes)
      }
      return Self.downloadDynamicIsland(attributes: context.attributes)
    }
  }

  @ViewBuilder
  private static func downloadLockScreenView(attributes: LiveActivitiesAppAttributes) -> some View {
    let title = Self.title(from: attributes, fallback: "Downloading")
    let progress = Self.progress(from: attributes)
    let paused = Self.paused(from: attributes)
    let assetId = Self.assetId(from: attributes)

    VStack(alignment: .leading, spacing: 8) {
      Text(title)
        .font(.headline)
        .lineLimit(2)

      ProgressView(value: Double(progress), total: 100)
        .tint(.accentColor)

      HStack {
        Text(paused ? "Paused · \(progress)%" : "\(progress)%")
          .font(.caption)
          .foregroundStyle(.secondary)

        Spacer()

        if !assetId.isEmpty {
          Self.controlButton(paused: paused, assetId: assetId)
        }
      }
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 12)
    .activityBackgroundTint(Color(.systemBackground).opacity(0.85))
  }

  private static func downloadDynamicIsland(attributes: LiveActivitiesAppAttributes) -> DynamicIsland {
    let title = Self.title(from: attributes, fallback: "Downloading")
    let progress = Self.progress(from: attributes)
    let paused = Self.paused(from: attributes)
    let assetId = Self.assetId(from: attributes)

    return DynamicIsland {
      DynamicIslandExpandedRegion(.leading) {
        Image(systemName: paused ? "pause.circle.fill" : "arrow.down.circle.fill")
          .foregroundStyle(.tint)
      }
      DynamicIslandExpandedRegion(.trailing) {
        Text("\(progress)%")
          .font(.title3.monospacedDigit().weight(.semibold))
      }
      DynamicIslandExpandedRegion(.bottom) {
        VStack(alignment: .leading, spacing: 6) {
          Text(title)
            .font(.subheadline)
            .lineLimit(2)
          ProgressView(value: Double(progress), total: 100)
          if !assetId.isEmpty {
            Self.controlButton(paused: paused, assetId: assetId)
          }
        }
      }
    } compactLeading: {
      Image(systemName: paused ? "pause.circle.fill" : "arrow.down.circle.fill")
    } compactTrailing: {
      Text("\(progress)%")
        .font(.caption2.monospacedDigit())
    } minimal: {
      Image(systemName: paused ? "pause.circle.fill" : "arrow.down.circle.fill")
    }
    .keylineTint(.accentColor)
  }

  @ViewBuilder
  private static func recordingLockScreenView(attributes: LiveActivitiesAppAttributes) -> some View {
    let title = Self.title(from: attributes, fallback: "Live meeting")
    let paused = Self.paused(from: attributes)
    let startedAtMs = Self.startedAtMs(from: attributes)
    let elapsedSeconds = Self.elapsedSeconds(from: attributes)

    HStack(spacing: 12) {
      ZStack {
        Circle()
          .fill((paused ? Color.secondary : Color.green).opacity(0.18))
          .frame(width: 36, height: 36)
        Image(systemName: paused ? "pause.fill" : "mic.fill")
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(paused ? Color.secondary : Color.green)
      }

      VStack(alignment: .leading, spacing: 2) {
        Text(title)
          .font(.headline)
          .lineLimit(1)
        Text(paused ? "Paused" : "Recording")
          .font(.caption.weight(.medium))
          .foregroundStyle(paused ? Color.secondary : Color.green)
      }

      Spacer(minLength: 8)

      Self.recordingTimerText(
        paused: paused,
        startedAtMs: startedAtMs,
        elapsedSeconds: elapsedSeconds
      )
      .font(.title3.monospacedDigit().weight(.semibold))
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 12)
    .activityBackgroundTint(Color(.systemBackground).opacity(0.85))
  }

  private static func recordingDynamicIsland(attributes: LiveActivitiesAppAttributes) -> DynamicIsland {
    let title = Self.title(from: attributes, fallback: "Live meeting")
    let paused = Self.paused(from: attributes)
    let startedAtMs = Self.startedAtMs(from: attributes)
    let elapsedSeconds = Self.elapsedSeconds(from: attributes)

    return DynamicIsland {
      DynamicIslandExpandedRegion(.leading) {
        Image(systemName: paused ? "pause.circle.fill" : "mic.fill")
          .foregroundStyle(paused ? Color.secondary : Color.green)
      }
      DynamicIslandExpandedRegion(.trailing) {
        Self.recordingTimerText(
          paused: paused,
          startedAtMs: startedAtMs,
          elapsedSeconds: elapsedSeconds
        )
        .font(.title3.monospacedDigit().weight(.semibold))
      }
      DynamicIslandExpandedRegion(.bottom) {
        HStack {
          Text(title)
            .font(.subheadline.weight(.medium))
            .lineLimit(1)
          Spacer()
          Text(paused ? "Paused" : "Recording")
            .font(.caption.weight(.semibold))
            .foregroundStyle(paused ? Color.secondary : Color.green)
        }
      }
    } compactLeading: {
      Image(systemName: paused ? "pause.circle.fill" : "waveform")
        .foregroundStyle(paused ? Color.secondary : Color.green)
    } compactTrailing: {
      Self.recordingTimerText(
        paused: paused,
        startedAtMs: startedAtMs,
        elapsedSeconds: elapsedSeconds
      )
      .font(.caption2.monospacedDigit().weight(.semibold))
      .frame(maxWidth: 52, alignment: .trailing)
    } minimal: {
      Image(systemName: paused ? "pause.circle.fill" : "mic.fill")
        .foregroundStyle(paused ? Color.secondary : Color.green)
    }
    .keylineTint(.green)
  }

  @ViewBuilder
  private static func recordingTimerText(
    paused: Bool,
    startedAtMs: Double,
    elapsedSeconds: Int
  ) -> some View {
    if !paused && startedAtMs > 0 {
      let startDate = Date(timeIntervalSince1970: startedAtMs / 1000.0)
      Text(timerInterval: startDate...Date.distantFuture, countsDown: false)
    } else {
      Text(Self.formatDuration(seconds: elapsedSeconds))
    }
  }

  private static func formatDuration(seconds: Int) -> String {
    let clamped = max(0, seconds)
    let hrs = clamped / 3600
    let mins = (clamped % 3600) / 60
    let secs = clamped % 60
    if hrs > 0 {
      return String(format: "%d:%02d:%02d", hrs, mins, secs)
    }
    return String(format: "%02d:%02d", mins, secs)
  }

  @ViewBuilder
  private static func controlButton(paused: Bool, assetId: String) -> some View {
    if #available(iOSApplicationExtension 17.0, *) {
      Button(
        intent: MediaDownloadControlIntent(
          assetId: assetId,
          action: paused ? "resume" : "pause"
        )
      ) {
        Text(paused ? "Resume" : "Pause")
          .font(.caption.weight(.semibold))
      }
      .buttonStyle(.plain)
    }
  }

  private static var sharedDefaults: UserDefaults? {
    UserDefaults(suiteName: MediaDownloadLiveActivityActionStore.appGroupId)
  }

  private static func kind(from attributes: LiveActivitiesAppAttributes) -> String {
    sharedDefaults?.string(forKey: attributes.prefixedKey("kind")) ?? "download"
  }

  private static func title(
    from attributes: LiveActivitiesAppAttributes,
    fallback: String
  ) -> String {
    sharedDefaults?.string(forKey: attributes.prefixedKey("title")) ?? fallback
  }

  private static func assetId(from attributes: LiveActivitiesAppAttributes) -> String {
    sharedDefaults?.string(forKey: attributes.prefixedKey("assetId")) ?? ""
  }

  private static func startedAtMs(from attributes: LiveActivitiesAppAttributes) -> Double {
    guard let sharedDefaults else { return 0 }
    let key = attributes.prefixedKey("startedAtMs")
    if let number = sharedDefaults.object(forKey: key) as? NSNumber {
      return number.doubleValue
    }
    return sharedDefaults.double(forKey: key)
  }

  private static func elapsedSeconds(from attributes: LiveActivitiesAppAttributes) -> Int {
    guard let sharedDefaults else { return 0 }
    let key = attributes.prefixedKey("elapsedSeconds")
    if let number = sharedDefaults.object(forKey: key) as? NSNumber {
      return max(0, number.intValue)
    }
    return max(0, sharedDefaults.integer(forKey: key))
  }

  private static func paused(from attributes: LiveActivitiesAppAttributes) -> Bool {
    guard let sharedDefaults else { return false }
    let key = attributes.prefixedKey("paused")
    if let number = sharedDefaults.object(forKey: key) as? NSNumber {
      return number.boolValue
    }
    return sharedDefaults.bool(forKey: key)
  }

  private static func progress(from attributes: LiveActivitiesAppAttributes) -> Int {
    guard let sharedDefaults else { return 0 }
    let key = attributes.prefixedKey("progress")
    if let number = sharedDefaults.object(forKey: key) as? NSNumber {
      return min(100, max(0, number.intValue))
    }
    return min(100, max(0, sharedDefaults.integer(forKey: key)))
  }
}
