import Foundation
import AppKit
import Combine

enum CardTheme: String, CaseIterable {
    case light
    case dark
    case glass

    var title: String {
        switch self {
        case .light: return "Light"
        case .dark: return "Dark"
        case .glass: return "Glass"
        }
    }

    /// Glass needs Liquid Glass (macOS 26+); older systems don't offer it.
    static var available: [CardTheme] {
        if #available(macOS 26.0, *) { return allCases }
        return [.light, .dark]
    }
}

final class SettingsStore: ObservableObject {
    static let shared = SettingsStore()

    @Published var appPaths: [Corner: String] = [:]
    @Published var launchAtLogin: Bool = false {
        didSet { LoginItem.setEnabled(launchAtLogin) }
    }
    @Published var cardTheme: CardTheme = .light {
        didSet { defaults.set(cardTheme.rawValue, forKey: cardThemeKey) }
    }
    @Published var cardScale: Double = SettingsStore.defaultCardScale {
        didSet { defaults.set(cardScale, forKey: cardScaleKey) }
    }
    /// Glass bubble only: 0 keeps it whole on screen a few points off the corner,
    /// 1 pushes it diagonally into the corner, partly past the screen edges.
    @Published var bubbleShift: Double = SettingsStore.defaultBubbleShift {
        didSet { defaults.set(bubbleShift, forKey: bubbleShiftKey) }
    }
    /// Draw black wedges over the bottom screen corners so they look rounded
    /// like the top ones.
    @Published var roundBottomCorners: Bool = false {
        didSet { defaults.set(roundBottomCorners, forKey: roundBottomCornersKey) }
    }

    static let defaultCardScale = 0.96
    static let defaultBubbleShift = 0.71

    private let defaults = UserDefaults.standard
    private let keyPrefix = "corner.app."
    private let cardThemeKey = "cardTheme"
    private let cardScaleKey = "cardScale"
    private let roundBottomCornersKey = "roundBottomCorners"
    private let bubbleShiftKey = "bubbleShift"

    private init() {
        migrateLegacyDefaults()
        for corner in Corner.allCases {
            if let path = defaults.string(forKey: keyPrefix + corner.rawValue) {
                appPaths[corner] = path
            }
        }
        launchAtLogin = LoginItem.isEnabled
        if let raw = defaults.string(forKey: cardThemeKey), let theme = CardTheme(rawValue: raw) {
            cardTheme = CardTheme.available.contains(theme) ? theme : .dark
        }
        if defaults.object(forKey: cardScaleKey) != nil {
            cardScale = defaults.double(forKey: cardScaleKey)
        }
        roundBottomCorners = defaults.bool(forKey: roundBottomCornersKey)
        if defaults.object(forKey: bubbleShiftKey) != nil {
            bubbleShift = defaults.double(forKey: bubbleShiftKey)
        }
    }

    /// The app used to ship as "Hot Corners" (bundle id com.local.hotcorners);
    /// carry its settings over once so the rename doesn't wipe them.
    private func migrateLegacyDefaults() {
        let migratedKey = "migratedFromHotCorners"
        guard !defaults.bool(forKey: migratedKey) else { return }
        defaults.set(true, forKey: migratedKey)

        guard let legacy = UserDefaults(suiteName: "com.local.hotcorners") else { return }
        var keys = Corner.allCases.map { keyPrefix + $0.rawValue }
        keys += [cardThemeKey, cardScaleKey, roundBottomCornersKey, bubbleShiftKey]
        for key in keys where defaults.object(forKey: key) == nil {
            if let value = legacy.object(forKey: key) {
                defaults.set(value, forKey: key)
            }
        }
    }

    func setApp(_ path: String?, for corner: Corner) {
        appPaths[corner] = path
        let key = keyPrefix + corner.rawValue
        if let path {
            defaults.set(path, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }

    func appName(for corner: Corner) -> String? {
        guard let path = appPaths[corner] else { return nil }
        return FileManager.default.displayName(atPath: path)
    }

    func appIcon(for corner: Corner) -> NSImage? {
        guard let path = appPaths[corner] else { return nil }
        return NSWorkspace.shared.icon(forFile: path)
    }
}
