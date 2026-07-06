import SwiftUI

struct CarSummaryCardView: View {
    let description: String?

    @State private var isExpanded = false

    private var bodyText: String {
        let trimmed = description?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if trimmed.isEmpty {
            return "Bu model için henüz açıklama metni eklenmemiş. Katalog güncellendiğinde Oto Menzil AI özeti burada görünecek."
        }
        return trimmed
    }

    var body: some View {
        VStack(spacing: 0) {
            Button { withAnimation(.easeInOut(duration: 0.2)) { isExpanded.toggle() } } label: {
                HStack(spacing: 10) {
                    Circle()
                        .fill(AppTheme.emerald500)
                        .frame(width: 28, height: 28)
                        .overlay(
                            Image(systemName: "sparkles")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white)
                        )
                    VStack(alignment: .leading, spacing: 2) {
                        Text(isExpanded ? "Oto Menzil AI Özeti" : "Oto menzil ai özeti için tıkla")
                            .font(.system(size: 13, weight: .black))
                            .foregroundStyle(AppTheme.stone900)
                        if !isExpanded {
                            Text("Model açıklaması ve editoryal özet")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(AppTheme.stone500)
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(AppTheme.stone500)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(AppTheme.stone50.opacity(0.8))
            }
            .buttonStyle(.plain)

            if isExpanded {
                VStack(alignment: .leading, spacing: 0) {
                    Rectangle()
                        .fill(AppTheme.emerald500.opacity(0.8))
                        .frame(width: 2)
                        .overlay(alignment: .topLeading) {
                            Text(bodyText)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(AppTheme.stone600)
                                .lineSpacing(5)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.leading, 12)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frame(minHeight: 60)
                }
                .padding(16)
            }
        }
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.innerRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.innerRadius))
    }
}
