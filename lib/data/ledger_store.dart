import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_language.dart';
import '../core/bs_date.dart';
import '../ui/theme.dart';
import '../models/loan.dart';

class AppSettings {
  AppSettings({
    this.ownerName = '',
    this.defaultRate = 24,
    this.defaultCapInterest = false,
    this.includeSettledInExport = true,
    this.showAdDates = true,
    this.language = AppLanguage.nepali,
    this.themeMode = AppThemeMode.system,
  });

  String ownerName;

  /// Annual simple interest percentage. 24 means Rs 24,000 per lakh per year.
  double defaultRate;
  bool defaultCapInterest;
  bool includeSettledInExport;

  /// Show the Gregorian date under the Bikram Sambat date.
  bool showAdDates;

  /// Interface language: Nepali, English or Hindi.
  AppLanguage language;
  AppThemeMode themeMode;

  AppSettings copyWith({
    String? ownerName,
    double? defaultRate,
    bool? defaultCapInterest,
    bool? includeSettledInExport,
    bool? showAdDates,
    AppLanguage? language,
    AppThemeMode? themeMode,
  }) {
    return AppSettings(
      ownerName: ownerName ?? this.ownerName,
      defaultRate: defaultRate ?? this.defaultRate,
      defaultCapInterest: defaultCapInterest ?? this.defaultCapInterest,
      includeSettledInExport:
          includeSettledInExport ?? this.includeSettledInExport,
      showAdDates: showAdDates ?? this.showAdDates,
      language: language ?? this.language,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  Map<String, dynamic> toJson() => {
    'ownerName': ownerName,
    'defaultRate': defaultRate,
    'defaultCapInterest': defaultCapInterest,
    'includeSettledInExport': includeSettledInExport,
    'showAdDates': showAdDates,
    'language': language.code,
    'themeMode': themeMode.code,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      ownerName: json['ownerName'] as String? ?? '',
      defaultRate: (json['defaultRate'] as num?)?.toDouble() ?? 24,
      defaultCapInterest: json['defaultCapInterest'] as bool? ?? false,
      includeSettledInExport:
          json['includeSettledInExport'] as bool? ?? true,
      showAdDates: json['showAdDates'] as bool? ?? true,
      language: AppLanguage.fromCode(json['language'] as String?),
      themeMode: appThemeModeFromCode(json['themeMode'] as String?),
    );
  }
}

/// Local, offline-first storage for the ledger.
///
/// The whole ledger is small enough to keep as one JSON document in
/// SharedPreferences. It works on Android, iOS and the web preview without a
/// database dependency, and the same JSON can be exported as a backup.
class LedgerStore extends ChangeNotifier {
  static const String _loansKey = 'sapati_khata.loans.v1';
  static const String _settingsKey = 'sapati_khata.settings.v1';
  static const String _languageOnboardedKey =
      'sapati_khata.language.onboarded.v1';

  final List<Loan> _loans = [];
  AppSettings settings = AppSettings();
  bool loaded = false;

  /// False until the user picks a language on the first-run welcome screen.
  bool languageOnboarded = false;

  List<Loan> get loans => List.unmodifiable(_loans);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawLoans = prefs.getString(_loansKey);
      if (rawLoans != null && rawLoans.isNotEmpty) {
        final decoded = jsonDecode(rawLoans);
        if (decoded is List) {
          _loans
            ..clear()
            ..addAll(
              decoded
                  .whereType<Map<String, dynamic>>()
                  .map(Loan.fromJson),
            );
        }
      }
      final rawSettings = prefs.getString(_settingsKey);
      if (rawSettings != null && rawSettings.isNotEmpty) {
        final decoded = jsonDecode(rawSettings);
        if (decoded is Map<String, dynamic>) {
          settings = AppSettings.fromJson(decoded);
        }
      }
      languageOnboarded = prefs.getBool(_languageOnboardedKey) ?? false;
      setActiveLanguage(settings.language);
    } catch (error, stack) {
      debugPrint('Could not load ledger: $error\n$stack');
    } finally {
      loaded = true;
      notifyListeners();
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _loansKey,
        jsonEncode(_loans.map((loan) => loan.toJson()).toList()),
      );
      await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
    } catch (error, stack) {
      debugPrint('Could not save ledger: $error\n$stack');
    }
  }

  Loan? byId(String id) {
    for (final loan in _loans) {
      if (loan.id == id) return loan;
    }
    return null;
  }

  Future<void> upsertLoan(Loan loan) async {
    final index = _loans.indexWhere((item) => item.id == loan.id);
    if (index == -1) {
      _loans.add(loan);
    } else {
      _loans[index] = loan;
    }
    notifyListeners();
    await _persist();
  }

  Future<void> deleteLoan(String id) async {
    _loans.removeWhere((loan) => loan.id == id);
    notifyListeners();
    await _persist();
  }

  Future<void> addPayment(String loanId, Payment payment) async {
    final loan = byId(loanId);
    if (loan == null) return;
    final updated = loan.copyWith(
      payments: [...loan.payments, payment],
      settled: false,
    );
    await upsertLoan(updated);
  }

  Future<void> deletePayment(String loanId, String paymentId) async {
    final loan = byId(loanId);
    if (loan == null) return;
    final updated = loan.copyWith(
      payments: loan.payments
          .where((payment) => payment.id != paymentId)
          .toList(),
    );
    await upsertLoan(updated);
  }

  Future<void> setSettled(String loanId, bool settled) async {
    final loan = byId(loanId);
    if (loan == null) return;
    await upsertLoan(loan.copyWith(settled: settled));
  }

  /// Called by the first-run language chooser. Remembers the choice and lets
  /// the app replace the welcome screen with the normal home screen.
  Future<void> completeLanguageOnboarding(AppLanguage language) async {
    settings = settings.copyWith(language: language);
    languageOnboarded = true;
    setActiveLanguage(language);
    notifyListeners();
    await _persist();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_languageOnboardedKey, true);
  }

  Future<void> updateSettings(AppSettings newSettings) async {
    settings = newSettings;
    setActiveLanguage(newSettings.language);
    notifyListeners();
    await _persist();
  }

  Future<void> clearAll() async {
    _loans.clear();
    notifyListeners();
    await _persist();
  }

  Future<void> replaceAll(List<Loan> loans) async {
    _loans
      ..clear()
      ..addAll(loans);
    notifyListeners();
    await _persist();
  }

  /// The same JSON document used by the backup share button.
  String backupJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'sapati_khata',
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': settings.toJson(),
      'loans': _loans.map((loan) => loan.toJson()).toList(),
    });
  }

  /// Restores a backup pasted by the user. Throws [FormatException] when the
  /// text is not a Sapati Khata backup, so the caller can show a clear message.
  Future<int> restoreBackupJson(String raw) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup must be a JSON object.');
    }
    if (decoded['app'] != null && decoded['app'] != 'sapati_khata') {
      throw const FormatException('This is not a Sapati Khata backup.');
    }
    final rawLoans = decoded['loans'];
    if (rawLoans is! List) {
      throw const FormatException('Backup has no loan list.');
    }
    final restored = rawLoans
        .whereType<Map<String, dynamic>>()
        .map(Loan.fromJson)
        .toList();
    final rawSettings = decoded['settings'];
    _loans
      ..clear()
      ..addAll(restored);
    if (rawSettings is Map<String, dynamic>) {
      settings = AppSettings.fromJson(rawSettings);
      setActiveLanguage(settings.language);
    }
    notifyListeners();
    await _persist();
    return restored.length;
  }

  /// Three realistic entries so a first-time user can see how the ledger works.
  Future<void> loadSampleData() async {
    final now = dateOnly(DateTime.now());
    final samples = <Loan>[
      Loan(
        id: 'sample-1',
        partyName: 'कमला दिदी',
        partyPhone: '9841000001',
        direction: LoanDirection.given,
        principal: 100000,
        annualRate: 24,
        startDate: DateTime(now.year, now.month - 8, 12),
        dueDate: DateTime(now.year, now.month + 4, 12),
        collateral: CollateralType.land,
        collateralNote: 'कित्ता नं. १२३, जग्गा धितो',
        documentNo: 'तमसुक ०१',
        notes: 'वार्षिक २४% साधारण ब्याज।',
        payments: [
          Payment(
            id: 'sample-p1',
            date: DateTime(now.year, now.month - 2, 5),
            amount: 20000,
            note: 'ब्याज तिरेको',
          ),
        ],
      ),
      Loan(
        id: 'sample-2',
        partyName: 'बुबा (साहु)',
        partyPhone: '9851000002',
        direction: LoanDirection.taken,
        principal: 50000,
        annualRate: 18,
        startDate: DateTime(now.year, now.month - 14, 20),
        dueDate: DateTime(now.year, now.month - 2, 20),
        collateral: CollateralType.gold,
        collateralNote: 'सुनको सिक्री धितो',
        notes: 'गाई किन्न लिएको सापटी।',
      ),
      Loan(
        id: 'sample-3',
        partyName: 'राम बहादुर',
        partyPhone: '9861000003',
        direction: LoanDirection.given,
        principal: 25000,
        annualRate: 24,
        startDate: DateTime(now.year, now.month - 3, 1),
        dueDate: DateTime(now.year, now.month + 9, 1),
        collateral: CollateralType.guarantee,
        collateralNote: 'वडा अध्यक्ष जमानी',
        notes: '',
      ),
    ];
    await replaceAll(samples);
  }
}

/// Gives every screen access to the single ledger store.
class LedgerScope extends InheritedNotifier<LedgerStore> {
  const LedgerScope({
    super.key,
    required LedgerStore store,
    required super.child,
  }) : super(notifier: store);

  static LedgerStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<LedgerScope>();
    assert(scope != null, 'LedgerScope is missing above this widget.');
    return scope!.notifier!;
  }
}
