import CodexBarCore
import SwiftUI

struct MenuBarStatusView: View {
    let rows: UsageMenuRows

    var body: some View {
        HStack(spacing: 6) {
            AgentLoopIcon()
                .frame(width: 18, height: 18)

            VStack(alignment: .leading, spacing: 1) {
                Text(rows.primary)
                Text(rows.secondary)
            }
            .font(.system(size: 11, weight: .semibold, design: .default).monospacedDigit())
            .foregroundStyle(.primary)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: true)
        }
        .fixedSize(horizontal: true, vertical: true)
    }
}

private struct AgentLoopIcon: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .stroke(.primary, lineWidth: 1.6)

            Circle()
                .trim(from: 0.18, to: 0.92)
                .stroke(.primary, style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                .rotationEffect(.degrees(-35))
                .padding(4.5)
        }
    }
}
