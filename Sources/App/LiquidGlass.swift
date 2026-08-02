import SwiftUI

// Liquid Glass adoption. On iOS 26+ this is the real system material -
// the same one the lock screen and Control Center use - via
// `.glassEffect`. On iOS 18-25 it degrades to an ultra-thin material
// with a soft border, which reads the same at a glance.

extension View {
    /// The app's card surface: real Liquid Glass on iOS 26+, a solid
    /// theme-derived rounded rect (the reference design's dark card)
    /// everywhere else.
    @ViewBuilder
    func surfaceCard(_ theme: NotebookThemeSettings, cornerRadius: CGFloat = 26) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
        } else {
            self.background(theme.surfaceColor,
                            in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        }
    }

    @ViewBuilder
    func surfaceCapsule(_ theme: NotebookThemeSettings, interactive: Bool = true) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(interactive ? .regular.interactive() : .regular, in: .capsule)
        } else {
            self.background(theme.surfaceSecondaryColor, in: Capsule())
        }
    }

    @ViewBuilder
    func liquidGlass(cornerRadius: CGFloat = 24, interactive: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(interactive ? .regular.interactive() : .regular,
                             in: .rect(cornerRadius: cornerRadius))
        } else {
            self
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(.white.opacity(0.25), lineWidth: 0.8)
                )
                .shadow(color: .black.opacity(0.10), radius: 14, y: 6)
        }
    }

    @ViewBuilder
    func liquidGlassCapsule(interactive: Bool = true) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(interactive ? .regular.interactive() : .regular, in: .capsule)
        } else {
            self
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 0.8))
                .shadow(color: .black.opacity(0.10), radius: 14, y: 6)
        }
    }
}
