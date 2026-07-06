import SwiftUI

struct WebCommentsSection<Item: Identifiable & Hashable>: View where Item.ID == String {
    let title: String
    let badge: String
    let comments: [Item]
    let author: (Item) -> String
    let text: (Item) -> String
    let date: (Item) -> String
    let memberSlug: (Item) -> String?
    let parentId: (Item) -> String?
    let isLoggedIn: Bool
    let currentUsername: String?
    @Binding var draft: String
    var isSubmitting: Bool
    var notice: String?
    var noticeIsError: Bool = false
    var replyTargetName: String?
    var onCancelReply: (() -> Void)?
    var onSubmit: () -> Void
    var onReply: ((Item) -> Void)?
    var onLoginRequest: () -> Void

    private var topLevel: [Item] {
        comments.filter { parentId($0)?.isEmpty != false }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(badge.uppercased())
                        .font(.web(size: 9, weight: .black))
                        .foregroundStyle(AppTheme.emerald600)
                    Text(title)
                        .font(.web(size: 14, weight: .black))
                        .foregroundStyle(AppTheme.stone900)
                        .textCase(.uppercase)
                }
                Spacer()
                Text("Üye Tartışması")
                    .font(.web(size: 9, weight: .bold))
                    .foregroundStyle(AppTheme.emerald700)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(AppTheme.emerald50)
                    .overlay(Capsule().stroke(AppTheme.emerald100))
                    .clipShape(Capsule())
            }
            .overlay(alignment: .bottom) {
                Rectangle().fill(AppTheme.border).frame(height: 1).offset(y: 8)
            }
            .padding(.bottom, 8)

            if let notice, !notice.isEmpty {
                Text(notice)
                    .font(.web(size: 12, weight: .bold))
                    .foregroundStyle(noticeIsError ? Color(hex: 0xB91C1C) : AppTheme.emerald700)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(noticeIsError ? Color(hex: 0xFEF2F2) : AppTheme.emerald50)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(noticeIsError ? Color(hex: 0xFECACA) : AppTheme.emerald100)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }

            composer

            if topLevel.isEmpty {
                Text("Henüz yorum yok — ilk yorumu siz yazın.")
                    .font(.web(size: 12, weight: .medium))
                    .foregroundStyle(AppTheme.stone500)
            } else {
                VStack(spacing: 10) {
                    ForEach(topLevel) { comment in
                        commentCard(comment, indent: 0)
                        ForEach(replies(for: comment)) { reply in
                            commentCard(reply, indent: 16)
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [AppTheme.cardBackground, AppTheme.stone50.opacity(0.4), AppTheme.emerald50.opacity(0.15)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    @ViewBuilder
    private var composer: some View {
        if isLoggedIn {
            VStack(alignment: .leading, spacing: 8) {
                if let replyTargetName {
                    HStack {
                        Text("Yanıt: \(replyTargetName)")
                            .font(.web(size: 10, weight: .bold))
                            .foregroundStyle(AppTheme.emerald700)
                        Spacer()
                        Button("İptal", action: { onCancelReply?() })
                            .font(.web(size: 10, weight: .black))
                    }
                }
                Text("Yorumunuz")
                    .font(.web(size: 10, weight: .black))
                    .foregroundStyle(AppTheme.stone500)
                    .textCase(.uppercase)
                HStack(alignment: .top, spacing: 10) {
                    avatarCircle(for: currentUsername ?? "U", highlight: true)
                    VStack(spacing: 8) {
                        TextField("Bu makale hakkındaki görüşünüzü paylaşın...", text: $draft, axis: .vertical)
                            .lineLimit(3 ... 6)
                            .font(.web(size: 14, weight: .medium))
                            .padding(12)
                            .background(AppTheme.cardBackground)
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        HStack {
                            Spacer()
                            Button(action: onSubmit) {
                                HStack(spacing: 6) {
                                    Image(systemName: "paperplane.fill")
                                    Text(isSubmitting ? "Gönderiliyor…" : "Gönder")
                                }
                                .font(.web(size: 11, weight: .black))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(AppTheme.stone950)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                            .buttonStyle(.plain)
                            .disabled(isSubmitting || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                }
            }
            .padding(.bottom, 8)
            .overlay(alignment: .bottom) {
                Rectangle().fill(AppTheme.border).frame(height: 1).offset(y: 8)
            }
        } else {
            VStack(spacing: 8) {
                Text("Yorum yazmak ve yanıtlamak için üye girişi gereklidir.")
                    .font(.web(size: 11, weight: .semibold))
                    .foregroundStyle(AppTheme.stone600)
                    .multilineTextAlignment(.center)
                Button(action: onLoginRequest) {
                    Text("Üye Girişi Yap veya Kaydol →")
                        .font(.web(size: 10, weight: .black))
                        .foregroundStyle(AppTheme.emerald700)
                }
                .buttonStyle(.plain)
            }
            .padding(14)
            .frame(maxWidth: .infinity)
            .background(AppTheme.amber50.opacity(0.7))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.amber200))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .padding(.bottom, 8)
            .overlay(alignment: .bottom) {
                Rectangle().fill(AppTheme.border).frame(height: 1).offset(y: 8)
            }
        }
    }

    private func replies(for comment: Item) -> [Item] {
        comments.filter { parentId($0) == comment.id }
    }

    private func commentCard(_ comment: Item, indent: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 10) {
            avatarCircle(for: author(comment), highlight: author(comment) == currentUsername)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(author(comment))
                        .font(.web(size: 11, weight: .black))
                        .foregroundStyle(AppTheme.stone900)
                        .textCase(.uppercase)
                    if memberSlug(comment) != nil {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 9))
                            .foregroundStyle(AppTheme.emerald600)
                    }
                    Spacer()
                    Text(date(comment))
                        .font(.web(size: 9, weight: .semibold))
                        .foregroundStyle(AppTheme.stone400)
                }
                Text(text(comment))
                    .font(.web(size: 14, weight: .medium))
                    .foregroundStyle(AppTheme.stone650)
                    .fixedSize(horizontal: false, vertical: true)
                if isLoggedIn, onReply != nil, indent == 0 {
                    Button {
                        onReply?(comment)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrowshape.turn.up.left.fill")
                            Text("Yanıtla")
                        }
                        .font(.web(size: 10, weight: .black))
                        .foregroundStyle(AppTheme.emerald700)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.leading, indent)
    }

    private func avatarCircle(for name: String, highlight: Bool) -> some View {
        Text(String(name.prefix(1)).uppercased())
            .font(.web(size: 11, weight: .black))
            .foregroundStyle(highlight ? AppTheme.emerald700 : AppTheme.stone700)
            .frame(width: 36, height: 36)
            .background(highlight ? AppTheme.emerald50 : AppTheme.stone100)
            .overlay(Circle().stroke(highlight ? AppTheme.emerald100 : AppTheme.border))
            .clipShape(Circle())
    }
}
