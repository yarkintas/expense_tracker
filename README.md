# Harcama Takibi

Tamamen çevrimdışı çalışan, Türkçe ve `₺` odaklı, **Orman & Defter** tasarımlı kişisel harcama takip uygulaması (Flutter + SQLite).

## Özellikler

### Özet & İşlemler
- **Dönem Seçici:** `< Aralık 2026 >` / `Tümü` ile seçili aya veya tüm zamanlara göre bakiye, gelir, gider ve grafik analizi.
- **Karşılaştırma & İstatistikler:** Geçen aya göre gider değişim yüzdesi, günlük ortalama harcama ve en çok harcanan kategori özeti.
- **Etkileşimli Grafikler:**
  - *Nakit Akışı:* Günlük (7 gün), haftalık (4 hafta), aylık (6 ay) çubuk grafik ve `₺` formatlı tooltip.
  - *Harcama Dağılımı:* Pasta grafik + kategori legend'ı; dilime veya satıra dokunarak doğrudan kategoriye filtreleme.
- **Hızlı İşlem Yönetimi:** Gider/Gelir türüne göre ayrılmış kategoriler, Türkçe takvim (`tr_TR`), binlik ayraçlı tutar girişi (`1.250,50`), isteğe bağlı not alanı, dokunarak düzenleme ve sola kaydırıp silmede **Geri Al** (`Undo`).
- **Türkçe Arama & Filtre:** `İ/i`, `I/ı` uyumlu başlık/kategori/not araması, `Tümü / Gider / Gelir` ve kategori chip'leri, `Bugün / Dün` gün gruplamalı `SliverList.builder` listesi.

### Bütçe Limitleri
- Aylık toplam bütçe ve kategori bazlı aylık limitler.
- `%80` uyarı (kehribar) ve `%100` aşım (mercan kırmızı) ilerleme çubukları ve rozetleri.

### Yönetim & Veri Güvenliği
- **Tekrarlayan İşlemler:** Maaş, kira, abonelik gibi aylık sabit gelir/giderler; *Otomatik Ekle* veya *Onayımla Ekle* modları (Şubat / 31. gün otomatik ay sonu uyarlaması dahil).
- **Özel Kategori Yönetimi:** Release icon tree-shaking ile tam uyumlu sabit güvenli ikon ve renk paletinden yeni kategori ekleme/düzenleme; silinen kategorideki işlemler silinmeden güvenli şekilde `Diğer` / `Diğer Gelir` kategorisine taşınır.
- **Yedekleme & Dışa Aktarma:** Sürüm 2 JSON tam yedek al/geri yükle (dosya paylaşımı, dosya seçici veya panodan kopyala/yapıştır) ve Türkçe Excel uyumlu (`;` ayraçlı, UTF-8 BOM) CSV dışa aktarma.
- **Görünüm:** *Orman & Defter* Açık / Koyu / Sistem teması (`AppTheme` + `AppPalette` `ThemeExtension`).

## Mimari & Veri Katmanı
- `lib/theme/` — Merkezi Material 3 `AppTheme` ve `AppPalette` renk token'ları (`Orman & Defter`).
- `lib/models/` — `TransactionModel`, `CategoryModel` (güvenli `iconKey` kayıt defteri), `BudgetModel`, `RecurringRuleModel`.
- `lib/repositories/` — `ExpenseRepository` arayüzü, `SqliteExpenseRepository` (`sqflite`, eski `SharedPreferences` verilerinden tek seferlik otomatik geçiş) ve testler için `MemoryExpenseRepository`.
- `lib/services/` — `BackupService` (JSON v2 & CSV) ve `BackupFileHelper` (`path_provider`, `share_plus`, `file_picker`).
- `lib/providers/` — `ExpenseProvider` (`ChangeNotifier`) durum yönetimi ve türetilmiş hesaplamalar.
- `lib/screens/` — `AppShell` (`Özet` / `Bütçe` / `Yönetim`), `HomeScreen`, `BudgetsScreen`, `ManagementScreen`.
- `lib/widgets/` — Modüler bileşenler ve form bottom sheet'leri.

## Kurulum, Test ve Derleme

```bash
flutter pub get
flutter analyze --fatal-infos
flutter test
flutter build apk --debug
flutter build apk --release
```

## Renk Paleti (Orman & Defter)

| Token | Açık | Koyu |
| --- | --- | --- |
| Arka Plan | `#F6F7F5` | `#111513` |
| Kart | `#FFFFFF` | `#181D1A` |
| Bakiye Kartı | `#183A2F` | `#1A342B` |
| Ana Vurgu | `#1E5643` | `#3DA67E` |
| Gelir | `#15803D` | `#4CC38A` |
| Gider | `#C83232` | `#F06A6A` |
