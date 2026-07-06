import Foundation

struct AdSlotConfig: Codable, Hashable {
    let mode: String?
    let image: String?
    let code: String?
    let link: String?
    let adsenseSlot: String?
}

enum AdSlotKey: String, CaseIterable {
    case homeTop = "home_top"
    case homeMid = "home_mid"
    case searchTop = "search_top"
    case detailTop = "detail_top"
    case detailSidebar = "detail_sidebar"

    var placeholder: (badge: String, title: String, cta: String, layout: String) {
        switch self {
        case .homeTop:
            return ("SPONSOR ALANI", "OTOMENZİL ANA SAYFA PREMIUM GÖRSEL REKLAM BANNER YERLEŞİMİ (970x90)", "Reklam ve Sponsorluk Alımı İçin İletişime Geçin →", "banner")
        case .homeMid:
            return ("MARKA ORTAKLIĞI", "ELEKTRİKLİ ŞARJ İSTASYONU VE ENERJİ SPONSORLUĞU BANNERI (728x90)", "Sponsorluk Detaylarını İnceleyin →", "banner")
        case .searchTop:
            return ("SPONSOR REKLAM", "OTOMENZİL KATALOG ARŞİV ENTEGRE REKLAM ALANI (970x90)", "Burada Yer Alın →", "banner")
        case .detailTop:
            return ("SPONSORLU ALAN", "OTOMENZİL KAMPANYA REKLAM BANNER ALANI (728x90)", "Reklam Vermek İçin Tıklayın →", "banner")
        case .detailSidebar:
            return ("REKLAM", "300x250 GENİŞ SPONSOR VE GÖRSEL BANNER ALANI", "Tanıtım & Sponsorluk Başvurusu", "sidebar")
        }
    }
}
