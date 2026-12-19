# Catetin Mobile (Flutter)

Aplikasi mobile **Catetin** — pencatat pengeluaran semi-otomatis dengan tema *Sage & Cream* (mode terang & gelap).

## Struktur Utama (`lib/`)

- `theme/` — Sistem warna *Sage & Cream* (`ThemeExtension<CatetinColors>`) & tipografi (`Manrope` + `DM Sans`).
- `models/` — Model data immutable (`Transaction`, `WalletAccount`, `CategoryRule`, `CategoryMeta`).
- `domain/` — Logika domain murni sejajar dengan `@catetin/core`: parser notifikasi Rupiah, learning categorizer, two-sided transfer matcher, dan subscription detector (median + MAD).
- `data/` — Kontrak `TransactionRepository` (saat ini `InMemoryTransactionRepository`, siap di-swap ke Drift/SQLite).
- `state/` — `CatetinState` (`Provider` / `ChangeNotifier`) untuk seluruh alur UI & learning loop.
- `capture/` — Jembatan `EventChannel` & `MethodChannel` ke `NotificationService.kt` Android.
- `widgets/` — Maskot kucing vektor (`CatetinCat`), donut chart kustom bergaris (`SpendingDonutCard`), baris transaksi, dan empty state.
- `screens/` — 4 tab utama (Beranda, Transaksi, Review, Insight) + Detail Transaksi, Dompet, Pengaturan, dan Catat Manual.

## Menjalankan & Menguji

```powershell
cd mobile
flutter pub get
dart analyze
flutter test
flutter run
```

## Catatan Akses Notifikasi Android

`NotificationService.kt` sudah terdaftar di `android/app/src/main/AndroidManifest.xml`. Untuk mengaktifkan auto-capture di HP Android, buka **Pengaturan → Akses notifikasi Android** di dalam aplikasi dan aktifkan izin untuk **Catetin**.

Untuk mencoba alur parsing otomatis tanpa menunggu notifikasi bank sungguhan, gunakan tombol **Simulasi notifikasi pembayaran masuk** di layar Pengaturan.
