import Foundation
import Observation

@MainActor
@Observable
final class SettingsStore {
  @ObservationIgnored private let defaults: UserDefaults
  @ObservationIgnored var onChange: (() -> Void)?
  var shortcutError: String?

  var isRecordingShortcut = false {
    didSet {
      guard isRecordingShortcut != oldValue else { return }
      onChange?()
    }
  }

  var settings: Settings {
    didSet {
      guard settings != oldValue else { return }
      settings.save(to: defaults)
      onChange?()
    }
  }

  init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
    settings = Settings(defaults: defaults)
  }
}
