import SwiftUI

// Layout constants for the notebook page. Colors, fonts, and the paper
// itself live in Shared/Theme.swift so the app and the widgets draw
// the identical page.

enum NotebookLayout {
    static let lineSpacing: CGFloat = 38
}

/// A hand-drawn-looking strikethrough: slightly tilted, drawn edge to
/// edge across the text like a pen stroke, animated on appearance.
struct PenStrikethrough: View {
    var progress: CGFloat
    var color: Color

    var body: some View {
        GeometryReader { proxy in
            Path { path in
                let midY = proxy.size.height * 0.55
                path.move(to: CGPoint(x: 0, y: midY + 1.5))
                path.addQuadCurve(
                    to: CGPoint(x: proxy.size.width, y: midY - 2),
                    control: CGPoint(x: proxy.size.width * 0.45, y: midY + 3)
                )
            }
            .trim(from: 0, to: progress)
            .stroke(color, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
        }
        .allowsHitTesting(false)
    }
}
