import SwiftUI

struct DataVerificationBadgeView: View {
    let verified: Bool
    var compact = false

    @State private var isOpen = false

    private struct Copy {
        let label: String
        let shortLabel: String
        let title: String
        let body: String
    }

    private var copy: Copy {
        if verified {
            return Copy(
                label: "Doğrulanmış Araç Verileri",
                shortLabel: "Veriler Doğrulandı",
                title: "Teknik veriler doğrulandı",
                body: "Menzil, batarya kapasitesi, şarj süresi, fiyat ve teknik parametreler resmi üretici / yetkili satıcı kaynaklarıyla karşılaştırılarak kontrol edilmiştir."
            )
        }
        return Copy(
            label: "Doğrulanmamış Araç Verileri",
            shortLabel: "Veriler Doğrulanmadı",
            title: "Teknik veriler henüz doğrulanmadı",
            body: "Bu model yeni olabilir veya teknik bilgiler güncelleme aşamasındadır. Gösterilen menzil, batarya, şarj ve fiyat değerleri bilgilendirme amaçlıdır; yakında doğrulanmış veri olarak güncellenecektir."
        )
    }

    var body: some View {
        Button { isOpen = true } label: {
            HStack(spacing: 6) {
                Image(systemName: verified ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .font(.web(size: compact ? 11 : 12, weight: .bold))
                Text(compact ? copy.shortLabel : copy.label)
                    .font(.web(size: compact ? 9 : 10, weight: .black))
                    .textCase(.uppercase)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Image(systemName: "info.circle")
                    .font(.web(size: compact ? 9 : 10, weight: .semibold))
                    .opacity(0.7)
            }
            .foregroundStyle(verified ? AppTheme.emerald700 : Color(hex: 0x92400E))
            .frame(maxWidth: compact ? .infinity : nil)
            .padding(.horizontal, compact ? 12 : 12)
            .padding(.vertical, compact ? 10 : 6)
            .background(verified ? AppTheme.emerald50 : AppTheme.amber50)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(verified ? AppTheme.emerald100 : AppTheme.amber200, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $isOpen) {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(copy.title)
                            .font(.web(size: 13, weight: .black))
                            .foregroundStyle(verified ? AppTheme.emerald700 : Color(hex: 0x92400E))
                            .textCase(.uppercase)
                        Text(copy.body)
                            .font(.web(size: 14, weight: .medium))
                            .foregroundStyle(AppTheme.stone600)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .background(AppTheme.pageBackground)
                .navigationTitle(compact ? copy.shortLabel : copy.label)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Kapat") { isOpen = false }
                            .font(.web(size: 14, weight: .bold))
                    }
                }
            }
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
    }
}
