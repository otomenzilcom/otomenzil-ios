# Oto Menzil iOS

WordPress temasından veri çeken native iOS uygulaması (WebView yok).

## Ön koşul

Mac App Store'dan **Xcode** kurulu olmalı (ücretsiz, ~12 GB).

Cursor kodu yazar; uygulamayı çalıştırmak için Xcode kullanılır.

## Site adresini ayarla

`OtoMenzil/Config.swift` dosyasını aç:

```swift
static let siteBaseURL = "https://www.otomenzil.com"
```

Local XAMPP testi için:

```swift
static let siteBaseURL = "http://127.0.0.1/wordpress"
```

## WordPress tarafı

Tema içinde `inc/mobile-api.php` eklendi. Canlı siteye tema güncellemesi yükledikten sonra şu adresler çalışır:

- `/wp-json/otomenzil/v1/home`
- `/wp-json/otomenzil/v1/cars`
- `/wp-json/otomenzil/v1/cars/{slug}`
- `/wp-json/otomenzil/v1/blogs`

Tarayıcıda test: `https://SITEN.com/wp-json/otomenzil/v1/home`

## Uygulamayı önizleme (ilk kez)

1. **Xcode**'u aç
2. **File → Open** → bu klasördeki `OtoMenzil.xcodeproj`
3. Üstte cihaz olarak **iPhone 16** (Simulator) seç
4. ▶ **Run** (veya `Cmd + R`)
5. Simulator'da uygulama açılır

## Kendi iPhone'unda test

1. iPhone'u USB ile Mac'e bağla
2. Xcode'da cihaz listesinden telefonunu seç
3. **Signing & Capabilities** → Team olarak Apple ID'ni seç (ücretsiz hesap yeterli, 7 gün)
4. ▶ Run

## Cursor ile devam

Bu projeyi Cursor'da açabilirsin. Kod değişikliklerini Xcode'da Run ile test edersin.

## Sıradaki adımlar

- [ ] Canlı siteye tema + API dosyasını yükle
- [ ] Config.swift'te doğru site adresi
- [ ] Xcode kur ve ilk Run
- [ ] Marka sayfası, hesaplayıcılar, favoriler (sonraki sprint)
