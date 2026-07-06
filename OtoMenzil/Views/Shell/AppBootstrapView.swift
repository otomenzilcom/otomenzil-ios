import SwiftUI

struct AppBootstrapView: View {
    var message: String = "Katalog ve garaj verileri hazırlanıyor…"

    var body: some View {
        AuraLoadingView(message: message, showBrand: true)
    }
}
