import SwiftUI

/// Light passing over a bar whose quota is being refreshed.
struct Sheen: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if !reduceMotion {
            GeometryReader { geo in
                LinearGradient(colors: [.clear, .white.opacity(0.4), .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: 40)
                    .phaseAnimator([false, true]) { light, passed in
                        light.offset(x: passed ? geo.size.width : -40)
                    } animation: { $0 ? .easeInOut(duration: 1) : nil }
            }
        }
    }
}

/// Rings leaving the status dot while its account is being refreshed.
struct Ripple: View {
    let color: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if !reduceMotion {
            Circle().stroke(color, lineWidth: 1.2)
                .phaseAnimator([false, true]) { ring, spread in
                    ring.scaleEffect(spread ? 2.3 : 1).opacity(spread ? 0 : 0.7)
                } animation: { $0 ? .easeOut(duration: 1.1) : nil }
        }
    }
}

/// A faint circle under the pointer that takes no room in the layout.
struct HoverCircle: ViewModifier {
    @State private var isHovered = false

    func body(content: Content) -> some View {
        content
            .background { Circle().fill(.primary.opacity(isHovered ? 0.09 : 0)).frame(width: 24, height: 24) }
            .onHover { isHovered = $0 }
            .animation(.smooth(duration: 0.18), value: isHovered)
    }
}
