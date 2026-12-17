import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_language.dart';
import '../core/bs_date.dart';
import '../core/nepali_text.dart';
import '../data/ledger_store.dart';
import '../models/loan.dart';
import '../models/loan_calc.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'loan_form_screen.dart';

String _dateValue(DateTime date, bool showAd) {
  return showAd
      ? '${formatBs(date)}\n${formatAd(date)}'
      : formatBs(date);
}

class LoanDetailScreen extends StatelessWidget {
  const LoanDetailScreen({super.key, required this.loanId});

  final String loanId;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final loan = store.byId(loanId);
    if (loan == null) {
      return Scaffold(
        appBar: AppBar(
          leading: const IosBackButton(),
          title: const LText('सापटी विवरण'),
        ),
        body: const Center(child: LText('यो सापटी भेटिएन।')),
      );
    }
    final snapshot = calculateLoan(loan);
    final showAdDates = store.settings.showAdDates;
    final payments = [...loan.payments]
      ..sort((a, b) => b.date.compareTo(a.date));
    final allocations = {
      for (final allocation in snapshot.allocations)
        allocation.payment.id: allocation,
    };

    return Scaffold(
      appBar: AppBar(
        leading: const IosBackButton(),
        title: const LText('सापटी विवरण'),
        actions: [
          IconButton(
            tooltip: AppStrings.translate('सम्पादन'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<bool>(
                builder: (_) => LoanFormScreen(loan: loan),
              ),
            ),
            icon: const Icon(Icons.edit_outlined),
          ),
          PopupMenuButton<String>(
            tooltip: AppStrings.translate('अन्य'),
            onSelected: (value) async {
              if (value == 'settle') {
                await _toggleSettled(context, store, loan, snapshot);
              } else if (value == 'delete') {
                await _delete(context, store, loan);
              } else if (value == 'share') {
                await _shareSummary(context, store, loan, snapshot);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'share',
                child: LText('सेयर गर्ने'),
              ),
              PopupMenuItem(
                value: 'settle',
                child: LText(
                  loan.settled ? 'फेरि खोल्ने' : 'चुक्ता भन्ने',
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: LText(
                  'सापटी मेटाउने',
                  style: TextStyle(color: AppColors.red),
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: PageBody(
          child: ListView(
            children: [
              _Header(loan: loan, snapshot: snapshot),
              const SizedBox(height: 12),
              if (snapshot.status == LoanStatus.overdue)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InfoNote(
                    tone: NoteTone.warning,
                    title: 'म्याद नाघेको ${localizeDigits(snapshot.overdueDays)} दिन',
                    text:
                        'फिर्ता मिति ${formatBs(loan.dueDate!)} थियो। ऋणीसँग सम्झाउनुहोस् '
                        'वा नयाँ म्याद तोक्न सम्पादन गर्नुहोस्।',
                  ),
                ),
              if (snapshot.interestCharged > loan.principal &&
                  !loan.capInterestAtPrincipal)
                const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: InfoNote(
                    tone: NoteTone.legal,
                    title: 'ब्याज साँवाभन्दा बढी भइसक्यो',
                    text:
                        'मुलुकी देवानी संहिता §४८१ ले जम्मा ब्याज साँवाभन्दा बढी '
                        'लिन नहुने व्यवस्था गर्छ। सम्पादन गरेर "ब्याज साँवामा सीमित" '
                        'खुलाउन सक्नुहुन्छ।',
                  ),
                ),
              if (loan.capInterestAtPrincipal &&
                  snapshot.interestCharged >= loan.principal - 0.01)
                const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: InfoNote(
                    tone: NoteTone.legal,
                    title: 'ब्याज साँवामा सीमित छ',
                    text:
                        'कानुनअनुसार जम्मा ब्याज साँवाभन्दा बढी गणना गरिएको छैन।',
                  ),
                ),
              _OutstandingCard(loan: loan, snapshot: snapshot),
              SizedBox(height: 12),
              SectionCard(
                title: 'हिसाब',
                subtitle: 'आज ${formatBs(DateTime.now())} सम्म',
                child: Column(
                  children: [
                    LabelValueRow(
                      label: 'मूल साँवा',
                      value: formatMoney(loan.principal),
                      showDivider: true,
                    ),
                    LabelValueRow(
                      label: 'बाँकी साँवा',
                      value: formatMoney(snapshot.principalOutstanding),
                      showDivider: true,
                    ),
                    LabelValueRow(
                      label: 'वार्षिक ब्याजदर',
                      value: formatPercent(loan.annualRate),
                      showDivider: true,
                    ),
                    LabelValueRow(
                      label: 'जम्मा ब्याज (अहिलेसम्म)',
                      value: formatMoney(snapshot.interestCharged),
                      showDivider: true,
                    ),
                    LabelValueRow(
                      label: 'ब्याज बाँकी',
                      value: formatMoney(snapshot.interestDue),
                      valueColor: AppColors.maroon,
                      showDivider: true,
                    ),
                    LabelValueRow(
                      label: 'जम्मा तिरेको',
                      value: formatMoney(snapshot.totalPaid),
                      valueColor: AppColors.green,
                      showDivider: true,
                    ),
                    LabelValueRow(
                      label: 'साँवा तिरेको',
                      value: formatMoney(snapshot.principalPaid),
                      showDivider: true,
                    ),
                    LabelValueRow(
                      label: 'ब्याज तिरेको',
                      value: formatMoney(snapshot.interestPaid),
                      showDivider: snapshot.credit > 0,
                    ),
                    if (snapshot.credit > 0)
                      LabelValueRow(
                        label: 'बढी तिरेको (जम्मा)',
                        value: formatMoney(snapshot.credit),
                        valueColor: AppColors.green,
                        showDivider: true,
                      ),
                    LabelValueRow(
                      label: 'कुल बाँकी',
                      value: formatMoney(snapshot.totalDue),
                      valueStyle: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.maroon,
                      ),
                      showDivider: true,
                    ),
                    LabelValueRow(
                      label: 'दैनिक ब्याज (अहिले)',
                      value: '${formatMoney(snapshot.dailyInterest)} / दिन',
                    ),
                    LabelValueRow(
                      label: 'मासिक ब्याज (अहिले)',
                      value: '${formatMoney(snapshot.monthlyInterest)} / महिना',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'मिति',
                child: Column(
                  children: [
                    LabelValueRow(
                      label: 'सुरु मिति',
                      value: _dateValue(loan.startDate, showAdDates),
                      showDivider: true,
                    ),
                    LabelValueRow(
                      label: 'फिर्ता मिति',
                      value: loan.dueDate == null
                          ? 'तोकिएको छैन'
                          : _dateValue(loan.dueDate!, showAdDates),
                      showDivider: true,
                    ),
                    LabelValueRow(
                      label: 'बितेको दिन',
                      value: '${localizeDigits(snapshot.daysElapsed)} दिन',
                      showDivider: snapshot.daysToDue != null,
                    ),
                    if (snapshot.daysToDue != null)
                      LabelValueRow(
                        label: snapshot.daysToDue! >= 0
                            ? 'बाँकी दिन'
                            : 'म्याद नाघेको दिन',
                        value:
                            '${localizeDigits(snapshot.daysToDue!.abs())} दिन',
                        valueColor: snapshot.daysToDue! < 0
                            ? AppColors.red
                            : AppColors.green,
                      ),
                  ],
                ),
              ),
              if (loan.collateral != CollateralType.none ||
                  loan.documentNo.isNotEmpty ||
                  loan.notes.isNotEmpty) ...[
                const SizedBox(height: 12),
                SectionCard(
                  title: 'धितो र कागज',
                  child: Column(
                    children: [
                      if (loan.collateral != CollateralType.none)
                        LabelValueRow(
                          label: 'धितो',
                          value: loan.collateral.label,
                          showDivider: true,
                        ),
                      if (loan.collateralNote.isNotEmpty)
                        LabelValueRow(
                          label: 'विवरण',
                          value: loan.collateralNote,
                          showDivider: true,
                        ),
                      if (loan.documentNo.isNotEmpty)
                        LabelValueRow(
                          label: 'तमसुक नं.',
                          value: loan.documentNo,
                          showDivider: loan.notes.isNotEmpty,
                        ),
                      if (loan.notes.isNotEmpty)
                        LabelValueRow(label: 'सम्झना', value: loan.notes),
                    ],
                  ),
                ),
              ],
              SizedBox(height: 12),
              SectionCard(
                title: 'तिरेको रकम',
                subtitle: AppStrings.tr(
                  'जम्मा ${localizeDigits(payments.length)} भुक्तानी',
                  '${localizeDigits(payments.length)} payments',
                  'कुल ${localizeDigits(payments.length)} भुगतान',
                ),
                trailing: IconButton.filledTonal(
                  tooltip: AppStrings.translate('तिरेको थप्ने'),
                  onPressed: () => _addPayment(context, store, loan, snapshot),
                  icon: const Icon(Icons.add_rounded),
                ),
                child: payments.isEmpty
                    ? Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: LText(
                          'अहिलेसम्म कुनै भुक्तानी रेकर्ड छैन।',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.muted,
                          ),
                        ),
                      )
                    : Column(
                        children: [
                          for (final payment in payments)
                            _PaymentRow(
                              payment: payment,
                              allocation: allocations[payment.id],
                              onDelete: () => _deletePayment(
                                context,
                                store,
                                loan,
                                payment,
                              ),
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 12),
              const InfoNote(
                tone: NoteTone.info,
                title: 'ब्याज कसरी गणना हुन्छ?',
                text:
                    'साँवा × वार्षिक दर × दिन ÷ ३६५। चक्रवृद्धि ब्याज लगाइएको छैन। '
                    'तिरेको रकम पहिले ब्याजमा, त्यसपछि साँवामा जम्मा हुन्छ। '
                    'यसैले ब्याज तिर्दा साँवा घट्दैन।',
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addPayment(
    BuildContext context,
    LedgerStore store,
    Loan loan,
    LoanSnapshot snapshot,
  ) async {
    final payment = await showModalBottomSheet<Payment>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AddPaymentSheet(loan: loan, snapshot: snapshot),
    );
    if (payment == null) return;
    await store.addPayment(loan.id, payment);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: LText('${formatMoney(payment.amount)} भुक्तानी रेकर्ड भयो'),
        ),
      );
    }
  }

  Future<void> _deletePayment(
    BuildContext context,
    LedgerStore store,
    Loan loan,
    Payment payment,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const LText('भुक्तानी मेटाउने?'),
        content: LText(
          '${formatBs(payment.date)} को ${formatMoney(payment.amount)} '
          'भुक्तानी मेटाउने हो? यो फेरि फर्काउन सकिँदैन।',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const LText('रद्द'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.red,
              minimumSize: const Size(96, 44),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const LText('मेटाउने'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await store.deletePayment(loan.id, payment.id);
  }

  Future<void> _toggleSettled(
    BuildContext context,
    LedgerStore store,
    Loan loan,
    LoanSnapshot snapshot,
  ) async {
    if (loan.settled) {
      await store.setSettled(loan.id, false);
      return;
    }
    final hasDue = snapshot.totalDue > 0.5;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const LText('चुक्ता भन्ने?'),
        content: LText(
          hasDue
              ? 'अझै ${formatMoney(snapshot.totalDue)} बाँकी छ। तैपनि यो सापटी '
                    'चुक्ता भनी चिन्ह लगाउने हो?'
              : 'यो सापटी पूरै तिरिएको छ। चुक्ता भनी चिन्ह लगाउने हो?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const LText('रद्द'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const LText('चुक्ता'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await store.setSettled(loan.id, true);
    }
  }

  Future<void> _delete(
    BuildContext context,
    LedgerStore store,
    Loan loan,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const LText('सापटी मेटाउने?'),
        content: LText(
          '${loan.partyName} को ${formatMoney(loan.principal)} साँवाको सापटी '
          'र त्यसका सबै भुक्तानी मेटिन्छन्। यो फेरि फर्काउन सकिँदैन।',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const LText('रद्द'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.red,
              minimumSize: const Size(96, 44),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const LText('मेटाउने'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await store.deleteLoan(loan.id);
    if (context.mounted) Navigator.of(context).pop();
  }

  Future<void> _shareSummary(
    BuildContext context,
    LedgerStore store,
    Loan loan,
    LoanSnapshot snapshot,
  ) async {
    final showAd = store.settings.showAdDates;
    String dateText(DateTime date) =>
        showAd ? '${formatBs(date)} (${formatAd(date)})' : formatBs(date);

    final lines = <String>[
      AppStrings.tr(
        'सापटी खाता — ${loan.partyName}',
        'Sapati Khata — ${loan.partyName}',
        'सापटी खाता — ${loan.partyName}',
      ),
      AppStrings.tr(
        loan.direction.label,
        loan.direction.label,
        loan.direction == LoanDirection.given
            ? 'मैंने उधार दिया'
            : 'मैंने उधार लिया',
      ),
      '${AppStrings.tr('साँवा', 'Principal', 'मूलधन')}: '
          '${formatMoney(loan.principal)}',
      '${AppStrings.tr('वार्षिक ब्याजदर', 'Annual rate', 'वार्षिक दर')}: '
          '${formatPercent(loan.annualRate)}',
      '${AppStrings.tr('सुरु मिति', 'Start date', 'प्रारंभ तिथि')}: '
          '${dateText(loan.startDate)}',
      if (loan.dueDate != null)
        '${AppStrings.tr('फिर्ता मिति', 'Due date', 'देय तिथि')}: '
            '${dateText(loan.dueDate!)}',
      '${AppStrings.tr('जम्मा ब्याज', 'Total interest', 'कुल ब्याज')}: '
          '${formatMoney(snapshot.interestCharged)}',
      '${AppStrings.tr('कुल बाँकी', 'Total due', 'कुल बाकी')}: '
          '${formatMoney(snapshot.totalDue)}',
    ];

    final size = MediaQuery.sizeOf(context);
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: lines.join('\n'),
          subject: AppStrings.tr(
            'सापटी खाता — ${loan.partyName}',
            'Sapati Khata — ${loan.partyName}',
            'सापटी खाता — ${loan.partyName}',
          ),
          sharePositionOrigin: Rect.fromCenter(
            center: Offset(size.width / 2, size.height / 2),
            width: 1,
            height: 1,
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: LText('सेयर गर्न सकिएन: $error')),
      );
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.loan, required this.snapshot});

  final Loan loan;
  final LoanSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.goldSoft,
                child: LText(
                  loan.partyName.trim().isEmpty
                      ? '?'
                      : loan.partyName.trim().characters.first,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: AppColors.maroon,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LText(
                      loan.partyName,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    if (loan.partyPhone.isNotEmpty) ...[
                      SizedBox(height: 3),
                      LText(
                        loan.partyPhone,
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        DirectionPill(loan.direction, dense: true),
                        StatusPill(snapshot.status, dense: true),
                      ],
                    ),
                  ],
                ),
              ),
              if (loan.partyPhone.isNotEmpty)
                IconButton.filledTonal(
                  tooltip: AppStrings.translate('फोन गर्ने'),
                  onPressed: () => _call(context, loan.partyPhone),
                  icon: const Icon(Icons.call_rounded),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _call(BuildContext context, String phone) async {
    final digits = toAsciiDigits(phone).replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: digits);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: LText('फोन एप खोल्न सकिएन।')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: LText('फोन एप खोल्न सकिएन।')),
        );
      }
    }
  }
}

class _OutstandingCard extends StatelessWidget {
  const _OutstandingCard({required this.loan, required this.snapshot});

  final Loan loan;
  final LoanSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final settled = snapshot.status == LoanStatus.settled;
    final label = settled
        ? 'यो सापटी चुक्ता भयो'
        : loan.direction == LoanDirection.given
        ? 'लिन बाँकी'
        : 'तिर्न बाँकी';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: settled ? AppColors.greenSoft : AppColors.goldSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: settled ? AppColors.green : AppColors.gold,
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                settled
                    ? Icons.verified_rounded
                    : Icons.account_balance_wallet_outlined,
                size: 19,
                color: settled ? AppColors.green : AppColors.maroon,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: LText(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: settled ? AppColors.green : AppColors.maroon,
                  ),
                ),
              ),
              if (settled)
                Icon(Icons.done_all_rounded, color: AppColors.green),
            ],
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: LText(
              formatMoney(snapshot.totalDue),
              style: TextStyle(
                fontSize: 32,
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: settled ? AppColors.green : AppColors.maroon,
              ),
            ),
          ),
          SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: LText(
                  'साँवा ${formatMoney(snapshot.principalOutstanding)}',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.muted,
                  ),
                ),
              ),
              LText(
                'ब्याज ${formatMoney(snapshot.interestDue)}',
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({
    required this.payment,
    required this.allocation,
    required this.onDelete,
  });

  final Payment payment;
  final PaymentAllocation? allocation;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final split = allocation == null
        ? 'भविष्यको मिति'
        : 'ब्याज ${formatMoney(allocation!.interestPart)} · '
              'साँवा ${formatMoney(allocation!.principalPart)}'
              '${allocation!.creditPart > 0 ? ' · बढी ${formatMoney(allocation!.creditPart)}' : ''}';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.greenSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.south_west_rounded,
              size: 19,
              color: AppColors.green,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LText(
                  formatBs(payment.date, withWeekday: false),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 1),
                LText(
                  payment.note.isEmpty ? split : '${payment.note} · $split',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.muted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8),
          LText(
            formatMoney(payment.amount),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.green,
            ),
          ),
          IconButton(
            tooltip: AppStrings.translate('भुक्तानी मेटाउने'),
            visualDensity: VisualDensity.compact,
            onPressed: onDelete,
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 19,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddPaymentSheet extends StatefulWidget {
  const _AddPaymentSheet({required this.loan, required this.snapshot});

  final Loan loan;
  final LoanSnapshot snapshot;

  @override
  State<_AddPaymentSheet> createState() => _AddPaymentSheetState();
}

class _AddPaymentSheetState extends State<_AddPaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final today = dateOnly(DateTime.now());
    final start = dateOnly(widget.loan.startDate);
    _date = today.isBefore(start) ? start : today;
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final amount = double.tryParse(toAsciiDigits(_amount.text)) ?? 0;
    final toInterest = math.min(amount, widget.snapshot.interestDue);
    final toPrincipal = math.min(
      math.max(0, amount - toInterest),
      widget.snapshot.principalOutstanding,
    );
    final credit = math.max(0, amount - toInterest - toPrincipal);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.line,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Emblem(size: 38),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LText(
                      'तिरेको रकम थप्नुहोस्',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: AppStrings.translate('बन्द गर्ने'),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              SizedBox(height: 6),
              LText(
                '${widget.loan.partyName} · बाँकी ${formatMoney(widget.snapshot.totalDue)}',
                style: TextStyle(fontSize: 14, color: AppColors.muted),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _amount,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [DecimalTextInputFormatter()],
                onChanged: (_) => setState(() {}),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  labelText: AppStrings.translate('रकम (रु) *'),
                  prefixText: '${AppStrings.currencySymbol}  ',
                  hintText: '10000',
                ),
                validator: (value) {
                  final parsed = double.tryParse(toAsciiDigits(value ?? '')) ?? 0;
                  if (parsed <= 0) {
                    return AppStrings.translate('रकम ० भन्दा बढी हुनुपर्छ');
                  }
                  return null;
                },
              ),
              if (amount > 0) ...[
                SizedBox(height: 9),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.greenSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: LText(
                    'यो रकममा ब्याज ${formatMoney(toInterest)}, '
                    'साँवा ${formatMoney(toPrincipal)}'
                    '${credit > 0 ? ', बढी ${formatMoney(credit)}' : ''} '
                    'जम्मा हुन्छ।',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.green,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              BsDateField(
                label: 'भुक्तानी मिति',
                value: _date,
                onChanged: (value) {
                  if (value != null) setState(() => _date = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                minLines: 1,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: AppStrings.translate('कैफियत (नभए खाली)'),
                  hintText: AppStrings.translate('जस्तै: ब्याज तिरेको, नगद'),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.check_rounded),
                label: const LText('भुक्तानी सुरक्षित गर्नुहोस्'),
              ),
              const SizedBox(height: 6),
              LText(
                'तिरेको रकम पहिले ब्याजमा, त्यसपछि साँवामा जम्मा हुन्छ।',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final amount = double.tryParse(toAsciiDigits(_amount.text)) ?? 0;
    final payment = Payment(
      id: newId(),
      date: _date,
      amount: amount,
      note: _note.text.trim(),
    );
    Navigator.of(context).pop(payment);
  }
}
