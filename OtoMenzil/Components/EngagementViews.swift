import SwiftUI

struct CarRatingVoteBar: View {
    let carId: String
    let initialAverage: Double
    let initialCount: Int
    var nonceProvider: () async -> String?

    @State private var average: Double
    @State private var count: Int
    @State private var hasVoted = false
    @State private var selectedRating = 0.0
    @State private var isSubmitting = false
    @State private var errorMessage: String?
    @State private var successMessage: String?

    private let api = APIClient()

    init(carId: String, average: Double, count: Int, nonceProvider: @escaping () async -> String?) {
        self.carId = carId
        self.initialAverage = average
        self.initialCount = count
        self.nonceProvider = nonceProvider
        _average = State(initialValue: average)
        _count = State(initialValue: count)
    }

    private var displayValue: Double {
        hasVoted ? average : selectedRating
    }

    private var starFill: Int {
        let value = hasVoted ? average : selectedRating
        return max(0, min(5, Int(value.rounded())))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(formatScore(displayValue))
                        .font(.system(size: 32, weight: .black))
                        .foregroundStyle(AppTheme.stone900)
                    Text("/5")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(AppTheme.stone400)
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 2) {
                        ForEach(1 ... 5, id: \.self) { star in
                            Image(systemName: star <= starFill ? "star.fill" : "star")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(star <= starFill ? Color(hex: 0xFBBF24) : AppTheme.stone300)
                        }
                    }

                    VStack(spacing: 6) {
                        if !hasVoted, selectedRating > 0 {
                            Text("\(Int(selectedRating))")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(AppTheme.inverseButtonForeground)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(AppTheme.inverseButtonBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .offset(x: sliderThumbOffset)
                        }

                        Slider(
                            value: Binding(
                                get: { hasVoted ? average : selectedRating },
                                set: { newValue in
                                    guard !hasVoted, !isSubmitting else { return }
                                    selectedRating = Double(Int(newValue.rounded()))
                                }
                            ),
                            in: 0 ... 5,
                            step: 1
                        )
                        .tint(AppTheme.emerald500)
                        .disabled(hasVoted || isSubmitting)
                    }
                }
            }

            HStack {
                Text("\(count.formatted()) Oylama")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(AppTheme.stone500)

                Spacer()

                Button {
                    Task { await vote(Int(selectedRating)) }
                } label: {
                    Text(isSubmitting ? "…" : "Oyla")
                        .font(.system(size: 11, weight: .black))
                        .textCase(.uppercase)
                        .foregroundStyle(canSubmit ? .white : AppTheme.stone400)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(canSubmit ? AppTheme.emerald500 : AppTheme.stone100)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .disabled(!canSubmit)
            }

            Text(hasVoted ? "Bu araç için oy kullandınız." : "Sadece bir defa oy verebilirsiniz.")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(AppTheme.stone450)

            if let successMessage {
                Text(successMessage)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(AppTheme.emerald700)
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.red)
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.innerRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.innerRadius))
        .task { await loadStatus() }
    }

    private var canSubmit: Bool {
        !hasVoted && !isSubmitting && selectedRating >= 1
    }

    private var sliderThumbOffset: CGFloat {
        CGFloat(displayValue / 5.0) * 180
    }

    private func formatScore(_ value: Double) -> String {
        if hasVoted {
            return value > 0 ? String(format: "%.1f", value) : "0"
        }
        return selectedRating > 0 ? String(format: "%.0f", selectedRating) : "0"
    }

    @MainActor
    private func loadStatus() async {
        guard let nonce = await nonceProvider() else { return }
        if let status = try? await api.fetchCarRatingStatus(carId: carId, nonce: nonce) {
            average = status.average
            count = status.count
            hasVoted = status.voted
        }
    }

    @MainActor
    private func vote(_ rating: Int) async {
        guard rating >= 1 else { return }
        guard let nonce = await nonceProvider() else { return }
        isSubmitting = true
        errorMessage = nil
        successMessage = nil
        defer { isSubmitting = false }

        do {
            let response = try await api.voteCarRating(carId: carId, rating: rating, nonce: nonce)
            if let stats = response.stats {
                average = stats.average
                count = stats.count
                hasVoted = stats.voted
            } else {
                hasVoted = true
            }
            successMessage = "Oyunuz kaydedildi."
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct ChargingSimulatorSection: View {
    let car: CarDetail

    @State private var charger: ChargerType = .wallbox
    @State private var startPercent = 20.0
    @State private var targetPercent = 80.0

    private var effectivePower: Double {
        charger.effectivePowerKw(for: car)
    }

    private var minutes: Double {
        ChargingSimulator.estimateMinutes(
            batteryKwh: car.batteryKwh ?? 0,
            startPercent: startPercent,
            targetPercent: targetPercent,
            chargerPowerKw: effectivePower
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("BATARYA & DOLUM LABORATUVARI")
                .font(.system(size: 10, weight: .black))
                .foregroundStyle(Color(hex: 0x0284C7))
            Text("Şarj Dolum ve Süre Tahmin Simülatörü")
                .font(.system(size: 17, weight: .black))
                .foregroundStyle(AppTheme.stone900)
            Text("\(car.batteryKwh.map { String(format: "%.1f kWh", $0) } ?? "—") batarya için tahmini dolum süresi.")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.stone500)

            ForEach(ChargerType.allCases) { item in
                Button { charger = item } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.label)
                                .font(.system(size: 12, weight: .black))
                                .foregroundStyle(charger == item ? Color(hex: 0x0C4A6E) : AppTheme.stone850)
                            Text(item.description)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(AppTheme.stone500)
                        }
                        Spacer()
                        Text("\(item.connectionType) \(Int(item.powerKw)) kW")
                            .font(.system(size: 10, weight: .black))
                            .foregroundStyle(item.connectionType == "DC" ? Color(hex: 0xC2410C) : Color(hex: 0x1D4ED8))
                    }
                    .padding(12)
                    .background(charger == item ? Color(hex: 0xF0F9FF) : AppTheme.stone50)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(charger == item ? Color(hex: 0x38BDF8) : AppTheme.border)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }

            sliderRow("Başlangıç", value: $startPercent, max: 95)
            sliderRow("Hedef", value: $targetPercent, max: 100)

            VStack(alignment: .leading, spacing: 6) {
                Text("Tahmini süre")
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(AppTheme.stone400)
                Text(ChargingSimulator.formatDuration(minutes))
                    .font(.system(size: 24, weight: .black))
                    .foregroundStyle(Color(hex: 0x0284C7))
                Text("Etkin güç: \(String(format: "%.1f", effectivePower)) kW · %\(Int(startPercent)) → %\(Int(targetPercent))")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(AppTheme.stone500)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(hex: 0xF0F9FF))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
        .onChange(of: startPercent) { _, newValue in
            if targetPercent <= newValue { targetPercent = min(100, newValue + 5) }
        }
    }

    private func sliderRow(_ title: String, value: Binding<Double>, max: Double) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title.uppercased())
                    .font(.system(size: 9, weight: .heavy))
                    .foregroundStyle(AppTheme.stone400)
                Spacer()
                Text("%\(Int(value.wrappedValue))")
                    .font(.system(size: 11, weight: .black))
            }
            Slider(value: value, in: 0 ... max, step: 5)
                .tint(Color(hex: 0x0284C7))
        }
    }
}

struct ReportErrorSheet: View {
    let car: CarDetail
    @Bindable var auth: AuthStore
    var onSuccess: () -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var message = ""
    @State private var isSubmitting = false
    @State private var errorMessage: String?

    private let api = APIClient()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Hata Bildir")
                    .font(.web(size: 15, weight: .black))
                    .foregroundStyle(AppTheme.stone900)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.web(size: 12, weight: .bold))
                        .foregroundStyle(AppTheme.stone500)
                        .frame(width: 28, height: 28)
                        .background(AppTheme.stone100)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }

            Text("Veri hatası veya eksik bilgi mi fark ettiniz? Kısa bir açıklama bırakın.")
                .font(.web(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.stone600)

            TextEditor(text: $message)
                .frame(height: 96)
                .padding(8)
                .font(.web(size: 13, weight: .medium))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))

            if let errorMessage {
                Text(errorMessage)
                    .font(.web(size: 11, weight: .semibold))
                    .foregroundStyle(.red)
            }

            Button {
                Task { await submit() }
            } label: {
                Group {
                    if isSubmitting { ProgressView().tint(.white) }
                    else { Text("Bildirimi Gönder") }
                }
                .font(.web(size: 12, weight: .black))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(AppTheme.emerald600)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .disabled(isSubmitting || message.trimmingCharacters(in: .whitespacesAndNewlines).count < 10)
        }
        .padding(16)
        .presentationDetents([.height(280)])
        .presentationDragIndicator(.visible)
    }

    @MainActor
    private func submit() async {
        guard let nonce = await auth.fetchFreshNonce() else { return }
        isSubmitting = true
        errorMessage = nil
        defer { isSubmitting = false }

        do {
            _ = try await api.submitErrorReport(
                message: message,
                carId: car.id,
                carTitle: car.displayTitle,
                nonce: nonce
            )
            dismiss()
            onSuccess()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct CarReviewsSection: View {
    let carId: String
    @Bindable var auth: AuthStore
    var nonceProvider: () async -> String?

    @State private var reviews: [CarReview] = []
    @State private var newComment = ""
    @State private var isLoading = true
    @State private var isSubmitting = false
    @State private var notice: String?
    @State private var noticeIsError = false
    @State private var replyParentId: String?
    @State private var replyTargetName: String?

    private let api = APIClient()

    var body: some View {
        Group {
            if isLoading {
                ProgressView().padding()
            } else {
                WebCommentsSection(
                    title: "Kullanıcı Yorumları (\(reviews.count))",
                    badge: "Topluluk",
                    comments: reviews,
                    author: { $0.userName },
                    text: { $0.comment },
                    date: { $0.date },
                    memberSlug: { $0.memberSlug },
                    parentId: { $0.parentId },
                    isLoggedIn: auth.isLoggedIn,
                    currentUsername: auth.currentUser?.username,
                    draft: $newComment,
                    isSubmitting: isSubmitting,
                    notice: notice,
                    noticeIsError: noticeIsError,
                    replyTargetName: replyTargetName,
                    onCancelReply: {
                        replyParentId = nil
                        replyTargetName = nil
                    },
                    onSubmit: { Task { await submitReview() } },
                    onReply: { review in
                        replyParentId = review.id
                        replyTargetName = review.userName
                    },
                    onLoginRequest: {
                        auth.openAuth(message: "Yorum yapabilmek için giriş yapmalısınız.")
                    }
                )
            }
        }
        .task { await loadReviews() }
    }

    @MainActor
    private func loadReviews() async {
        isLoading = true
        reviews = (try? await api.fetchCarReviews(slug: carId)) ?? []
        isLoading = false
    }

    @MainActor
    private func submitReview() async {
        guard let nonce = await auth.fetchFreshNonce() else { return }
        isSubmitting = true
        notice = nil
        noticeIsError = false
        defer { isSubmitting = false }
        do {
            let review = try await api.addCarReview(
                carId: carId,
                comment: newComment,
                nonce: nonce,
                parentId: replyParentId
            )
            reviews.insert(review, at: 0)
            newComment = ""
            replyParentId = nil
            replyTargetName = nil
            notice = "Yorumunuz gönderildi."
            noticeIsError = false
        } catch {
            notice = error.localizedDescription
            noticeIsError = true
        }
    }
}

struct BlogCommentsSection: View {
    let blogId: String
    @Bindable var auth: AuthStore
    var nonceProvider: () async -> String?

    @State private var comments: [BlogComment] = []
    @State private var newComment = ""
    @State private var isLoading = true
    @State private var isSubmitting = false
    @State private var notice: String?
    @State private var noticeIsError = false
    @State private var replyParentId: String?
    @State private var replyTargetName: String?

    private let api = APIClient()

    var body: some View {
        Group {
            if isLoading {
                ProgressView()
            } else {
                WebCommentsSection(
                    title: "Makale Yorumları (\(comments.count))",
                    badge: "Topluluk",
                    comments: comments,
                    author: { $0.userName },
                    text: { $0.text },
                    date: { $0.date },
                    memberSlug: { $0.memberSlug },
                    parentId: { $0.parentId },
                    isLoggedIn: auth.isLoggedIn,
                    currentUsername: auth.currentUser?.username,
                    draft: $newComment,
                    isSubmitting: isSubmitting,
                    notice: notice,
                    noticeIsError: noticeIsError,
                    replyTargetName: replyTargetName,
                    onCancelReply: {
                        replyParentId = nil
                        replyTargetName = nil
                    },
                    onSubmit: { Task { await submit() } },
                    onReply: { comment in
                        replyParentId = comment.id
                        replyTargetName = comment.userName
                    },
                    onLoginRequest: {
                        auth.openAuth(message: "Yorum paylaşabilmek için oturum açmalısınız.")
                    }
                )
            }
        }
        .task { await load() }
    }

    @MainActor
    private func load() async {
        isLoading = true
        comments = (try? await api.fetchBlogComments(slug: blogId)) ?? []
        isLoading = false
    }

    @MainActor
    private func submit() async {
        guard let nonce = await auth.fetchFreshNonce() else { return }
        isSubmitting = true
        notice = nil
        noticeIsError = false
        defer { isSubmitting = false }
        do {
            let comment = try await api.addBlogComment(
                blogId: blogId,
                text: newComment,
                nonce: nonce,
                parentId: replyParentId
            )
            comments.append(comment)
            newComment = ""
            replyParentId = nil
            replyTargetName = nil
            notice = "Yorumunuz gönderildi."
            noticeIsError = false
        } catch {
            notice = error.localizedDescription
            noticeIsError = true
        }
    }
}

struct CompareCommentsSection: View {
    let carIds: [String]
    let cars: [CarSummary]
    @Bindable var auth: AuthStore
    var nonceProvider: () async -> String?

    @State private var comments: [CompareComment] = []
    @State private var newComment = ""
    @State private var preferredCarId = ""
    @State private var replyParentId: String?
    @State private var replyTargetName: String?
    @State private var isSubmitting = false
    @State private var isLoading = false
    @State private var notice: String?
    @State private var noticeIsError = false

    private let api = APIClient()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if carIds.count >= 2 {
                preferredPicker

                WebCommentsSection(
                    title: "Karşılaştırma Yorumları",
                    badge: "Topluluk",
                    comments: comments,
                    author: \.userName,
                    text: \.text,
                    date: \.date,
                    memberSlug: \.memberSlug,
                    parentId: \.parentId,
                    isLoggedIn: auth.isLoggedIn,
                    currentUsername: auth.currentUser?.username,
                    draft: $newComment,
                    isSubmitting: isSubmitting || isLoading,
                    notice: notice,
                    noticeIsError: noticeIsError,
                    replyTargetName: replyTargetName,
                    onCancelReply: cancelReply,
                    onSubmit: { Task { await submit() } },
                    onReply: beginReply,
                    onLoginRequest: { auth.openAuth(message: "Karşılaştırma yorumu yapmak için giriş yapın.") }
                )
            }
        }
        .task(id: carIds.joined(separator: "|")) {
            await loadComments()
        }
    }

    private var preferredPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("HANGİ MODELİ TERCİH EDERSİNİZ?")
                .font(.web(size: 9, weight: .black))
                .foregroundStyle(AppTheme.stone500)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Button {
                        preferredCarId = ""
                    } label: {
                        Text("Kararsızım")
                            .font(.web(size: 10, weight: .bold))
                            .foregroundStyle(preferredCarId.isEmpty ? .white : AppTheme.stone700)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(preferredCarId.isEmpty ? AppTheme.emerald700 : AppTheme.cardBackground)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(preferredCarId.isEmpty ? AppTheme.emerald600 : AppTheme.border))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)

                    ForEach(cars) { car in
                        Button {
                            preferredCarId = preferredCarId == car.id ? "" : car.id
                        } label: {
                            Text(car.displayTitle)
                                .font(.web(size: 10, weight: .bold))
                                .foregroundStyle(preferredCarId == car.id ? .white : AppTheme.stone700)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(preferredCarId == car.id ? AppTheme.emerald600 : AppTheme.cardBackground)
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(preferredCarId == car.id ? AppTheme.emerald600 : AppTheme.border))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(14)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    @MainActor
    private func loadComments() async {
        guard carIds.count >= 2 else { return }
        isLoading = true
        defer { isLoading = false }
        guard let nonce = await nonceProvider() else { return }
        do {
            let payload = try await api.fetchCompareComments(carIds: carIds, nonce: nonce)
            comments = payload.comments
        } catch {
            // Yorum listesi yüklenemezse formu kirletme; gönderimde tekrar denenecek.
        }
    }

    private func beginReply(_ comment: CompareComment) {
        replyParentId = comment.id
        replyTargetName = comment.userName
    }

    private func cancelReply() {
        replyParentId = nil
        replyTargetName = nil
    }

    @MainActor
    private func submit() async {
        await submitComment(retryOnNonceFailure: true)
    }

    @MainActor
    private func submitComment(retryOnNonceFailure: Bool) async {
        guard auth.isLoggedIn else {
            auth.openAuth(message: "Karşılaştırma yorumu yapmak için giriş yapın.")
            return
        }
        isSubmitting = true
        notice = nil
        noticeIsError = false
        defer { isSubmitting = false }

        let nonce = await auth.fetchFreshNonce() ?? ""
        do {
            let comment = try await api.addCompareComment(
                carIds: carIds,
                text: newComment,
                nonce: nonce,
                parentId: replyParentId,
                preferredCarId: preferredCarId.isEmpty ? nil : preferredCarId
            )
            comments.append(comment)
            newComment = ""
            replyParentId = nil
            replyTargetName = nil
            notice = "Yorumunuz gönderildi."
            noticeIsError = false
        } catch {
            let message = error.localizedDescription
            if retryOnNonceFailure, message.localizedCaseInsensitiveContains("güvenlik") {
                _ = await auth.fetchFreshNonce()
                await submitComment(retryOnNonceFailure: false)
                return
            }
            notice = message
            noticeIsError = true
        }
    }
}
