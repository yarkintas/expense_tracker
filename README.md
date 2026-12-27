# Harcama Takibi

Tamamen çevrimdışı çalışan, Türkçe ve `₺` odaklı, **Orman & Defter** tasarımlı kişisel harcama takip uygulaması (Flutter + SQLite + yerel Android Widget).

![Flutter](https://img.shields.io/badge/Flutter-Material%203-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.11%2B-0175C2?logo=dart&logoColor=white)
![SQLite](https://img.shields.io/badge/Veri%20Katman%C4%B1-SQLite-003B57?logo=sqlite&logoColor=white)
![Android Widget](https://img.shields.io/badge/Android-4%C3%972%20Widget-3DDC84?logo=android&logoColor=white)
![Offline](https://img.shields.io/badge/Gizlilik-%25100%20%C3%87evrimd%C4%B1%C5%9F%C4%B1-1E5643)

## Ekran Görüntüleri

<table>
  <tr>
    <td align="center">
      <img src="docs/screenshots/01_home_light.png" width="240" alt="Özet ekranı - açık tema" /><br />
      <sub><b>Özet (Açık Tema)</b></sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/02_home_dark.png" width="240" alt="Harcama dağılımı - koyu tema" /><br />
      <sub><b>Harcama Dağılımı (Koyu Tema)</b></sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/03_transactions_light.png" width="240" alt="İşlemler ve filtreleme" /><br />
      <sub><b>İşlemler &amp; Filtreleme</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="docs/screenshots/04_add_transaction.png" width="240" alt="Hızlı işlem ekleme, hesap makinesi ve taksit" /><br />
      <sub><b>Hızlı İşlem &amp; Taksit</b></sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/05_budgets.png" width="240" alt="Aylık ve kategori bazlı bütçe limitleri" /><br />
      <sub><b>Bütçe Limitleri</b></sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/06_management.png" width="240" alt="Görünüm, güvenlik, hesaplar ve tekrarlayan işlemler" /><br />
      <sub><b>Yönetim &amp; Güvenlik</b></sub>
    </td>
  </tr>
</table>

> *Ekran görüntüleri örnek verilerle oluşturulmuştur.*

## Özellikler

### Özet & İşlemler
- **Dönem Seçici:** `< Aralık 2026 >` / `Tümü` ile seçili aya veya tüm zamanlara göre bakiye, gelir, gider ve grafik analizi. *Bütçe* sekmesinde de doğrudan dönem değiştirilebilir.
- **Hesap / Cüzdan Şeridi:** *Nakit*, *Banka Hesabı*, *Kredi Kartı* (ve özel hesaplar) için canlı bakiye kartları; dokunarak o hesaba göre listeyi filtreleme.
- **Karşılaştırma & İstatistikler:** Geçen aya göre gider değişim yüzdesi, günlük ortalama harcama ve en çok harcanan kategori özeti (hesap transferleri toplam gelir/gider ve bütçeyi etkilemez).
- **Etkileşimli Grafikler:**
  - *Nakit Akışı:* Seçili döneme göre senkronize günlük (7 gün), haftalık (4 hafta), aylık (6 ay) çubuk grafik ve `₺` formatlı tooltip.
  - *Harcama Dağılımı:* Pasta grafik + kategori legend'ı; dilime veya satıra dokunarak doğrudan kategoriye filtreleme.
- **Türkçe Arama & Filtre:** `İ/i`, `I/ı` uyumlu başlık/kategori/hesap/not araması, `Tümü / Gider / Gelir / Transfer`, hesap ve kategori chip'leri; `Bugün / Dün` gün gruplamalı işlem listesi.

### Hızlı İşlem Girişi & Taksit
- **Gider / Gelir / Transfer** desteği.
- **Akıllı Başlık Tamamlama:** Geçmiş kayıtlardan öneri ve tek dokunuşla kategori + hesap otomatik seçimi.
- **Canlı Türkçe Binlik Ayraç & Hesap Makinesi:** `1.250` gibi binlik tam sayılar güvenle algılanır; tutar alanında `+ - × ÷ =` işlemleri (`2400+600`, `3×45` vb.) anlık hesaplanır.
- **Taksitli Gider:** `2..12` taksit (`Toplam Tutar` / `Aylık Taksit`), kuruş-doğru bölme, ay sonu tarih uyarlaması, listede `1/3` rozeti ve düzenlemeden tüm taksitleri tek seferde silme.
- Türkçe takvim (`tr_TR`, ileri tarihli planlı kayıt destekli), dokunarak düzenleme ve sola kaydırıp silmede **Geri Al** (`Undo`).

### Bütçe Limitleri
- Aylık toplam bütçe ve kategori bazlı aylık limitler, doğrudan ay geçişli ekran.
- `%80` uyarı (kehribar) ve `%100` aşım (mercan kırmızı) ilerleme çubukları ve rozetleri, silmede **Geri Al** desteği ve mevcut limit düzenleme uyarısı.

### Yönetim, Güvenlik & Veri Koruma
- **Tekrarlayan İşlemler:** *Haftalık*, *Aylık* ve *Yıllık* sabit gelir/giderler; *Otomatik Ekle* veya *Onayımla Ekle* modları, atlanan geçmiş dönemleri otomatik yakalama ve uygulama öne gelince (`resumed`) kontrol, silmede **Geri Al**.
- **Özel Kategori & Hesap Yönetimi:** Silinen kategori veya hesaba bağlı işlemler silinmeden güvenli şekilde yedek kategoriye (`Diğer` / `Diğer Gelir`) veya `Nakit` hesabına taşınır.
- **Gizlilik Modu & Biyometrik Kilit:** Ana ekranda ve widgetta tek dokunuşla tutarları `•••• ₺` maskeleme ve isteğe bağlı parmak izi / cihaz kilidi (`local_auth`).
- **Otomatik Yerel Yedekleme & Dışa Aktarma:**
  - Değişikliklerde uygulama içinde otomatik son 7 günlük yedek + isteğe bağlı Android harici klasör (SAF) kopyası.
  - Sürüm 3 JSON tam yedek (v1/v2/v3 uyumlu) — paylaş, cihaza kaydet, panoya kopyala, dosyadan veya yapıştırarak geri yükle.
  - Türkçe Excel uyumlu (`;` ayraçlı, UTF-8 BOM, `Hesap` sütunlu) **Seçili Dönem / Tüm Zamanlar** CSV dışa aktarma.

### Android Ana Ekran Widget & Kısayollar
- **4×2 Ana Ekran Widget:** Güncel ayın bakiye, gelir, gider özetini (*Orman & Defter* temasıyla) ve hızlı `+ Ekle` kısayolunu sunar.
- **Uygulama İkonu Kısayolları:** İkona uzun basarak *Gider Ekle* / *Gelir Ekle* ekranını doğrudan açma.

## Tasarım Sistemi (Orman & Defter)

Merkezi Material 3 tema ve `AppPalette` `ThemeExtension` token'ları (`lib/theme/app_theme.dart`) ile **Açık / Koyu / Sistem** temaları desteklenir.

| Token | Açık | Koyu |
| --- | --- | --- |
| Arka Plan | `#F6F7F5` | `#111513` |
| Kart | `#FFFFFF` | `#181D1A` |
| Yükseltilmiş Yüzey | `#EEF0EC` | `#222925` |
| Bakiye Kartı | `#183A2F` | `#1A342B` |
| Ana Vurgu | `#1E5643` | `#3DA67E` |
| Gelir | `#15803D` | `#4CC38A` |
| Gider | `#C83232` | `#F06A6A` |
| Uyarı | `#D97706` | `#F59E0B` |

## Mimari & Proje Yapısı

```text
lib/
├── theme/         # Merkezi Material 3 AppTheme ve AppPalette renk token'ları
├── models/        # TransactionModel, AccountModel, CategoryModel, BudgetModel, RecurringRuleModel
├── repositories/  # ExpenseRepository arayüzü, SqliteExpenseRepository ve MemoryExpenseRepository
├── services/      # BackupService (JSON v3 & CSV), AutoBackupService, BiometricAuthService, AndroidPlatformService
├── providers/     # ExpenseProvider (ChangeNotifier) durum yönetimi ve türetilmiş hesaplamalar
├── screens/       # AppShell (Özet / Bütçe / Yönetim), HomeScreen, BudgetsScreen, ManagementScreen
├── widgets/       # Grafikler, kartlar, dönem seçici ve form bottom sheet'leri
└── utils/         # Türkçe para/tarih biçimlendirme ve canlı tutar/hesap makinesi giriş yardımcıları

android/app/src/main/
├── kotlin/com/yarkintas/harcama_takibi/  # ExpenseWidgetProvider.kt ve MainActivity.kt
└── res/                                  # 4×2 widget düzeni, çizimler ve uygulama kısayolları XML
```

## Kurulum, Test ve Derleme

```bash
flutter pub get
flutter analyze --fatal-infos
flutter test
flutter build apk --debug
flutter build apk --release
```

### İsteğe Bağlı Android Release İmzalama
Release APK'yı kendi sertifikanızla imzalayarak gelecekte verilerinizi silmeden güncellemek için `android/key.properties` dosyası oluşturabilirsiniz (`.gitignore` içinde hariç tutulmuştur):

```properties
storeFile=upload-keystore.jks
storePassword=SIFRENIZ
keyAlias=upload
keyPassword=SIFRENIZ
```
