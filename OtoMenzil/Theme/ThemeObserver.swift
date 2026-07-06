import SwiftUI

/// Tema değişiminde alt view ağacını yeniden değerlendirir.
struct ThemeTokenReader<Content: View>: View {
    @Bindable var preferences: AppPreferencesStore
    @ViewBuilder let content: () -> Content

    var body: some View {
        let isDark = preferences.useDarkMode
        let _ = AppTheme.syncDarkMode(isDark)
        content()
            .environment(\.colorScheme, isDark ? .dark : .light)
    }
}
