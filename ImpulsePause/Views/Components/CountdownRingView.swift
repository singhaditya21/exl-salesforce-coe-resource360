import SwiftUI

struct CountdownRingView: View {
    let progress: Double
    let isReady: Bool
    let symbolName: String
    let tint: Color
    var size: CGFloat = 46
    var lineWidth: CGFloat = 4.5

    private var clampedProgress: Double {
        min(1.0, max(0.0, progress))
    }

    private var activeColor: Color {
        isReady ? .orange : tint
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(activeColor.opacity(0.16), lineWidth: lineWidth)
                .frame(width: size, height: size)

            Circle()
                .trim(from: 0, to: isReady ? 1.0 : clampedProgress)
                .stroke(
                    activeColor,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .frame(width: size, height: size)
                .rotationEffect(.degrees(-90))

            Image(systemName: isReady ? "bell.badge.fill" : symbolName)
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(activeColor)
        }
        .frame(width: size, height: size)
        .drawingGroup()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isReady ? "Ready to decide" : "\(Int((clampedProgress * 100).rounded())) percent cooled off")
    }
}
