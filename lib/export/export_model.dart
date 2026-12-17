import '../core/app_language.dart';
import '../core/bs_date.dart';
import '../core/nepali_text.dart';
import '../data/ledger_store.dart';
import '../models/loan.dart';
import '../models/loan_calc.dart';

/// Translates a short export label for the active language.
String _t(String nepali) => AppStrings.translate(nepali);

enum CellStyle {
  normal,
  title,
  subtitle,
  header,
  money,
  percent,
  center,
  totalLabel,
  totalMoney,
  wrap,
  note,
  danger,
  label,
}

/// Identifies each sheet so the writers do not have to compare translated
/// sheet names (which change with the interface language).
enum ExportSheetKind { summary, ledger, payments, legal }

class ExportCell {
  const ExportCell(this.value, [this.style = CellStyle.normal]);

  final Object? value; // String or num
  final CellStyle style;

  bool get isNumber => value is num;
  bool get isEmpty => value == null || value.toString().isEmpty;

  String get text => value?.toString() ?? '';
}

class CellMerge {
  const CellMerge({
    required this.row,
    required this.column,
    this.rowSpan = 1,
    this.columnSpan = 2,
  });

  /// Zero-based row and column.
  final int row;
  final int column;
  final int rowSpan;
  final int columnSpan;
}

class ExportSheet {
  ExportSheet({
    required this.name,
    required this.widths,
    required this.rows,
    this.merges = const [],
    this.freezeRows = 0,
    this.headerRow = 0,
    this.autoFilter = false,
    this.rowHeights = const {},
    this.kind = ExportSheetKind.summary,
  });

  final String name;
  final List<double> widths;
  final List<List<ExportCell>> rows;
  final List<CellMerge> merges;
  final int freezeRows;
  final int headerRow;
  final bool autoFilter;
  final Map<int, double> rowHeights;
  final ExportSheetKind kind;

  int get columnCount {
    var count = widths.length;
    for (final row in rows) {
      if (row.length > count) count = row.length;
    }
    return count;
  }

  int get rowCount => rows.length;
}

class ExportBook {
  ExportBook({
    required this.fileBaseName,
    required this.sheets,
    required this.title,
    required this.createdAt,
  });

  final String fileBaseName;
  final List<ExportSheet> sheets;
  final String title;
  final DateTime createdAt;
}

ExportBook buildExportBook({
  required List<Loan> loans,
  required AppSettings settings,
  DateTime? asOf,
}) {
  final now = asOf ?? DateTime.now();
  final bsNow = BsDate.tryFromDateTime(now);
  final bsToday = bsNow?.format(withWeekday: true) ?? formatAd(now);
  final summary = summarizeLedger(loans, asOf: now);

  final snapshots = <String, LoanSnapshot>{
    for (final loan in loans) loan.id: calculateLoan(loan, asOf: now),
  };

  final sortedLoans = [...loans]..sort((a, b) {
    final sa = snapshots[a.id]!;
    final sb = snapshots[b.id]!;
    final rankA = _statusRank(sa.status);
    final rankB = _statusRank(sb.status);
    if (rankA != rankB) return rankA.compareTo(rankB);
    return b.updatedAt.compareTo(a.updatedAt);
  });

  final summaryRows = <List<ExportCell>>[
    [ExportCell(_t('सापटी खाता'), CellStyle.title)],
    [
      ExportCell(
        _t('गाउँले लेनदेनको डिजिटल बही · नेपाली साधारण ब्याज'),
        CellStyle.subtitle,
      ),
    ],
    [
      ExportCell(
        '${AppStrings.tr('तयार पारिएको', 'Prepared')}: '
        '$bsToday  (${formatAd(now)})',
        CellStyle.subtitle,
      ),
    ],
    [const ExportCell('')],
    [ExportCell(_t('सारांश'), CellStyle.header)],
    [
      ExportCell(_t('विवरण'), CellStyle.label),
      ExportCell(_t('रकम / संख्या'), CellStyle.label),
    ],
    [
      ExportCell(_t('जम्मा प्रविष्टि')),
      ExportCell(loans.length, CellStyle.center),
    ],
    [
      ExportCell(_t('मैले दिएको साँवा (बाँकी)')),
      ExportCell(summary.givenPrincipal, CellStyle.money),
    ],
    [
      ExportCell(_t('मैले लिएको साँवा (बाँकी)')),
      ExportCell(summary.takenPrincipal, CellStyle.money),
    ],
    [
      ExportCell(_t('लिन बाँकी (साँवा + ब्याज)')),
      ExportCell(summary.givenDue, CellStyle.money),
    ],
    [
      ExportCell(_t('तिर्न बाँकी (साँवा + ब्याज)')),
      ExportCell(summary.takenDue, CellStyle.money),
    ],
    [
      ExportCell(_t('जम्मा ब्याज (अहिलेसम्म)')),
      ExportCell(
        snapshots.values.fold<double>(0, (sum, s) => sum + s.interestCharged),
        CellStyle.money,
      ),
    ],
    [
      ExportCell(_t('ब्याज बाँकी')),
      ExportCell(summary.interestDue, CellStyle.money),
    ],
    [
      ExportCell(_t('म्याद नाघेका')),
      ExportCell(summary.overdueCount, CellStyle.center),
    ],
    [
      ExportCell(_t('चालु')),
      ExportCell(summary.activeCount, CellStyle.center),
    ],
    [
      ExportCell(_t('चुक्ता')),
      ExportCell(summary.settledCount, CellStyle.center),
    ],
    [const ExportCell('')],
    [ExportCell(_t('गणना विधि'), CellStyle.header)],
    [
      ExportCell(
        AppStrings.tr(
          'ब्याज = साँवा × वार्षिक दर × दिन ÷ ३६५। चक्रवृद्धि ब्याज लगाइएको छैन। '
              'तिरेको रकम पहिले ब्याजमा, त्यसपछि साँवामा जम्मा हुन्छ।',
          'Interest = principal × annual rate × days ÷ 365. '
              'No compound interest is used. Payments clear interest first, '
              'then the principal.',
          'ब्याज = मूलधन × वार्षिक दर × दिन ÷ 365। चक्रवृद्धि ब्याज नहीं लगाया '
              'गया है। भुगतान पहले ब्याज में, फिर मूलधन में जाता है।',
        ),
        CellStyle.wrap,
      ),
    ],
    [
      ExportCell(
        AppStrings.tr(
          'सबै रकम नेपाली रुपैयाँ (रु) मा। मितिहरू वि.सं. र ई.सं. दुवैमा दिइएका छन्।',
          'All amounts are in Nepali rupees (Rs). Dates are given in both '
              'Bikram Sambat and AD.',
          'सभी राशियाँ नेपाली रुपये (रु) में हैं। तिथियाँ वि.सं. और ई.सं. दोनों '
              'में दी गई हैं।',
        ),
        CellStyle.note,
      ),
    ],
  ];

  final summarySheet = ExportSheet(
    name: _t('सारांश'),
    kind: ExportSheetKind.summary,
    widths: const [46, 28],
    rows: summaryRows,
    merges: const [
      CellMerge(row: 0, column: 0, columnSpan: 2),
      CellMerge(row: 1, column: 0, columnSpan: 2),
      CellMerge(row: 2, column: 0, columnSpan: 2),
      CellMerge(row: 4, column: 0, columnSpan: 2),
      CellMerge(row: 17, column: 0, columnSpan: 2),
      CellMerge(row: 18, column: 0, columnSpan: 2),
      CellMerge(row: 19, column: 0, columnSpan: 2),
    ],
    rowHeights: const {0: 34, 1: 20, 2: 20, 4: 24, 17: 24, 18: 46, 19: 32},
  );

  final loanRows = <List<ExportCell>>[
    [ExportCell(_t('ऋण खाता — सापटी विवरण'), CellStyle.title)],
    [
      ExportCell(
        AppStrings.tr(
          'सबै रकम रु (नेपाली रुपैयाँ) मा · साधारण ब्याज, वर्ष ३६५ दिन',
          'All amounts in Rs (Nepali rupees) · simple interest, 365-day year',
          'सभी राशियाँ रु (नेपाली रुपये) में · साधारण ब्याज, वर्ष 365 दिन',
        ),
        CellStyle.subtitle,
      ),
    ],
    [const ExportCell('')],
    [
      for (final heading in [
        _t('क्र.सं.'),
        _t('नाम'),
        _t('फोन'),
        _t('प्रकार'),
        _t('साँवा (रु)'),
        _t('दर %'),
        _t('सुरु (वि.सं.)'),
        _t('सुरु (AD)'),
        _t('म्याद (वि.सं.)'),
        _t('म्याद (AD)'),
        _t('दिन'),
        _t('ब्याज (रु)'),
        _t('तिरेको (रु)'),
        _t('बाँकी (रु)'),
        _t('स्थिति'),
        _t('धितो'),
        _t('तमसुक नं.'),
        _t('कैफियत'),
      ])
        ExportCell(heading, CellStyle.header),
    ],
  ];

  var index = 0;
  var totalPrincipal = 0.0;
  var totalInterest = 0.0;
  var totalPaid = 0.0;
  var totalDue = 0.0;

  for (final loan in sortedLoans) {
    index++;
    final snapshot = snapshots[loan.id]!;
    totalPrincipal += loan.principal;
    totalInterest += snapshot.interestCharged;
    totalPaid += loan.totalPaid;
    totalDue += snapshot.totalDue;
    final collateralText = loan.collateral == CollateralType.none
        ? '—'
        : [
            loan.collateral.label,
            if (loan.collateralNote.trim().isNotEmpty) loan.collateralNote.trim(),
          ].join(': ');
    loanRows.add([
      ExportCell(index, CellStyle.center),
      ExportCell(loan.partyName, CellStyle.normal),
      ExportCell(loan.partyPhone.isEmpty ? '—' : loan.partyPhone),
      ExportCell(loan.direction.exportLabel, CellStyle.center),
      ExportCell(loan.principal, CellStyle.money),
      ExportCell(loan.annualRate, CellStyle.percent),
      ExportCell(
        BsDate.tryFromDateTime(loan.startDate)?.format() ??
            formatAd(loan.startDate),
        CellStyle.center,
      ),
      ExportCell(formatAd(loan.startDate), CellStyle.center),
      ExportCell(
        loan.dueDate == null
            ? '—'
            : (BsDate.tryFromDateTime(loan.dueDate!)?.format() ??
                  formatAd(loan.dueDate!)),
        CellStyle.center,
      ),
      ExportCell(
        loan.dueDate == null ? '—' : formatAd(loan.dueDate!),
        CellStyle.center,
      ),
      ExportCell(snapshot.daysElapsed, CellStyle.center),
      ExportCell(snapshot.interestCharged, CellStyle.money),
      ExportCell(loan.totalPaid, CellStyle.money),
      ExportCell(snapshot.totalDue, CellStyle.money),
      ExportCell(snapshot.status.label, CellStyle.center),
      ExportCell(collateralText, CellStyle.wrap),
      ExportCell(loan.documentNo.isEmpty ? '—' : loan.documentNo),
      ExportCell(loan.notes.isEmpty ? '—' : loan.notes, CellStyle.wrap),
    ]);
  }

  loanRows.add([
    ExportCell(_t('जम्मा'), CellStyle.totalLabel),
    const ExportCell('', CellStyle.totalLabel),
    const ExportCell('', CellStyle.totalLabel),
    const ExportCell('', CellStyle.totalLabel),
    ExportCell(totalPrincipal, CellStyle.totalMoney),
    const ExportCell('', CellStyle.totalLabel),
    const ExportCell('', CellStyle.totalLabel),
    const ExportCell('', CellStyle.totalLabel),
    const ExportCell('', CellStyle.totalLabel),
    const ExportCell('', CellStyle.totalLabel),
    const ExportCell('', CellStyle.totalLabel),
    ExportCell(totalInterest, CellStyle.totalMoney),
    ExportCell(totalPaid, CellStyle.totalMoney),
    ExportCell(totalDue, CellStyle.totalMoney),
    const ExportCell('', CellStyle.totalLabel),
    const ExportCell('', CellStyle.totalLabel),
    const ExportCell('', CellStyle.totalLabel),
    const ExportCell('', CellStyle.totalLabel),
  ]);

  final loanSheet = ExportSheet(
    name: _t('ऋण खाता'),
    kind: ExportSheetKind.ledger,
    widths: const [
      6,
      22,
      14,
      9,
      13,
      8,
      16,
      12,
      16,
      12,
      7,
      13,
      13,
      13,
      13,
      22,
      13,
      34,
    ],
    rows: loanRows,
    merges: const [
      CellMerge(row: 0, column: 0, columnSpan: 18),
      CellMerge(row: 1, column: 0, columnSpan: 18),
    ],
    freezeRows: 4,
    headerRow: 3,
    autoFilter: true,
    rowHeights: const {0: 32, 1: 20, 3: 40},
  );

  final paymentRows = <List<ExportCell>>[
    [ExportCell(_t('तिरेको रकमको विवरण'), CellStyle.title)],
    [
      ExportCell(
        AppStrings.tr(
          'प्रत्येक भुक्तानी पहिले ब्याजमा, त्यसपछि साँवामा जम्मा गरिएको छ।',
          'Each payment is applied to interest first, then to the principal.',
          'हर भुगतान पहले ब्याज में, फिर मूलधन में जमा किया गया है।',
        ),
        CellStyle.subtitle,
      ),
    ],
    [const ExportCell('')],
    [
      for (final heading in [
        _t('क्र.सं.'),
        _t('नाम'),
        _t('प्रकार'),
        _t('मिति (वि.सं.)'),
        _t('मिति (AD)'),
        _t('रकम (रु)'),
        _t('कैफियत'),
      ])
        ExportCell(heading, CellStyle.header),
    ],
  ];

  final paymentRowsData = <(Payment, Loan)>[];
  for (final loan in loans) {
    for (final payment in loan.payments) {
      paymentRowsData.add((payment, loan));
    }
  }
  paymentRowsData.sort((a, b) => b.$1.date.compareTo(a.$1.date));

  var paymentIndex = 0;
  var paymentTotal = 0.0;
  for (final entry in paymentRowsData) {
    paymentIndex++;
    paymentTotal += entry.$1.amount;
    paymentRows.add([
      ExportCell(paymentIndex, CellStyle.center),
      ExportCell(entry.$2.partyName),
      ExportCell(entry.$2.direction.exportLabel, CellStyle.center),
      ExportCell(
        BsDate.tryFromDateTime(entry.$1.date)?.format() ??
            formatAd(entry.$1.date),
        CellStyle.center,
      ),
      ExportCell(formatAd(entry.$1.date), CellStyle.center),
      ExportCell(entry.$1.amount, CellStyle.money),
      ExportCell(entry.$1.note.isEmpty ? '—' : entry.$1.note, CellStyle.wrap),
    ]);
  }

  paymentRows.add([
    ExportCell(_t('जम्मा'), CellStyle.totalLabel),
    const ExportCell('', CellStyle.totalLabel),
    const ExportCell('', CellStyle.totalLabel),
    const ExportCell('', CellStyle.totalLabel),
    const ExportCell('', CellStyle.totalLabel),
    ExportCell(paymentTotal, CellStyle.totalMoney),
    const ExportCell('', CellStyle.totalLabel),
  ]);

  final paymentSheet = ExportSheet(
    name: _t('तिरेको'),
    kind: ExportSheetKind.payments,
    widths: const [6, 22, 9, 18, 12, 14, 40],
    rows: paymentRows,
    merges: const [
      CellMerge(row: 0, column: 0, columnSpan: 7),
      CellMerge(row: 1, column: 0, columnSpan: 7),
    ],
    freezeRows: 4,
    headerRow: 3,
    autoFilter: true,
    rowHeights: const {0: 32, 1: 20, 3: 36},
  );

  final legalRows = <List<ExportCell>>[
    [ExportCell(_t('कानुनी टिपोट र स्रोत'), CellStyle.title)],
    [
      const ExportCell(
        'यो जानकारी सामान्य जानकारीका लागि मात्र हो; कानुनी सल्लाह होइन।',
        CellStyle.subtitle,
      ),
    ],
    [const ExportCell('')],
    [ExportCell(_t('मुलुकी देवानी संहिता, २०७४'), CellStyle.header)],
    [
      const ExportCell(
        'दफा ४७४–४९२ ले तमसुक (ऋण कागज) र ऋणको व्यवस्था गर्छ। दफा ४७८ अनुसार '
        'पक्षहरूले ब्याजदर तोक्न सक्छन्। दफा ४८१ ले जम्मा ब्याज साँवाभन्दा बढी '
        'हुन नदिने व्यवस्था गर्छ। व्यक्तिगत/उपभोक्ता ऋणमा चक्रवृद्धि ब्याज '
        'सामान्यतया निषेध छ।',
        CellStyle.wrap,
      ),
    ],
    [
      const ExportCell(
        'तमसुकमा ऋणी र साहुको नाम, ठेगाना, साँवा अंक र अक्षरमा, ब्याजदर, फिर्ता '
        'मिति, धितो, साक्षी र हस्ताक्षर/औंठाछाप राख्नुपर्छ। वडा कार्यालयमा '
        'प्रमाणीकरण गर्नु राम्रो हुन्छ।',
        CellStyle.wrap,
      ),
    ],
    [const ExportCell('मनी लेनदेन ऐन, २०२५ (१९७८)', CellStyle.header)],
    [
      const ExportCell(
        'नाफाका लागि ऋण दिने व्यक्ति स्थानीय तह (वडा/नगरपालिका) मा दर्ता हुनुपर्छ। '
        'दर्ता नगरी उच्च ब्याज लिनु गैरकानुनी मिटर ब्याज मानिन्छ।',
        CellStyle.wrap,
      ),
    ],
    [const ExportCell('मिटर ब्याजको जोखिम', CellStyle.header)],
    [
      const ExportCell(
        'मासिक ३–१०% ब्याज, ब्याजमा ब्याज (चक्रवृद्धि), जग्गा/घरको कागज राखी '
        'दबाब दिने, र लिखित कागज नराख्ने अभ्यास मिटर ब्याजका मुख्य लक्षण हुन्। '
        'यी अभ्यासबाट बच्नुहोस् र हरेक भुक्तानीको रसिद राख्नुहोस्।',
        CellStyle.wrap,
      ),
    ],
    [ExportCell(_t('स्रोतहरू'), CellStyle.header)],
    [
      const ExportCell(
        'Nepal Law Commission — मुलुकी देवानी संहिता, २०७४ (lawcommission.gov.np)\n'
        'Common Law Chambers — Money Lending and Interest Rate Law in Nepal\n'
        'Mijar Law Associates — Tamasuk and Loan Agreement Rules\n'
        'Alpine Law Associates — Borrowing and Lending Law in Nepal\n'
        'Nepal Rastra Bank — nrb.org.np',
        CellStyle.note,
      ),
    ],
    [const ExportCell('')],
    [
      const ExportCell(
        'यो एपले साधारण ब्याज (actual/365) मात्र गणना गर्छ। ब्याज साँवामा '
        'जोडेर चक्रवृद्धि गर्दैन। कानुनी विवादमा स्थानीय कानुनज्ञसँग सल्लाह लिनुहोस्।',
        CellStyle.danger,
      ),
    ],
  ];

  final legalSheet = ExportSheet(
    name: _t('कानुनी टिपोट'),
    kind: ExportSheetKind.legal,
    widths: const [18, 18, 18, 18],
    rows: legalRows,
    merges: const [
      CellMerge(row: 0, column: 0, columnSpan: 4),
      CellMerge(row: 1, column: 0, columnSpan: 4),
      CellMerge(row: 3, column: 0, columnSpan: 4),
      CellMerge(row: 4, column: 0, columnSpan: 4),
      CellMerge(row: 5, column: 0, columnSpan: 4),
      CellMerge(row: 6, column: 0, columnSpan: 4),
      CellMerge(row: 7, column: 0, columnSpan: 4),
      CellMerge(row: 8, column: 0, columnSpan: 4),
      CellMerge(row: 9, column: 0, columnSpan: 4),
      CellMerge(row: 10, column: 0, columnSpan: 4),
      CellMerge(row: 11, column: 0, columnSpan: 4),
      CellMerge(row: 12, column: 0, columnSpan: 4),
      CellMerge(row: 13, column: 0, columnSpan: 4),
    ],
    rowHeights: const {
      0: 32,
      3: 26,
      4: 78,
      5: 62,
      6: 26,
      7: 48,
      8: 26,
      9: 62,
      10: 26,
      11: 76,
      12: 40,
      13: 44,
    },
  );

  final fileDate = bsNow?.iso ?? formatAd(now);
  return ExportBook(
    fileBaseName: 'Sapati-Khata-$fileDate',
    sheets: [summarySheet, loanSheet, paymentSheet, legalSheet],
    title: AppStrings.tr(
      'सापटी खाता — ${settings.ownerName.isEmpty ? 'लेनदेन विवरण' : settings.ownerName}',
      'Sapati Khata — ${settings.ownerName.isEmpty ? 'Loan ledger' : settings.ownerName}',
      'सापटी खाता — ${settings.ownerName.isEmpty ? 'लेनदेन विवरण' : settings.ownerName}',
    ),
    createdAt: now,
  );
}

int _statusRank(LoanStatus status) => switch (status) {
  LoanStatus.overdue => 0,
  LoanStatus.active => 1,
  LoanStatus.settled => 2,
};

/// A single text line used by both exporters for the legal/summary sheets.
String exportSubtitle(DateTime now) =>
    'तयार पारिएको: ${formatBs(now)} (${formatAd(now)})';

/// Nepali money text without the currency symbol, for spreadsheet cells.
String cellMoney(num value) => formatMoney(value, symbol: false);

/// Nepali percent text, for spreadsheet cells.
String cellPercent(num value) => formatPercent(value, nepali: true);
