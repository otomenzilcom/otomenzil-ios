import SwiftUI

struct ToastBannerView: View {
    let message: String
    var isError: Bool = false

    private var accent: Color {
        isError ? Color(hex: 0xFCA5A5) : Color(hex: 0x6EE7B7)
    }

    private var textColor: Color {
        isError ? Color(hex: 0xFEE2E2) : Color(hex: 0xA7F3D0)
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: isError ? "xmark" : "checkmark")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(accent)

            Text(message)
                .font(.web(size: 13, weight: .bold))
                .foregroundStyle(textColor)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: isError
                                ? [Color(hex: 0x3F1010).opacity(0.9), Color(hex: 0x1A0A0A).opacity(0.85)]
                                : [Color(hex: 0x062818).opacity(0.92), Color(hex: 0x0A1814).opacity(0.88)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(
                        RadialGradient(
                            colors: [
                                (isError ? Color.red : Color(hex: 0x34D399)).opacity(0.22),
                                .clear,
                            ],
                            center: UnitPoint(x: 0.18, y: 0),
                            startRadius: 0,
                            endRadius: 180
                        )
                    )
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke((isError ? Color.red : Color(hex: 0x34D399)).opacity(0.32), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.35), radius: 20, y: 10)
        .padding(.horizontal, 16)
    }
}
