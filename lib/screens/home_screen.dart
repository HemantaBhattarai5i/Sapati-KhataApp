import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/app_language.dart';
import '../core/bs_date.dart';
import '../core/nepali_text.dart';
import '../data/ledger_store.dart';
import '../models/loan.dart';
import '../models/loan_calc.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'loan_detail_screen.dart';
import 'loan_form_screen.dart';
import 'quick_calculator_screen.dart';

enum _LoanFilter { all, given, taken, overdue, settled }

enum _LoanSort { dueDate, updated, balance, name }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _search = TextEditingController();
  _LoanFilter _filter = _LoanFilter.all;
  _LoanSort _sort = _LoanSort.dueDate;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final summary = summarizeLedger(store.loans);
    final entries = _visibleEntries(store.loans);
    final today = BsDate.today();

    return Scaffold(
      body: SafeArea(
        child: PageBody(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: ListView(
            children: [
              _Header(
                today: today,
                onCalculator: () => _openCalculator(context),
                onAdd: () => _openForm(context),
              ),
              const SizedBox(height: 16),
              _HeroCard(summary: summary),
              const SizedBox(height: 12),
              _CountsRow(summary: summary),
              const SizedBox(height: 10),
              _YearTotalsCard(
                year: totalsForBsYear(store.loans, today.year),
                bsYear: today.year,
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: AppStrings.translate('नाम वा फोनले खोज्नुहोस्'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: AppStrings.translate('खोजी हटाउने'),
                          onPressed: () {
                            _search.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              _FilterBar(
                value: _filter,
                onChanged: (value) => setState(() => _filter = value),
                sort: _sort,
                onSortChanged: (value) => setState(() => _sort = value),
              ),
              const SizedBox(height: 14),
              if (store.loans.isEmpty)
                _EmptyLedger(
                  onAdd: () => _openForm(context),
                  onSample: () async {
                    await store.loadSampleData();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: LText('नमुना सापटी थपियो — हेर्नुहोस् र मेटाउनुहोस्।'),
                        ),
                      );
                    }
                  },
                )
              else if (entries.isEmpty)
                const EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'यो खोजीमा केही भेटिएन',
                  message: 'नाम, फोन वा छानी हेर्ने विकल्प फेरि प्रयास गर्नुहोस्।',
                )
              else
                for (final entry in entries) ...[
                  _LoanCard(
                    loan: entry.$1,
                    snapshot: entry.$2,
                    onTap: () => _openDetail(context, entry.$1.id),
                  ),
                  const SizedBox(height: 10),
                ],
              if (entries.isNotEmpty) ...[
                const SizedBox(height: 6),
                LText(
                  'जम्मा ${localizeDigits(entries.length)} सापटी देखाइएको',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<(Loan, LoanSnapshot)> _visibleEntries(List<Loan> loans) {
    final query = _search.text.trim().toLowerCase();
    final entries = <(Loan, LoanSnapshot)>[];
    for (final loan in loans) {
      if (query.isNotEmpty &&
          !loan.partyName.toLowerCase().contains(query) &&
          !loan.partyPhone.contains(query)) {
        continue;
      }
      final snapshot = calculateLoan(loan);
      final keep = switch (_filter) {
        _LoanFilter.all => true,
        _LoanFilter.given => loan.direction == LoanDirection.given,
        _LoanFilter.taken => loan.direction == LoanDirection.taken,
        _LoanFilter.overdue => snapshot.status == LoanStatus.overdue,
        _LoanFilter.settled => snapshot.status == LoanStatus.settled,
      };
      if (!keep) continue;
      entries.add((loan, snapshot));
    }
    entries.sort((a, b) {
      switch (_sort) {
        case _LoanSort.updated:
          return b.$1.updatedAt.compareTo(a.$1.updatedAt);
        case _LoanSort.balance:
          final byBalance = b.$2.totalDue.compareTo(a.$2.totalDue);
          if (byBalance != 0) return byBalance;
        case _LoanSort.name:
          return a.$1.partyName.toLowerCase().compareTo(
            b.$1.partyName.toLowerCase(),
          );
        case _LoanSort.dueDate:
          break;
      }
      final rank = _statusRank(a.$2.status).compareTo(_statusRank(b.$2.status));
      if (rank != 0) return rank;
      final dueA = a.$1.dueDate;
      final dueB = b.$1.dueDate;
      if (dueA != null && dueB != null) {
        final byDue = dueA.compareTo(dueB);
        if (byDue != 0) return byDue;
      } else if (dueA != null) {
        return -1;
      } else if (dueB != null) {
        return 1;
      }
      return b.$1.updatedAt.compareTo(a.$1.updatedAt);
    });
    return entries;
  }

  int _statusRank(LoanStatus status) => switch (status) {
    LoanStatus.overdue => 0,
    LoanStatus.active => 1,
    LoanStatus.settled => 2,
  };

  Future<void> _openForm(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(builder: (_) => const LoanFormScreen()),
    );
  }

  Future<void> _openDetail(BuildContext context, String loanId) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LoanDetailScreen(loanId: loanId),
      ),
    );
  }

  Future<void> _openCalculator(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const QuickCalculatorScreen(),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.today,
    required this.onCalculator,
    required this.onAdd,
  });

  final BsDate today;
  final VoidCallback onCalculator;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Emblem(size: 46),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LText(
                'सापटी खाता',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 1),
              LText(
                'आज • ${today.format()}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        IosGlyphButton(
          icon: Icons.calculate_outlined,
          tooltip: AppStrings.translate('छिटो हिसाब'),
          onPressed: onCalculator,
          size: 22,
        ),
        IosGlyphButton(
          icon: CupertinoIcons.add,
          tooltip: AppStrings.translate('नयाँ सापटी'),
          onPressed: onAdd,
          size: 25,
        ),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.summary});

  final LedgerSummary summary;

  @override
  Widget build(BuildContext context) {
    final net = summary.netReceivable;
    final label = net > 0.5
        ? 'कुल लिन बाँकी'
        : net < -0.5
        ? 'कुल तिर्न बाँकी'
        : 'हिसाब मिल्यो';
    final amount = net.abs();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppColors.heroGradient,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDarkAppearance ? 0 : 0.16),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: LText(
                  label,
                  style: TextStyle(
                    color: AppColors.heroMuted,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                  ),
                ),
                child: LText(
                  'साँवा + ब्याज',
                  style: TextStyle(
                    color: AppColors.heroMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: LText(
              formatMoney(amount),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 34,
                height: 1.2,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
          ),
          const SizedBox(height: 2),
          LText(
            net >= 0
                ? 'मैले दिएको सापटी लिएको भन्दा बढी'
                : 'मैले लिएको सापटी दिएको भन्दा बढी',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.16)),
          const SizedBox(height: 14),
          Row(
            children: [
              _HeroStat(
                label: 'लिन बाँकी',
                value: summary.givenDue,
                icon: Icons.south_west_rounded,
              ),
              _HeroStat(
                label: 'तिर्न बाँकी',
                value: summary.takenDue,
                icon: Icons.north_east_rounded,
              ),
              _HeroStat(
                label: 'ब्याज बाँकी',
                value: summary.interestDue,
                icon: Icons.percent_rounded,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final double value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(right: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 13,
                  color: Colors.white.withValues(alpha: 0.65),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: LText(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: LText(
                formatMoneyCompact(value),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountsRow extends StatelessWidget {
  const _CountsRow({required this.summary});

  final LedgerSummary summary;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        Pill(
          label: 'चालु ${localizeDigits(summary.activeCount - summary.overdueCount)}',
          foreground: AppColors.green,
          background: AppColors.greenSoft,
          icon: Icons.timelapse_rounded,
        ),
        if (summary.overdueCount > 0)
          Pill(
            label: 'म्याद नाघेको ${localizeDigits(summary.overdueCount)}',
            foreground: AppColors.red,
            background: AppColors.redSoft,
            icon: Icons.error_outline_rounded,
          ),
        Pill(
          label: 'चुक्ता ${localizeDigits(summary.settledCount)}',
          foreground: AppColors.muted,
          background: AppColors.elevated,
          icon: Icons.done_all_rounded,
        ),
      ],
    );
  }
}

class _YearTotalsCard extends StatelessWidget {
  const _YearTotalsCard({required this.year, required this.bsYear});

  final YearTotals year;
  final int bsYear;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: AppStrings.tr('यो वर्षको हिसाब', 'This year’s totals', 'इस वर्ष का हिसाब'),
      subtitle: AppStrings.tr(
        'वि.सं. ${localizeDigits(bsYear)} मा सुरु भएको सापटी',
        'Loans started in BS ${localizeDigits(bsYear)}',
        'वि.सं. ${localizeDigits(bsYear)} में शुरू ऋण',
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LText(
                  'लिन बाँकी',
                  style: TextStyle(fontSize: 12.5, color: AppColors.green),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: LText(
                    formatMoneyCompact(year.receivable),
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: AppColors.green,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(width: 1, height: 34, color: AppColors.line),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LText(
                  'तिर्न बाँकी',
                  style: TextStyle(fontSize: 12.5, color: AppColors.red),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: LText(
                    formatMoneyCompact(year.payable),
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: AppColors.red,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.value,
    required this.onChanged,
    required this.sort,
    required this.onSortChanged,
  });

  final _LoanFilter value;
  final ValueChanged<_LoanFilter> onChanged;
  final _LoanSort sort;
  final ValueChanged<_LoanSort> onSortChanged;

  @override
  Widget build(BuildContext context) {
    const labels = {
      _LoanFilter.all: 'सबै',
      _LoanFilter.given: 'दिएको',
      _LoanFilter.taken: 'लिएको',
      _LoanFilter.overdue: 'म्याद नाघेको',
      _LoanFilter.settled: 'चुक्ता',
    };
    const sortLabels = {
      _LoanSort.dueDate: 'म्यादअनुसार',
      _LoanSort.updated: 'पछिल्लो परिवर्तन',
      _LoanSort.balance: 'बाँकी रकम',
      _LoanSort.name: 'नामअनुसार',
    };
    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final entry in labels.entries) ...[
                  ChoiceChip(
                    label: LText(entry.value),
                    selected: value == entry.key,
                    onSelected: (_) => onChanged(entry.key),
                    showCheckmark: false,
                    labelStyle: TextStyle(
                      fontSize: 14,
                      fontWeight: value == entry.key
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: value == entry.key
                          ? AppColors.maroon
                          : AppColors.ink,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: 4),
        PopupMenuButton<_LoanSort>(
          tooltip: AppStrings.translate('क्रम मिलाउने'),
          initialValue: sort,
          onSelected: onSortChanged,
          icon: const Icon(Icons.sort_rounded),
          itemBuilder: (context) => [
            for (final entry in sortLabels.entries)
              PopupMenuItem(
                value: entry.key,
                child: Row(
                  children: [
                    Icon(
                      entry.key == sort
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      size: 19,
                      color: entry.key == sort
                          ? AppColors.maroon
                          : AppColors.muted,
                    ),
                    const SizedBox(width: 8),
                    LText(entry.value),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _LoanCard extends StatelessWidget {
  const _LoanCard({
    required this.loan,
    required this.snapshot,
    required this.onTap,
  });

  final Loan loan;
  final LoanSnapshot snapshot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (snapshot.status) {
      LoanStatus.active => AppColors.green,
      LoanStatus.overdue => AppColors.red,
      LoanStatus.settled => AppColors.muted,
    };
    final due = loan.dueDate;
    final dueText = due == null
        ? 'म्याद तोकिएको छैन'
        : 'म्याद ${formatBs(due, withWeekday: false)}';
    final daysText = snapshot.daysToDue == null
        ? ''
        : snapshot.daysToDue! >= 0
        ? '${localizeDigits(snapshot.daysToDue!)} दिन बाँकी'
        : '${localizeDigits(-snapshot.daysToDue!)} दिन नाघ्यो';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 5, color: statusColor),
            Expanded(
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: LText(
                              loan.partyName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                height: 1.25,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusPill(snapshot.status, dense: true),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          DirectionPill(loan.direction, dense: true),
                          SizedBox(width: 7),
                          LText(
                            '${formatPercent(loan.annualRate)} वार्षिक',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (loan.collateral != CollateralType.none) ...[
                            const SizedBox(width: 7),
                            Icon(
                              Icons.shield_outlined,
                              size: 14,
                              color: AppColors.gold,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 11),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                LText(
                                  'बाँकी',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.muted,
                                  ),
                                ),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: LText(
                                    formatMoney(snapshot.totalDue),
                                    style: TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.w700,
                                      color: snapshot.status ==
                                              LoanStatus.settled
                                          ? AppColors.muted
                                          : AppColors.maroon,
                                      height: 1.2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              LText(
                                'साँवा ${formatMoneyCompact(snapshot.principalOutstanding)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.muted,
                                ),
                              ),
                              SizedBox(height: 2),
                              LText(
                                'ब्याज ${formatMoneyCompact(snapshot.interestDue)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          Icon(
                            Icons.event_outlined,
                            size: 14,
                            color: AppColors.muted,
                          ),
                          SizedBox(width: 4),
                          Expanded(
                            child: LText(
                              dueText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                          ),
                          if (daysText.isNotEmpty)
                            LText(
                              daysText,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: snapshot.status == LoanStatus.overdue
                                    ? AppColors.red
                                    : AppColors.muted,
                              ),
                            ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                            color: AppColors.muted,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyLedger extends StatelessWidget {
  const _EmptyLedger({required this.onAdd, required this.onSample});

  final VoidCallback onAdd;
  final VoidCallback onSample;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: EmptyState(
        icon: Icons.menu_book_rounded,
        title: 'अहिलेसम्म कुनै सापटी छैन',
        message:
            'साहु वा ऋणीको नाम, साँवा, ब्याजदर र मिति राख्नुहोस्। '
            'ब्याज र बाँकी रकम एपले आफै गणना गर्छ।',
        action: Column(
          children: [
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: const LText('पहिलो सापटी थप्नुहोस्'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: onSample,
              child: const LText('नमुना सापटी हेर्नुहोस्'),
            ),
          ],
        ),
      ),
    );
  }
}
