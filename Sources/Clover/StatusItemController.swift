import AppKit
import SwiftUI

/// The clover in the menu bar and the panel it opens: drops in on open, fades out on
/// close, closes on a click elsewhere or Esc. Each opening refreshes the model.
@MainActor
final class StatusItemController: NSObject {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let panel = FloatingPanel()
    private let model: AppModel
    private var outsideClicks: Any?

    init(model: AppModel) {
        self.model = model
        super.init()
        item.button?.image = Self.glyph
        item.button?.target = self
        item.button?.action = #selector(toggle)
        panel.onEscape = { [weak self] in self?.close() }
        model.closePanel = { [weak self] in self?.close() }
        panel.setContent(PanelView(model: model))
    }

    @objc private func toggle() {
        panel.isVisible ? close() : open()
    }

    private func open() {
        guard let button = item.button, let window = button.window else { return }
        let anchor = window.convertToScreen(button.convert(button.bounds, to: nil))
        model.panelWillOpen()
        panel.present(below: anchor)
        item.button?.highlight(true)
        outsideClicks = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.close() }
        }
        Task { await model.panelOpened() }
    }

    private func close() {
        guard panel.isVisible else { return }
        panel.dismiss { [model] in model.panelClosed() }
        item.button?.highlight(false)
        if let outsideClicks { NSEvent.removeMonitor(outsideClicks) }
        outsideClicks = nil
    }

    /// The clover as a template image, so the menu bar tints it.
    private static let glyph: NSImage = {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            for part in CloverShape.parts(in: rect.insetBy(dx: 1, dy: 1)) {
                ctx.addPath(part)
                ctx.fillPath()
            }
            return true
        }
        image.isTemplate = true
        return image
    }()
}

/// A borderless panel holding SwiftUI content on Liquid Glass. It sizes itself to the content
/// and keeps its top edge under the menu bar item.
@MainActor
final class FloatingPanel: NSPanel {
    var onEscape: () -> Void = {}
    private let root = NSView(frame: NSRect(x: 0, y: 0, width: 400, height: 400))
    private var host: NSView?
    private var anchorTop: CGFloat = 0
    fileprivate static let cornerRadius: CGFloat = 16
    /// Room for the shadow. Above the glass there is only the gap to the menu bar.
    fileprivate static let margin = NSEdgeInsets(top: 6, left: 36, bottom: 44, right: 36)

    init() {
        super.init(contentRect: root.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false  // it would follow the window's square outline
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        isReleasedWhenClosed = false
        contentView = root
        let shadow = ShadowView(frame: root.bounds)
        shadow.autoresizingMask = [.width, .height]
        shadow.onClick = { [weak self] in self?.onEscape() }
        root.addSubview(shadow)
        let glass = NSGlassEffectView()
        glass.cornerRadius = Self.cornerRadius
        glass.tintColor = Self.tint
        addInset(glass)
    }

    override var canBecomeKey: Bool { true }

    override func cancelOperation(_ sender: Any?) { onEscape() }

    /// The content lies over the glass, not in it: there the system sharpens the contrast of
    /// all text, which glares.
    func setContent(_ view: some View) {
        let host = NSHostingView(rootView: view.onGeometryChange(for: CGSize.self, of: \.size) { [weak self] size in
            self?.fit(size)
        })
        host.sizingOptions = [.intrinsicContentSize]
        addInset(host)
        self.host = host
    }

    func present(below anchor: NSRect) {
        anchorTop = anchor.minY - Self.margin.top
        host?.layoutSubtreeIfNeeded()  // until then it reports the size of its previous content
        let final = windowFrame(for: host?.fittingSize ?? .zero, midX: anchor.midX)
        setFrame(final.offsetBy(dx: 0, dy: 8), display: false)
        alphaValue = 0
        makeKeyAndOrderFront(nil)
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.28
            context.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.25, 1)
            animator().setFrame(final, display: true)
            animator().alphaValue = 1
        }
    }

    func dismiss(completion: @escaping @MainActor () -> Void) {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.16
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            animator().setFrame(frame.offsetBy(dx: 0, dy: 4), display: true)
            animator().alphaValue = 0
        } completionHandler: {
            MainActor.assumeIsolated {
                self.orderOut(nil)
                completion()
            }
        }
    }

    /// Grows or shrinks downward as rows come and go. Animated, so that during the opening
    /// animation it replaces that animation's target instead of being overridden by it.
    private func fit(_ size: CGSize) {
        let target = windowFrame(for: size, midX: frame.midX)
        guard isVisible, target.size != frame.size else { return }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.15
            animator().setFrame(target, display: true)
        }
    }

    private func windowFrame(for size: CGSize, midX: CGFloat) -> NSRect {
        let margin = Self.margin
        return NSRect(x: midX - size.width / 2 - margin.left, y: anchorTop - size.height - margin.bottom,
                      width: size.width + margin.left + margin.right, height: size.height + margin.top + margin.bottom)
    }

    private func addInset(_ view: NSView) {
        view.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(view)
        NSLayoutConstraint.activate([
            view.topAnchor.constraint(equalTo: root.topAnchor, constant: Self.margin.top),
            view.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: Self.margin.left),
            view.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -Self.margin.right),
            view.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -Self.margin.bottom),
        ])
    }

    /// A little warm grey in the glass, so that bright windows behind it do not dazzle.
    private static let tint = NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(white: 0.15, alpha: 0.2)
            : NSColor(srgbRed: 0.905, green: 0.91, blue: 0.88, alpha: 0.2)
    }
}

/// The panel's shadow: only around the glass, since under it the shadow would show through.
/// A click on it is a click outside the panel.
private final class ShadowView: NSView {
    var onClick: () -> Void = {}
    /// A layer of its own: AppKit resets the shadow of a view's backing layer.
    private let caster = CALayer()
    private let outside = CAShapeLayer()

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        outside.fillRule = .evenOdd
        caster.mask = outside
        caster.shadowOpacity = 0.24
        caster.shadowRadius = 8
        caster.shadowOffset = CGSize(width: 0, height: -4)
        layer?.addSublayer(caster)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func mouseDown(with event: NSEvent) { onClick() }

    override func layout() {
        super.layout()
        let margin = FloatingPanel.margin, radius = FloatingPanel.cornerRadius
        let glass = CGRect(x: margin.left, y: margin.bottom, width: bounds.width - margin.left - margin.right,
                           height: bounds.height - margin.top - margin.bottom)
        let outline = CGPath(roundedRect: glass, cornerWidth: radius, cornerHeight: radius, transform: nil)
        let around = CGMutablePath()
        around.addRect(bounds)
        around.addPath(outline)
        caster.shadowPath = outline
        outside.path = around
    }
}
