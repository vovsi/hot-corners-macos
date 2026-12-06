import SwiftUI

/// Liquid Glass bubble behind a corner app icon, made like the Dock: clear glass
/// with no extra rim, so whatever is behind shows through. Shown whole on screen.
@available(macOS 26.0, *)
struct GlassCardBackground: View {
    var body: some View {
        // Dark clear glass slightly lifted to sit at the backdrop's own brightness, as the Dock does.
        Color.clear.glassEffect(.clear.tint(.white.opacity(0.08)), in: Circle())
            .environment(\.colorScheme, .dark)
    }
}
