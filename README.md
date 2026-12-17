# सापटी खाता — Sapati Khata

> **A Nepali-first, fully offline loan ledger for family and village money lending.**

[![Flutter](https://img.shields.io/badge/Flutter-3.22%2B-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Web-3DDC84?logo=android&logoColor=white)](#platform-support)
[![License](https://img.shields.io/badge/Use-Private%20family%20project-6b7280)](#license)
[![Release](https://img.shields.io/badge/Release-v1.0.0-maroon)](https://github.com/HemantaBhattarai5i/Sapati-KhataApp/releases/latest)

Sapati Khata (सापटी खाता) is a simple, private loan book for recording who took or
gave money, the date, the agreed interest rate and every payment. The app
calculates **simple interest** and the remaining balance, then exports the whole
ledger to **Excel (`.xlsx`)** or **LibreOffice (`.ods`)**.

It is designed for parents and elders: large touch targets, Bikram Sambat dates,
Nepali digits, amounts written in words, and a plain-language legal note.

---

## ⬇️ Download the APK

| | |
| --- | --- |
| **Direct download (v1.0.0)** | **[Sapati-Khata.apk](https://github.com/HemantaBhattarai5i/Sapati-KhataApp/releases/download/v1.0.0/Sapati-Khata.apk)** |
| **All releases** | [GitHub Releases](https://github.com/HemantaBhattarai5i/Sapati-KhataApp/releases) |
| **Version** | 1.0.0 (build 1) |
| **Package** | `np.sapati.sapati_khata` |
| **Size** | ~54 MB (universal release APK) |
| **Android** | Compatible with modern Android devices (Flutter defaults) |

### Installation steps

1. Tap the **direct download** link above on your Android phone (or transfer the
   APK to the phone).
2. If prompted, allow **Install unknown apps** for your browser or file manager
   in Android Settings.
3. Open the downloaded `Sapati-Khata.apk` and tap **Install**.
4. Launch **सापटी खाता**, choose your language on the first screen, and start
   recording loans.

> The APK is signed for direct sideloading. It is not published on the Google
> Play Store.

---

## ✨ Features

- **Loans both ways** — money you gave (ऋणी / borrower) and money you took
  (साहु / lender).
- **Bikram Sambat dates** — a built-in BS 1990–2099 calendar picker; the
  Gregorian date can be shown underneath.
- **Simple interest only** — `principal × annual rate × days ÷ 365`, no
  compounding. The default is **24% per year** (Rs 24,000 per Rs 1 lakh).
- **Payments in the right order** — each payment clears interest first, then
  the principal; overpayments become credit.
- **Optional legal cap** — Civil Code §481 mode keeps total interest at or below
  the principal.
- **Quick calculator** — preview interest without saving anything.
- **Sorting and search** — by due date, last change, balance or name.
- **Backup and restore** — copy the JSON backup to the clipboard, paste it
  later, or share it as a file.
- **Share a loan summary** — send a short text summary to the other person.
- **Excel / ODS export** — four sheets: summary, loan ledger, payments and legal
  notes.
- **Three languages** — नेपाली (complete), English and हिन्दी for the main
  screens. The first launch asks which one to use; it can be changed later in
  Settings.
- **Landing page** — a front page with the current balance, this year's
  receiving/paying totals, quick actions and recent loans; the full ledger is
  one tap away in the **सापटी** tab.
- **iPhone-style appearance** — graphite accent (no blue), Inter typeface with
  Devanagari fallback, Cupertino tab bar, iOS switches and segmented controls,
  hairline grouped cards and Cupertino page transitions, in light and dark
  themes (or follow the phone) chosen in Settings.
- **Offline and private** — everything is stored locally on the phone; no
  account, network or analytics.

---

## 📱 App tour

| Tab | What it does |
| --- | --- |
| **गृह (Home)** | Landing page with net balance, this year's totals, quick actions and recent loans. |
| **सापटी (Ledger)** | Full list of loans with search, sorting, status badges and due dates. |
| **निकासी (Export)** | Build and save Excel (`.xlsx`) or LibreOffice (`.ods`) workbooks, or share them. |
| **सेटिङ (Settings)** | Language, appearance, default interest rate, §481 cap, AD date display, backup/restore, owner name. |

Other screens include:

- **First-run language chooser** — नेपाली, English or हिन्दी.
- **New / edit loan form** — party details, direction, principal, rate, BS start
  and due dates, collateral type and note, document number, notes, §481 switch,
  and amount in words.
- **Loan detail** — running balance, interest/principal split, payment history,
  add/edit payments, settle/reopen, share summary, delete.
- **Quick calculator** — preview simple interest for any amount, rate and period
  without saving.
- **About** — legal summary, interest convention, data/privacy notes and app
  information.

---

## 🧮 Interest convention

- Actual days elapsed divided by **365**.
- **No compounding** — unpaid interest is never added to the principal.
- Payments are applied to **interest first, then principal**.
- Overpayments become **credit** on the loan.
- The optional cap follows **§481 of the Muluki Civil Code (2074)**: total
  interest cannot exceed the principal.

See [docs/research.md](docs/research.md) for sources and the reasoning behind
the defaults (24% annual convention, simple vs. compound interest, legal
framework, traditional loan types and tamasuk contents).

> **Disclaimer:** This app is a record-keeping calculator, not legal advice.
> For disputes, registration or formal agreements, consult the relevant law and
> a qualified professional.

---

## 🛠️ Tech stack

- **Framework:** Flutter (Dart SDK `^3.13.1`, Flutter 3.22 or newer)
- **State / persistence:** `ChangeNotifier` + `SharedPreferences` (single JSON
  ledger document)
- **Export:** custom pure-Dart XLSX and ODS writers packaged with `archive`
- **Sharing / files:** `share_plus`, `file_saver`, `path_provider`
- **UI:** Material + Cupertino widgets, bundled **Inter** and **Noto Sans
  Devanagari** fonts (SIL Open Font License)
- **Localization:** Nepali, English and Hindi (`flutter_localizations`)

### Dependencies (`pubspec.yaml`)

| Package | Purpose |
| --- | --- |
| `shared_preferences` | Offline ledger and settings storage |
| `path_provider` | Local file paths |
| `share_plus` | Share backups, loan summaries and exports |
| `file_saver` | Save XLSX/ODS files to the device |
| `archive` | ZIP container for XLSX/ODS workbooks |
| `url_launcher` | Open links on the About screen |
| `cupertino_icons` | iOS-style icons |
| `flutter_localizations` | Nepali/English/Hindi material & Cupertino strings |

---

## 🚀 Getting started

### Prerequisites

- Flutter **3.22+** with Dart **3.13+**
- Android SDK (for Android builds) / Xcode (for iOS builds)

### Run from source

```bash
flutter pub get
flutter run
```

### Analyze

```bash
flutter analyze
```

### Build an APK

```bash
flutter build apk --release
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`.

### Build on a restricted Windows PC

If Windows Application Control blocks Flutter's engine binaries
(`gen_snapshot.exe`, `impellerc.exe`), release and profile builds cannot run on
that PC. In that case either:

- run `powershell -ExecutionPolicy Bypass -File tool/build_apk_debug.ps1`
  to produce an installable debug APK, or
- push a tag like `v1.0.0` and let the **Build release APK** GitHub Actions
  workflow (`.github/workflows/build-release-apk.yml`) build the release APK
  and attach it to the GitHub Release.

### Releases

Pushing a version tag (`v*`) runs the workflow, builds a release APK and uploads
it as `sapati-khata.apk` to the matching GitHub Release. You can also trigger the
workflow manually from the **Actions** tab.

---

## 📂 Project structure

```
lib/
  main.dart                      app entry point, loads the local ledger store
  app.dart                       app shell, theme, first-run gate, bottom tabs
  core/
    app_language.dart            Nepali/English/Hindi switch and translations
    bs_date.dart                 Bikram Sambat conversion and formatting
    bs_data.dart                 BS 1990–2099 month-length table
    nepali_text.dart             digits, lakh/crore grouping, amount in words
  data/
    ledger_store.dart            SharedPreferences persistence, settings, backup
  models/
    loan.dart                    loan, payment, enums and JSON serialization
    loan_calc.dart               simple-interest engine, payment allocation
  export/
    export_model.dart            workbook/sheet model for ledger exports
    xlsx_writer.dart             pure-Dart XLSX writer
    ods_writer.dart              pure-Dart ODS writer
    export_service.dart          file save and share helpers
  screens/
    landing_screen.dart          front page with quick actions and totals
    language_gate_screen.dart    first-run language chooser
    home_screen.dart             loan ledger list, search and sort
    loan_form_screen.dart        new/edit loan form with BS date picker
    loan_detail_screen.dart      loan summary, payments, share and settle
    quick_calculator_screen.dart interest preview calculator
    export_screen.dart           Excel/ODS export preview and save/share
    settings_screen.dart         language, theme, defaults and backup/restore
    about_screen.dart            legal note, privacy and app info
  ui/
    theme.dart                   light/dark iOS-style theme and palette
    widgets.dart                 shared widgets and BS date picker
    localized_text.dart          localized text helper
assets/
  fonts/                         Inter + Noto Sans Devanagari + OFL license
docs/
  research.md                    background research and legal notes
android/ ios/ web/               platform projects
.github/workflows/
  build-release-apk.yml          CI release APK builder
tool/
  build_apk_debug.ps1            debug-build workaround for restricted Windows
```

---

## 💾 Data, backup and privacy

- All records live in a single JSON document under local app storage
  (`SharedPreferences`). Nothing leaves the phone unless you choose to share or
  export it.
- No account, no login, no network sync and no analytics.
- **Settings → Data** lets you share the JSON backup, copy it to the clipboard,
  or restore it by pasting. **Restoring replaces the current ledger**, so take a
  backup first.
- Exported `.xlsx` / `.ods` workbooks include four sheets: **summary**, **loan
  ledger**, **payments** and **legal notes**.

---

## 🤝 Contributing

1. Fork the repository.
2. Create a feature branch (`git checkout -b feature/my-change`).
3. Keep the existing code style and run `flutter analyze`.
4. Open a pull request with a clear description of the change.

Please do not commit secrets, signing keys, `local.properties` or build
artifacts.

---

## 📄 License

Private family project. Not published to pub.dev.

Bundled fonts are licensed under the **SIL Open Font License** — see
[assets/fonts/OFL.txt](assets/fonts/OFL.txt).

---

**Repository:** [HemantaBhattarai5i/Sapati-KhataApp](https://github.com/HemantaBhattarai5i/Sapati-KhataApp)
