import SwiftUI

struct MobileCampaignPopupView: View {
    let popup: MobilePopupPayload
    var onDismiss: () -> Void
    var onAction: (URL) -> Void

    var body: some View {
        ZStack {
            AppTheme.stone950.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture { onDismiss() }

            VStack(spacing: 0) {
                if let imageURL = popup.imageURL {
                    AsyncImage(url: imageURL) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().scaledToFill()
                        default:
                            AppTheme.stone100.frame(height: 160)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 180)
                    .clipped()
                }

                VStack(alignment: .leading, spacing: 12) {
                    if let title = popup.title, !title.isEmpty {
                        Text(title)
                            .font(.web(size: 20, weight: .black))
                            .foregroundStyle(AppTheme.stone900)
                    }
                    if let body = popup.body, !body.isEmpty {
                        Text(body)
                            .font(.web(size: 13, weight: .medium))
                            .foregroundStyle(AppTheme.stone600)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if let label = popup.buttonLabel, !label.isEmpty, let url = popup.actionURL {
                        Button {
                            onAction(url)
                            onDismiss()
                        } label: {
                            Text(label.uppercased())
                                .font(.web(size: 11, weight: .black))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(AppTheme.emerald600)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }

                    Button(action: onDismiss) {
                        Text((popup.dismissLabel ?? "Kapat").uppercased())
                            .font(.web(size: 10, weight: .black))
                            .foregroundStyle(AppTheme.stone500)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                }
                .padding(20)
            }
            .background(AppTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(AppTheme.border))
            .padding(.horizontal, 24)
            .shadow(color: .black.opacity(0.2), radius: 24, y: 12)
        }
    }
}
