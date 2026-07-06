import SwiftUI

struct ArticleTocView: View {
    let items: [BlogTocItem]
    @Binding var isOpen: Bool
    var onSelect: (BlogTocItem) -> Void

    var body: some View {
        if items.isEmpty {
            EmptyView()
        } else {
            VStack(spacing: 0) {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { isOpen.toggle() }
                } label: {
                    HStack {
                        Label {
                            HStack(spacing: 6) {
                                Text("İÇİNDEKİLER")
                                Text("(\(items.count))")
                                    .font(.web(size: 9, weight: .bold))
                                    .foregroundStyle(AppTheme.stone500)
                            }
                        } icon: {
                            Image(systemName: "list.bullet.indent")
                                .font(.web(size: 14, weight: .bold))
                                .foregroundStyle(AppTheme.emerald600)
                        }
                        .font(.web(size: 11, weight: .black))
                        .foregroundStyle(AppTheme.stone900)

                        Spacer()

                        Image(systemName: "chevron.down")
                            .font(.web(size: 12, weight: .bold))
                            .foregroundStyle(AppTheme.stone500)
                            .rotationEffect(.degrees(isOpen ? 180 : 0))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(AppTheme.cardBackground.opacity(0.95))
                }
                .buttonStyle(.plain)

                if isOpen {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(items) { item in
                            Button {
                                onSelect(item)
                            } label: {
                                HStack(alignment: .top, spacing: 8) {
                                    Text("H\(item.level)")
                                        .font(.web(size: 9, weight: .black))
                                        .foregroundStyle(AppTheme.emerald600.opacity(0.85))
                                        .frame(width: 22, alignment: .leading)
                                    Text(item.text)
                                        .font(.web(size: 11, weight: .semibold))
                                        .foregroundStyle(AppTheme.stone700)
                                        .multilineTextAlignment(.leading)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .padding(.vertical, 4)
                                .padding(.leading, indent(for: item.level))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 12)
                    .padding(.top, 4)
                    .background(AppTheme.cardBackground.opacity(0.65))
                    .overlay(alignment: .top) {
                        Rectangle().fill(AppTheme.borderLight).frame(height: 1)
                    }
                }
            }
            .background(
                LinearGradient(
                    colors: [AppTheme.cardBackground, AppTheme.emerald50.opacity(0.35), AppTheme.stone50],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(RoundedRectangle(cornerRadius: AppTheme.innerRadius).stroke(AppTheme.emerald100))
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.innerRadius))
        }
    }

    private func indent(for level: Int) -> CGFloat {
        switch level {
        case 1: return 0
        case 2: return 8
        case 3: return 16
        default: return 24
        }
    }
}
