import AppKit
import SwiftUI

/// A small floating card that appears near the screen corner the user is
/// hovering, showing which app will launch. Clicking it confirms the launch.
final class CornerPreviewPanel: NSPanel {
    var onConfirm: (() -> Void)?

    /// Base card size at `cardScale == 1.0`; the panel and its icon scale
    /// uniformly from this baseline.
    private static let baseSize: CGFloat = 96
    private let previewSize: NSSize
    private let corner: Corner
    private let restingOrigin: NSPoint
    private let offscreenOrigin: NSPoint

    /// The panel's target on-screen frame — stable even while `frame` itself
    /// is mid-flight during the intro slide.
    var restingFrame: NSRect { NSRect(origin: restingOrigin, size: previewSize) }

    /// The resting frame stretched out to the two screen edges next to the
    /// corner, so there's no dead zone between the physical corner (where
    /// the hover started) and the inset card the pointer needs to reach.
    func hoverZone(in screenFrame: NSRect) -> NSRect {
        let resting = restingFrame
        switch corner {
        case .topLeft:
            return NSRect(x: screenFrame.minX, y: resting.minY, width: resting.maxX - screenFrame.minX, height: screenFrame.maxY - resting.minY)
        case .topRight:
            return NSRect(x: resting.minX, y: resting.minY, width: screenFrame.maxX - resting.minX, height: screenFrame.maxY - resting.minY)
        case .bottomLeft:
            return NSRect(x: screenFrame.minX, y: screenFrame.minY, width: resting.maxX - screenFrame.minX, height: resting.maxY - screenFrame.minY)
        case .bottomRight:
            return NSRect(x: resting.minX, y: screenFrame.minY, width: screenFrame.maxX - resting.minX, height: resting.maxY - screenFrame.minY)
        }
    }

    init(corner: Corner, icon: NSImage?, screenFrame: NSRect) {
        self.corner = corner
        // The glass theme is a round bubble shown whole, a few points off the
        // corner, instead of a card half-hidden behind the bezel.
        let isBubble = SettingsStore.shared.cardTheme == .glass
        let scale = CGFloat(SettingsStore.shared.cardScale)
        let previewSize = NSSize(width: CornerPreviewPanel.baseSize * scale, height: CornerPreviewPanel.baseSize * scale)
        self.previewSize = previewSize
        // Bubble inset from each screen edge: from 10% of its size (whole, clear of
        // the corner) down to -35% (pushed past both edges into the corner).
        let bubbleInset = previewSize.width * (0.1 - 0.45 * CGFloat(SettingsStore.shared.bubbleShift))
        // `visibleFraction`: share of the card kept on-screen at rest; the rest hangs
        // past the screen edge, as if the card emerges from behind the bezel.
        let restingOrigin = CornerPreviewPanel.restingOrigin(
            for: corner, in: screenFrame, size: previewSize,
            visibleFraction: isBubble ? 1 : 0.8, inset: isBubble ? bubbleInset : 0
        )
        // A bubble has to travel its whole size (plus the inset) to start fully off-screen.
        let startOrigin = CornerPreviewPanel.offscreenOrigin(
            for: corner, restingOrigin: restingOrigin, size: previewSize, travel: isBubble ? 1.15 : 0.85
        )
        self.restingOrigin = restingOrigin
        self.offscreenOrigin = startOrigin

        super.init(
            contentRect: NSRect(origin: startOrigin, size: previewSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        isOpaque = false
        backgroundColor = .clear
        // Glass brings its own soft shadow; a window shadow computed from the
        // translucent content would ring it with grey.
        hasShadow = SettingsStore.shared.cardTheme != .glass
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        alphaValue = 1

        let view = CornerPreviewView(frame: NSRect(origin: .zero, size: previewSize), icon: icon, scale: scale, corner: corner)
        view.onConfirm = { [weak self] in self?.onConfirm?() }
        contentView = view
    }

    private var motion: SpringMotion?

    /// Slides the panel in from just beyond the screen corner, as if it were
    /// emerging from off-screen, settling on a soft spring like the Dock does.
    func playIntroAnimation() {
        move(to: restingOrigin, spring: .intro, completion: nil)
    }

    /// Slides the panel back off-screen, mirroring the intro animation, then
    /// invokes `completion` once it's fully retreated.
    func playOutroAnimation(completion: @escaping () -> Void) {
        move(to: offscreenOrigin, spring: .outro, completion: completion)
    }

    /// Frame-by-frame spring: AppKit's window-frame animator only does fixed
    /// bezier curves and stutters; stepping the origin on every tick keeps the
    /// slide fluid and lets an outro take over mid-intro without a jump.
    private func move(to target: NSPoint, spring: SpringMotion.Params, completion: (() -> Void)?) {
        motion?.stop()
        let motion = SpringMotion(from: frame.origin, to: target, params: spring) { [weak self] origin in
            self?.setFrameOrigin(origin)
        } completion: { [weak self] in
            self?.motion = nil
            completion?()
        }
        self.motion = motion
        motion.start()
    }

    private static func restingOrigin(for corner: Corner, in screenFrame: NSRect, size: NSSize, visibleFraction: CGFloat, inset: CGFloat) -> NSPoint {
        let hiddenWidth = size.width * (1 - visibleFraction) - inset
        let hiddenHeight = size.height * (1 - visibleFraction) - inset
        switch corner {
        case .topLeft:
            return NSPoint(x: screenFrame.minX - hiddenWidth, y: screenFrame.maxY - size.height + hiddenHeight)
        case .topRight:
            return NSPoint(x: screenFrame.maxX - size.width + hiddenWidth, y: screenFrame.maxY - size.height + hiddenHeight)
        case .bottomLeft:
            return NSPoint(x: screenFrame.minX - hiddenWidth, y: screenFrame.minY - hiddenHeight)
        case .bottomRight:
            return NSPoint(x: screenFrame.maxX - size.width + hiddenWidth, y: screenFrame.minY - hiddenHeight)
        }
    }

    /// A starting position shifted diagonally beyond the physical corner,
    /// so the panel appears to fly in from off-screen rather than pop in place.
    private static func offscreenOrigin(for corner: Corner, restingOrigin: NSPoint, size: NSSize, travel: CGFloat) -> NSPoint {
        let dx = size.width * travel
        let dy = size.height * travel
        switch corner {
        case .topLeft:
            return NSPoint(x: restingOrigin.x - dx, y: restingOrigin.y + dy)
        case .topRight:
            return NSPoint(x: restingOrigin.x + dx, y: restingOrigin.y + dy)
        case .bottomLeft:
            return NSPoint(x: restingOrigin.x - dx, y: restingOrigin.y - dy)
        case .bottomRight:
            return NSPoint(x: restingOrigin.x + dx, y: restingOrigin.y - dy)
        }
    }
}

/// SwiftUI background that never takes the mouse: clicks fall through to the card view.
@available(macOS 26.0, *)
private final class PassthroughHostingView<Content: View>: NSHostingView<Content> {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

private final class CornerPreviewView: NSView {
    var onConfirm: (() -> Void)?

    private let cornerRadius: CGFloat
    /// Radius of the one card corner that sits fully on-screen (the rest
    /// hang past the physical screen edge behind the monitor bezel), matched
    /// to `iconClip`'s corner radius so the card's only visible rounding
    /// reads consistently with the icon it contains.
    private let visibleCornerRadius: CGFloat
    private let corner: Corner
    /// In the glass theme the card is drawn by SwiftUI, so `shapeLayer` is never added.
    private let isGlass: Bool
    private let shapeLayer = CAShapeLayer()
    private let iconView = NSImageView()

    /// `NSColor.windowBackgroundColor` is a system "material" color whose
    /// `.cgColor` bridging isn't guaranteed fully opaque (it's meant to be
    /// backed by a blur/vibrancy layer). Since this card has no such layer,
    /// desktop content bled through it. Plain `NSColor(white:alpha:)` values
    /// are true flat RGBA and always render 100% opaque.
    private var baseFill: NSColor {
        SettingsStore.shared.cardTheme == .dark
            ? NSColor(white: 0.0, alpha: 1)
            : NSColor(white: 0.98, alpha: 1)
    }

    init(frame: NSRect, icon: NSImage?, scale: CGFloat, corner: Corner) {
        self.cornerRadius = 10 * scale
        self.visibleCornerRadius = 27.92 * scale
        self.corner = corner
        self.isGlass = SettingsStore.shared.cardTheme == .glass
        super.init(frame: frame)

        wantsLayer = true

        if isGlass, #available(macOS 26.0, *) {
            let background = PassthroughHostingView(rootView: GlassCardBackground())
            background.frame = bounds
            background.autoresizingMask = [.width, .height]
            addSubview(background)
        } else {
            shapeLayer.strokeColor = NSColor.separatorColor.cgColor
            shapeLayer.lineWidth = 1
            shapeLayer.shadowOpacity = 0
            layer?.addSublayer(shapeLayer)
            updateFill()
        }

        // macOS app icons ship with a faint drop shadow baked into the
        // artwork's transparent padding, meant to sit on top of the Dock's
        // blurred background. On our flat card it reads as a grey smudge, so
        // the icon is clipped to a slightly tighter rounded rect and
        // overscaled to crop that shadow ring away.
        let iconClip = NSView()
        iconClip.wantsLayer = true
        // In the bubble the icon sits smaller, leaving a wide ring of glass around it.
        let iconSide: CGFloat = isGlass ? 52 : 64
        iconClip.layer?.cornerRadius = iconSide * 13 / 64 * scale
        iconClip.layer?.masksToBounds = true
        iconClip.translatesAutoresizingMaskIntoConstraints = false
        addSubview(iconClip)

        iconView.image = icon
        iconView.imageScaling = .scaleProportionallyUpOrDown
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconClip.addSubview(iconView)

        NSLayoutConstraint.activate([
            iconClip.widthAnchor.constraint(equalToConstant: iconSide * scale),
            iconClip.heightAnchor.constraint(equalToConstant: iconSide * scale),
            iconClip.centerXAnchor.constraint(equalTo: centerXAnchor),
            iconClip.centerYAnchor.constraint(equalTo: centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: iconSide * 70 / 64 * scale),
            iconView.heightAnchor.constraint(equalToConstant: iconSide * 70 / 64 * scale),
            iconView.centerXAnchor.constraint(equalTo: iconClip.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconClip.centerYAnchor),
        ])

    }

    required init?(coder: NSCoder) { fatalError() }

    override func layout() {
        super.layout()
        guard !isGlass else { return }
        shapeLayer.frame = bounds
        shapeLayer.path = cardPath(in: bounds)
    }

    override func mouseDown(with event: NSEvent) { onConfirm?() }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    private func updateFill() {
        shapeLayer.fillColor = baseFill.cgColor
    }

    /// Builds the card outline with per-corner radii: the one corner that
    /// sits fully on-screen (opposite the physical screen corner that
    /// triggered the panel) uses `visibleCornerRadius`; the other three —
    /// which hang past the screen edge and are never actually seen — keep
    /// `cornerRadius`.
    private func cardPath(in rect: CGRect) -> CGPath {
        var topLeft = cornerRadius
        var topRight = cornerRadius
        var bottomLeft = cornerRadius
        var bottomRight = cornerRadius
        switch corner {
        case .topLeft: bottomRight = visibleCornerRadius
        case .topRight: bottomLeft = visibleCornerRadius
        case .bottomLeft: topRight = visibleCornerRadius
        case .bottomRight: topLeft = visibleCornerRadius
        }

        let path = CGMutablePath()
        let minX = rect.minX, minY = rect.minY, maxX = rect.maxX, maxY = rect.maxY
        path.move(to: CGPoint(x: minX + bottomLeft, y: minY))
        path.addLine(to: CGPoint(x: maxX - bottomRight, y: minY))
        path.addArc(tangent1End: CGPoint(x: maxX, y: minY), tangent2End: CGPoint(x: maxX, y: minY + bottomRight), radius: bottomRight)
        path.addLine(to: CGPoint(x: maxX, y: maxY - topRight))
        path.addArc(tangent1End: CGPoint(x: maxX, y: maxY), tangent2End: CGPoint(x: maxX - topRight, y: maxY), radius: topRight)
        path.addLine(to: CGPoint(x: minX + topLeft, y: maxY))
        path.addArc(tangent1End: CGPoint(x: minX, y: maxY), tangent2End: CGPoint(x: minX, y: maxY - topLeft), radius: topLeft)
        path.addLine(to: CGPoint(x: minX, y: minY + bottomLeft))
        path.addArc(tangent1End: CGPoint(x: minX, y: minY), tangent2End: CGPoint(x: minX + bottomLeft, y: minY), radius: bottomLeft)
        path.closeSubpath()
        return path
    }
}

/// A damped spring driving a point from `from` to `to`, ticked at the display rate.
private final class SpringMotion {
    struct Params {
        /// Seconds for one undamped oscillation; smaller is snappier.
        let response: Double
        /// 1 = no overshoot, below 1 = a slight settle-in bounce.
        let damping: Double

        static let intro = Params(response: 0.42, damping: 0.86)
        static let outro = Params(response: 0.30, damping: 1.0)
    }

    private let from: NSPoint
    private let to: NSPoint
    private let params: Params
    private let apply: (NSPoint) -> Void
    private let completion: () -> Void
    private var timer: Timer?
    private var position: CGPoint
    private var velocity = CGVector.zero
    private var lastTick = CACurrentMediaTime()

    init(from: NSPoint, to: NSPoint, params: Params, apply: @escaping (NSPoint) -> Void, completion: @escaping () -> Void) {
        self.from = from
        self.to = to
        self.params = params
        self.apply = apply
        self.completion = completion
        self.position = from
    }

    func start() {
        lastTick = CACurrentMediaTime()
        let timer = Timer(timeInterval: 1.0 / 120.0, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        let now = CACurrentMediaTime()
        var dt = min(now - lastTick, 1.0 / 30.0)
        lastTick = now

        let omega = 2 * Double.pi / params.response
        let stiffness = omega * omega
        let friction = 2 * params.damping * omega
        // Sub-steps keep the integration stable at any frame rate.
        let step = 1.0 / 480.0
        while dt > 0 {
            let h = min(step, dt)
            let ax = -stiffness * (position.x - to.x) - friction * velocity.dx
            let ay = -stiffness * (position.y - to.y) - friction * velocity.dy
            velocity.dx += ax * h
            velocity.dy += ay * h
            position.x += velocity.dx * h
            position.y += velocity.dy * h
            dt -= h
        }

        let distance = hypot(position.x - to.x, position.y - to.y)
        let speed = hypot(velocity.dx, velocity.dy)
        if distance < 0.3 && speed < 2 {
            apply(to)
            stop()
            completion()
        } else {
            apply(position)
        }
    }
}
