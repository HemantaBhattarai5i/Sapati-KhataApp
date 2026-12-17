import '../core/app_language.dart';
import '../core/bs_date.dart';

/// Whether the ledger owner gave the money or received it.
enum LoanDirection { given, taken }

extension LoanDirectionX on LoanDirection {
  String get label => AppStrings.translate(switch (this) {
    LoanDirection.given => 'मैले सापटी दिएको',
    LoanDirection.taken => 'मैले सापटी लिएको',
  });

  String get shortLabel => AppStrings.translate(switch (this) {
    LoanDirection.given => 'दिएको',
    LoanDirection.taken => 'लिएको',
  });

  /// What the other person is called in this direction.
  String get counterpartyRole => AppStrings.translate(switch (this) {
    LoanDirection.given => 'ऋणी',
    LoanDirection.taken => 'साहु',
  });

  /// The column heading used in exports.
  String get exportLabel => AppStrings.translate(switch (this) {
    LoanDirection.given => 'दिएको',
    LoanDirection.taken => 'लिएको',
  });
}

enum CollateralType { none, land, house, gold, cheque, guarantee, other }

extension CollateralTypeX on CollateralType {
  String get label => AppStrings.translate(switch (this) {
    CollateralType.none => 'धितो छैन',
    CollateralType.land => 'जग्गा धितो',
    CollateralType.house => 'घर धितो',
    CollateralType.gold => 'सुन धितो',
    CollateralType.cheque => 'चेक',
    CollateralType.guarantee => 'जमानी',
    CollateralType.other => 'अन्य',
  });

  String get storageName => name;

  static CollateralType fromStorage(String? value) {
    return CollateralType.values.firstWhere(
      (type) => type.name == value,
      orElse: () => CollateralType.none,
    );
  }
}

enum LoanStatus { active, overdue, settled }

extension LoanStatusX on LoanStatus {
  String get label => AppStrings.translate(switch (this) {
    LoanStatus.active => 'चालु',
    LoanStatus.overdue => 'म्याद नाघेको',
    LoanStatus.settled => 'चुक्ता',
  });
}

class Payment {
  Payment({
    required this.id,
    required this.date,
    required this.amount,
    this.note = '',
  });

  final String id;
  final DateTime date;
  final double amount;
  final String note;

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': formatAd(date),
    'amount': amount,
    'note': note,
  };

  factory Payment.fromJson(Map<String, dynamic> json) {
    return Payment(
      id: json['id'] as String? ?? newId(),
      date: dateOnly(
        DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      ),
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      note: json['note'] as String? ?? '',
    );
  }

  Payment copyWith({DateTime? date, double? amount, String? note}) {
    return Payment(
      id: id,
      date: date ?? this.date,
      amount: amount ?? this.amount,
      note: note ?? this.note,
    );
  }
}

class Loan {
  Loan({
    required this.id,
    required this.partyName,
    this.partyPhone = '',
    this.direction = LoanDirection.given,
    required this.principal,
    this.annualRate = 24,
    required this.startDate,
    this.dueDate,
    this.collateral = CollateralType.none,
    this.collateralNote = '',
    this.documentNo = '',
    this.notes = '',
    this.settled = false,
    this.capInterestAtPrincipal = false,
    List<Payment>? payments,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : payments = payments ?? [],
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  final String id;
  final String partyName;
  final String partyPhone;
  final LoanDirection direction;
  final double principal;
  final double annualRate;
  final DateTime startDate;
  final DateTime? dueDate;
  final CollateralType collateral;
  final String collateralNote;
  final String documentNo;
  final String notes;
  final bool settled;
  final bool capInterestAtPrincipal;
  final List<Payment> payments;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get totalPaid =>
      payments.fold(0, (sum, payment) => sum + payment.amount);

  Loan copyWith({
    String? partyName,
    String? partyPhone,
    LoanDirection? direction,
    double? principal,
    double? annualRate,
    DateTime? startDate,
    DateTime? dueDate,
    bool clearDueDate = false,
    CollateralType? collateral,
    String? collateralNote,
    String? documentNo,
    String? notes,
    bool? settled,
    bool? capInterestAtPrincipal,
    List<Payment>? payments,
    DateTime? updatedAt,
  }) {
    return Loan(
      id: id,
      partyName: partyName ?? this.partyName,
      partyPhone: partyPhone ?? this.partyPhone,
      direction: direction ?? this.direction,
      principal: principal ?? this.principal,
      annualRate: annualRate ?? this.annualRate,
      startDate: startDate ?? this.startDate,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      collateral: collateral ?? this.collateral,
      collateralNote: collateralNote ?? this.collateralNote,
      documentNo: documentNo ?? this.documentNo,
      notes: notes ?? this.notes,
      settled: settled ?? this.settled,
      capInterestAtPrincipal:
          capInterestAtPrincipal ?? this.capInterestAtPrincipal,
      payments: payments ?? this.payments,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'partyName': partyName,
    'partyPhone': partyPhone,
    'direction': direction.name,
    'principal': principal,
    'annualRate': annualRate,
    'startDate': formatAd(startDate),
    'dueDate': dueDate == null ? null : formatAd(dueDate!),
    'collateral': collateral.name,
    'collateralNote': collateralNote,
    'documentNo': documentNo,
    'notes': notes,
    'settled': settled,
    'capInterestAtPrincipal': capInterestAtPrincipal,
    'payments': payments.map((payment) => payment.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Loan.fromJson(Map<String, dynamic> json) {
    final direction = LoanDirection.values.firstWhere(
      (value) => value.name == json['direction'],
      orElse: () => LoanDirection.given,
    );
    return Loan(
      id: json['id'] as String? ?? newId(),
      partyName: json['partyName'] as String? ?? '',
      partyPhone: json['partyPhone'] as String? ?? '',
      direction: direction,
      principal: (json['principal'] as num?)?.toDouble() ?? 0,
      annualRate: (json['annualRate'] as num?)?.toDouble() ?? 24,
      startDate: dateOnly(
        DateTime.tryParse(json['startDate'] as String? ?? '') ?? DateTime.now(),
      ),
      dueDate: json['dueDate'] == null
          ? null
          : dateOnly(
              DateTime.tryParse(json['dueDate'] as String) ?? DateTime.now(),
            ),
      collateral: CollateralTypeX.fromStorage(json['collateral'] as String?),
      collateralNote: json['collateralNote'] as String? ?? '',
      documentNo: json['documentNo'] as String? ?? '',
      notes: json['notes'] as String? ?? '',
      settled: json['settled'] as bool? ?? false,
      capInterestAtPrincipal:
          json['capInterestAtPrincipal'] as bool? ?? false,
      payments: (json['payments'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(Payment.fromJson)
          .toList(),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

int _idCounter = 0;

/// A short, sortable id. No external dependency is needed for a local ledger.
String newId() {
  _idCounter = (_idCounter + 1) % 100000;
  return '${DateTime.now().microsecondsSinceEpoch}-$_idCounter';
}
