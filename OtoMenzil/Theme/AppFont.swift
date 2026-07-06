import SwiftUI

enum AppFont {
    static func registerFonts() {
        guard let url = Bundle.main.url(forResource: "Outfit-Regular", withExtension: "ttf") else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }

    static func outfit(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .custom("Outfit", size: size).weight(weight)
    }
}

extension Font {
    static func web(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        AppFont.outfit(size: size, weight: weight)
    }
}

extension View {
    func webFont(_ size: CGFloat, weight: Font.Weight = .regular) -> some View {
        font(.web(size: size, weight: weight))
    }

    /// Web sitesiyle aynı Outfit font ailesini tüm alt görünümlere uygular.
    func webTypography() -> some View {
        environment(\.font, .web(size: 16))
    }
}

import CoreText
