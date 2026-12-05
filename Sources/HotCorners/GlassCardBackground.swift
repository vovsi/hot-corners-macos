import SwiftUI

/// Liquid-glass background of a corner card: pitch black at the physical screen corner,
/// fading to clear glass towards the card's visible rounded corner.
@available(macOS 26.0, *)
struct GlassCardBackground: View {
    let corner: Corner
    let size: CGFloat
    let visibleFraction: CGFloat
    /// Radius of the three corners hidden past the screen edges.
    let hiddenCornerRadius: CGFloat
    /// Radius of the one corner that is fully on-screen.
    let visibleCornerRadius: CGFloat
    /// Radius the display itself is rounded with (`ScreenCornerMask.topCornerRadius`).
    let screenCornerRadius: CGFloat

    var body: some View {
        let shape = cardShape
        ZStack {
            Color.clear.glassEffect(.clear, in: shape)
            // An overlay never sizes its base: the gradient cannot stretch the card.
            Color.clear
                .overlay { Rectangle().fill(fade) }
                .clipShape(shape)
        }
        .environment(\.colorScheme, .dark)
    }

    // MARK: Shape

    /// Same outline as `CornerPreviewView.cardPath`: only the on-screen corner is large.
    private var cardShape: UnevenRoundedRectangle {
        let small = hiddenCornerRadius
        let big = visibleCornerRadius
        let radii: RectangleCornerRadii
        switch corner {
        case .topLeft:     radii = .init(topLeading: small, bottomLeading: small, bottomTrailing: big, topTrailing: small)
        case .topRight:    radii = .init(topLeading: small, bottomLeading: big, bottomTrailing: small, topTrailing: small)
        case .bottomLeft:  radii = .init(topLeading: small, bottomLeading: small, bottomTrailing: small, topTrailing: big)
        case .bottomRight: radii = .init(topLeading: big, bottomLeading: small, bottomTrailing: small, topTrailing: small)
        }
        return UnevenRoundedRectangle(cornerRadii: radii, style: .circular)
    }

    // MARK: Fade

    /// The physical screen corner, in the card's unit space (SwiftUI: y grows downwards).
    private var center: UnitPoint {
        let h = 1 - visibleFraction
        switch corner {
        case .topLeft: return UnitPoint(x: h, y: h)
        case .topRight: return UnitPoint(x: 1 - h, y: h)
        case .bottomLeft: return UnitPoint(x: h, y: 1 - h)
        case .bottomRight: return UnitPoint(x: 1 - h, y: 1 - h)
        }
    }

    /// From the physical corner to the apex of the visible rounded corner.
    private var endRadius: CGFloat {
        let visible = size * visibleFraction
        return visible * 2.squareRoot() - visibleCornerRadius * (2.squareRoot() - 1)
    }

    /// Pitch black over the display's own rounding, then smoothstep to clear: flat at both
    /// ends, so neither shows a seam; 48 samples so the curve has no kinks or bands.
    private var fade: RadialGradient {
        let end = max(endRadius, 1)
        let scale = size / 96
        let black = min(max(screenCornerRadius, 12 * scale), end * 0.45)
        let start = Double(black / end)
        let samples = 48
        var stops = [Gradient.Stop(color: .black, location: 0)]
        for i in 0...samples {
            let t = Double(i) / Double(samples)
            let eased = t * t * (3 - 2 * t)
            stops.append(Gradient.Stop(
                color: .black.opacity(1 - eased),
                location: start + (1 - start) * t
            ))
        }
        return RadialGradient(stops: stops, center: center, startRadius: 0, endRadius: end)
    }
}
