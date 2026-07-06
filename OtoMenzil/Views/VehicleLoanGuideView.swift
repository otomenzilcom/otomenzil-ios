import SwiftUI

struct VehicleLoanGuideView: View {
    @State private var tocOpen = true

    private let tocItems: [(id: String, title: String)] = [
        ("ev-kredi-limitleri", "Kredi oranı ve vade"),
        ("hangi-modeller", "Hangi modeller?"),
        ("nihai-fatura", "Nihai fatura değeri"),
        ("bireysel-ticari", "Bireysel / ticari fark"),
        ("otv-avantaji", "ÖTV avantajı"),
        ("otv-oranlari-2026", "ÖTV oranları 2026"),
        ("rehin-fek", "Rehin ve fek"),
        ("genel-sartlar", "Genel şartlar"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Label("Rehber · BDDK 2026", systemImage: "book.fill")
                    .font(.web(size: 10, weight: .black))
                    .foregroundStyle(AppTheme.emerald700)
                Text("Elektrikli Araç Taşıt Kredisi Şartları ve Limitleri (2026)")
                    .font(.web(size: 18, weight: .black))
                    .foregroundStyle(AppTheme.stone900)
                Text("Yerli üretim tam elektrikli araçlarda geçerli BDDK kredi oranları, vade tavanları, nihai fatura baremleri, ÖTV avantajları ve taşıt kredisi genel şartlarını kapsayan güncel bilgilendirme rehberi.")
                    .font(.web(size: 12, weight: .medium))
                    .foregroundStyle(AppTheme.stone600)
                Text("Son güncelleme: 6 Mart 2026 · BDDK 11158")
                    .font(.web(size: 10, weight: .medium))
                    .foregroundStyle(AppTheme.stone400)
            }
            .padding(18)
            .background(
                LinearGradient(colors: [AppTheme.stone50, AppTheme.emerald50.opacity(0.35)], startPoint: .topLeading, endPoint: .bottomTrailing)
            )

            VStack(alignment: .leading, spacing: 20) {
                tocSection
                creditLimitsSection
                modelsSection
                invoiceSection
                purchaseTypeSection
                otvAdvantageSection
                otvRatesSection
                lienSection
                generalTermsSection
                sourceSection
                disclaimerSection
            }
            .padding(18)
        }
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private var tocSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button { tocOpen.toggle() } label: {
                HStack {
                    Text("İçindekiler")
                        .font(.web(size: 13, weight: .black))
                    Spacer()
                    Image(systemName: tocOpen ? "chevron.up" : "chevron.down")
                }
                .foregroundStyle(AppTheme.stone800)
            }
            .buttonStyle(.plain)

            if tocOpen {
                ForEach(tocItems, id: \.id) { item in
                    Text(item.title)
                        .font(.web(size: 12, weight: .semibold))
                        .foregroundStyle(AppTheme.emerald700)
                }
            }
        }
        .padding(14)
        .background(AppTheme.stone50)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var creditLimitsSection: some View {
        guideSection(title: "Elektrikli Araç Kredisi Kredi Oranı ve Vade Sınırları") {
            Text("Bankacılık Düzenleme ve Denetleme Kurulu (BDDK), yerli elektrikli araç üretimini teşvik etmek amacıyla kredi limitlerinde önemli bir güncellemeye gitti. 6 Mart 2025 tarihli ve 11158 sayılı Kurul Kararı uyarınca, Türkiye'de üretilen elektrik motorlu taşıtlar için uygulanan 2026 yılı güncel kredi oranları ve vade sınırları aşağıda yer almaktadır:")
                .font(.web(size: 13, weight: .medium))
                .foregroundStyle(AppTheme.stone700)

            guideTable(
                headers: ["Araç Fiyatı (TL)", "Kredi Oranı", "Vade Sayısı"],
                rows: [
                    ["0 – 2.500.000", "%70", "48 ay"],
                    ["2.500.001 – 5.000.000", "%50", "36 ay"],
                    ["5.000.001 – 6.500.000", "%30", "24 ay"],
                    ["6.500.001 – 7.500.000", "%20", "12 ay"],
                    ["7.500.001 ve üzeri", "Kredi kullanılamaz", "—"],
                ],
                highlightFirstRate: true
            )

            bulletList([
                "2.500.000 TL ve altındaki taşıtlar için: Araç değerinin %70'ine kadar kredi ve 48 ay vade,",
                "2.500.001 TL – 5.000.000 TL arasındaki taşıtlar için: Araç değerinin %50'sine kadar kredi ve 36 ay vade,",
                "5.000.001 TL – 6.500.000 TL arasındaki taşıtlar için: Araç değerinin %30'una kadar kredi ve 24 ay vade,",
                "6.500.001 TL – 7.500.000 TL arasındaki taşıtlar için: Araç değerinin %20'sine kadar kredi ve 12 ay vade,",
                "7.500.001 TL üzerindeki taşıtlar için: Kredi imkânı bulunmamaktadır (%0).",
            ])
        }
    }

    private var modelsSection: some View {
        guideSection(title: "Avantajlı Elektrikli Araç Kredisinden Hangi Modeller Yararlanır?") {
            Text("BDDK'nın sunduğu bu avantajlı kredi limitleri, markadan bağımsız olarak Türkiye sınırları içerisinde üretilen tam elektrikli araçları kapsamaktadır.")
                .font(.web(size: 13, weight: .medium))
            infoBox(title: "Mevcut modeller (Togg ve ticari araçlar)", tone: .neutral) {
                Text("Türkiye'nin yerli otomobili Togg (T10X ve T10F) bu düzenlemenin merkezinde yer almaktadır. Ford E-Transit, E-Tourneo Custom ve Volkswagen ID. Buzz gibi tam elektrikli hafif ticari modeller de bireysel alımlarda bu yüksek limitlerden faydalanabilmektedir.")
            }
            infoBox(title: "Üretimi planlanan markalar (2026)", tone: .emerald) {
                Text("Hyundai, BYD, Renault ve Tofaş gibi markaların yeni modellerinin de bu avantajlı kredi kapsamına dahil olması beklenmektedir.")
            }
            infoBox(title: "İthal modellerin durumu", tone: .amber) {
                Text("Tesla, BMW veya Mercedes-Benz EQ serisi gibi ithal modeller, tamamen elektrikli olsalar dahi Türkiye'de üretilme şartını karşılamadıkları için standart taşıt kredisi baremlerine tabidir.")
            }
            infoBox(title: "Hibrit araçlar", tone: .neutral) {
                Text("PHEV ve hibrit araçlar bu kapsamın dışındadır ve standart taşıt kredisi şartlarına tabidir.")
            }
        }
    }

    private var invoiceSection: some View {
        guideSection(title: "Nihai Fatura Değeri Nedir, Kredi Limitini Nasıl Etkiler?", tint: AppTheme.emerald50) {
            Text("Nihai fatura değeri, bir aracın tüm vergiler (ÖTV ve KDV), tescil masrafları ve standart donanımlar dahil anahtar teslim satış fiyatıdır.")
            Text("BDDK'nın belirlediği kredi limitleri ve vade sınırları doğrudan bu nihai rakam üzerinden hesaplanır.")
            Text("Kredi başvurusu yapmadan önce bayiden alacağınız teklif formundaki \"Genel Toplam\" hanesini kontrol etmeniz oldukça önemlidir.")
        }
    }

    private var purchaseTypeSection: some View {
        guideSection(title: "Elektrikli Araçlarda Bireysel ve Ticari Alım Farkı Var mı?") {
            HStack(alignment: .top, spacing: 10) {
                infoBox(title: "Bireysel alımlar", tone: .neutral) {
                    Text("Nihai fatura değeri baremleri ve vade sınırları katı bir şekilde uygulanır.")
                }
                infoBox(title: "Ticari (kurumsal) alımlar", tone: .neutral) {
                    Text("Kurumsal bünyede edinilen modellerde leasing ve ticari kredi ile daha esnek vadeler mümkün olabilir.")
                }
            }
        }
    }

    private var otvAdvantageSection: some View {
        guideSection(title: "Elektrikli Araçlarda ÖTV Avantajı") {
            Text("2026 yılı itibarıyla tam elektrikli otomobiller için uygulanan %25'lik temel ÖTV oranı, benzinli araçlardaki yüksek vergi dilimleriyle kıyaslandığında elektrikli araçları en ekonomik seçenek haline getiriyor.")
            Text("Taşıt kredisi limitleri yine nihai fatura değeri (vergiler dahil) üzerinden hesaplanır.")
        }
    }

    private var otvRatesSection: some View {
        guideSection(title: "Elektrikli Araç ÖTV Oranları 2026", tint: AppTheme.stone50) {
            guideTable(
                headers: ["Motor gücü", "Vergisiz satış tutarı", "ÖTV", "KDV"],
                rows: [
                    ["160 kW'ı geçmeyen", "1.650.000 TL'ye kadar", "%25", "%20"],
                    ["160 kW'ı geçmeyen", "1.650.000 TL üzeri", "%55", "%20"],
                    ["160 kW üzeri", "1.650.000 TL'ye kadar", "%65", "%20"],
                    ["160 kW üzeri", "1.650.000 TL üzeri", "%75", "%20"],
                ]
            )
        }
    }

    private var lienSection: some View {
        guideSection(title: "Taşıt Kredilerinde Rehin İşlemi ve Borç Bitiminde Fek Süreci") {
            Text("Kredi ile alınan araçlar, borç tamamen kapanana kadar banka lehine rehin (ipotek) tesis edilerek güvence altına alınır.")
            Text("Kredi borcunun tamamı ödendiğinde banka, rehin kaldırma (fek) bildirimini gerçekleştirir ve taşıtın tam mülkiyeti size geçer.")
        }
    }

    private var generalTermsSection: some View {
        guideSection(title: "Taşıt Kredisi Genel Şartları Nelerdir?") {
            bulletList([
                "Belgeli gelire sahip olmak (SGK kaydı ve vergi levhası)",
                "Taşıtın yaşının sıfır olması ya da çok yüksek olmaması",
                "Taşıt üzerinde herhangi bir kurum veya kişinin rehin kaydı olmaması",
                "Kişinin kredi notunun riskli seviyede olmaması",
                "Gelirin kredi taksit ödemelerini karşılayabilmesi",
            ])
        }
    }

    private var sourceSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Kaynak")
                .font(.web(size: 13, weight: .black))
            bulletList([
                "21.03.2024 Tarihli 10880 Sayılı Bankacılık Düzenleme ve Denetleme Kurulu Kararı",
                "06.03.2025 Tarihli 11158 Sayılı Bankacılık Düzenleme ve Denetleme Kurulu Kararı",
            ])
        }
        .padding(14)
        .background(AppTheme.stone50)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var disclaimerSection: some View {
        Text("Yasal uyarı: Bu içerik yalnızca genel bilgilendirme amacı taşır; yatırım veya kredi tavsiyesi niteliğinde değildir. Nihai kredi teklifi, faiz oranı ve onay süreci bankanızın güncel politikasına bağlıdır.")
            .font(.web(size: 11, weight: .medium))
            .foregroundStyle(Color(hex: 0x92400E))
            .padding(14)
            .background(Color(hex: 0xFFFBEB))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(hex: 0xFDE68A)))
            .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    @ViewBuilder
    private func guideSection<Content: View>(title: String, tint: Color = AppTheme.cardBackground, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.web(size: 16, weight: .black))
                .foregroundStyle(AppTheme.stone900)
            content()
        }
        .padding(14)
        .background(tint)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private enum InfoTone { case neutral, emerald, amber }

    @ViewBuilder
    private func infoBox<Content: View>(title: String, tone: InfoTone, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.web(size: 13, weight: .black))
            content()
                .font(.web(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.stone700)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tone == .emerald ? AppTheme.emerald50.opacity(0.6) : tone == .amber ? Color(hex: 0xFFFBEB) : AppTheme.stone50)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(tone == .emerald ? AppTheme.emerald100 : tone == .amber ? Color(hex: 0xFDE68A) : AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func guideTable(headers: [String], rows: [[String]], highlightFirstRate: Bool = false) -> some View {
        WebArticleTable(headers: headers, rows: rows, highlightFirstRate: highlightFirstRate)
    }

    private func bulletList(_ items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(items, id: \.self) { item in
                HStack(alignment: .top, spacing: 8) {
                    Circle().fill(AppTheme.emerald600).frame(width: 6, height: 6).padding(.top, 6)
                    Text(item)
                        .font(.web(size: 12, weight: .medium))
                        .foregroundStyle(AppTheme.stone700)
                }
            }
        }
    }
}
