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

/// The app's front page: a friendly overview plus one-tap shortcuts.
class LandingScreen extends StatelessWidget {
  const LandingScreen({
    super.key,
    required this.onAddLoan,
    required this.onShowLedger,
    required this.onCalculator,
    required this.onExport,
  });

  final VoidCallback onAddLoan;
  final VoidCallback onShowLedger;
  final VoidCallback onCalculator;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final summary = summarizeLedger(store.loans);
    final net = summary.netReceivable;
    final recent = [...store.loans]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    // Totals for the current Bikram Sambat year only, computed from the same
    // interest engine used everywhere else in the app.
    final bsYear = BsDate.today().year;
    final year = totalsForBsYear(store.loans, bsYear);

    return Scaffold(
      body: SafeArea(
        child: PageBody(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
          child: ListView(
            children: [
              Row(
                children: [
                  const Emblem(size: 48),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.tr(
                            'सापटी खाता',
                            'Sapati Khata',
                            'सापटी खाता',
                          ),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: AppColors.maroon,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        LText(
                          'गाउँले लेनदेनको डिजिटल बही',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.paper,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.line, width: 0.5),
                    ),
                    child: LText(
                      BsDate.today().format(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IosGlyphButton(
                    icon: CupertinoIcons.add,
                    tooltip: AppStrings.translate('नयाँ सापटी'),
                    onPressed: onAddLoan,
                    size: 25,
                  ),
                ],
              ),
              SizedBox(height: 18),
              Container(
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
                      color: Colors.black.withValues(
                        alpha: isDarkAppearance ? 0 : 0.16,
                      ),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LText(
                      net > 0.5
                          ? 'कुल लिन बाँकी'
                          : net < -0.5
                          ? 'कुल तिर्न बाँकी'
                          : 'हिसाब मिल्यो',
                      style: TextStyle(
                        color: AppColors.heroMuted,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: LText(
                        formatMoney(net.abs()),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _HeroMini(
                          label: 'लिन बाँकी',
                          value: formatMoneyCompact(summary.givenDue),
                        ),
                        _HeroMini(
                          label: 'तिर्न बाँकी',
                          value: formatMoneyCompact(summary.takenDue),
                        ),
                        _HeroMini(
                          label: 'ब्याज',
                          value: formatMoneyCompact(summary.interestDue),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: AppStrings.tr(
                  'यो वर्षको हिसाब',
                  'This year’s totals',
                  'इस वर्ष का हिसाब',
                ),
                subtitle: 'वि.सं. ${localizeDigits(bsYear)} • ${localizeDigits(year.loanCount)} सापटी',
                child: Row(
                  children: [
                    Expanded(
                      child: _YearAmount(
                        label: AppStrings.tr(
                          'लिन बाँकी',
                          'To receive',
                          'लेन बाँकी',
                        ),
                        value: formatMoneyCompact(year.receivable),
                        color: AppColors.green,
                        background: AppColors.greenSoft,
                        icon: Icons.south_west_rounded,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _YearAmount(
                        label: AppStrings.tr('तिर्न बाँकी', 'To pay', 'देन बाँकी'),
                        value: formatMoneyCompact(year.payable),
                        color: AppColors.red,
                        background: AppColors.redSoft,
                        icon: Icons.north_east_rounded,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                AppStrings.tr(
                  'छिटो सुरु गर्नुहोस्',
                  'Get started quickly',
                  'जल्दी शुरू करें',
                ),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.85,
                children: [
                  _QuickAction(
                    icon: CupertinoIcons.add,
                    label: AppStrings.tr(
                      'नयाँ सापटी',
                      'New loan',
                      'नया ऋण',
                    ),
                    color: AppColors.ink,
                    background: AppColors.elevated,
                    onTap: onAddLoan,
                  ),
                  _QuickAction(
                    icon: CupertinoIcons.rectangle_stack,
                    label: AppStrings.tr('सापटी बही', 'Loan ledger', 'ऋण बही'),
                    color: AppColors.ink,
                    background: AppColors.elevated,
                    onTap: onShowLedger,
                  ),
                  _QuickAction(
                    icon: CupertinoIcons.number,
                    label: AppStrings.tr(
                      'छिटो हिसाब',
                      'Calculator',
                      'कैलकुलेटर',
                    ),
                    color: AppColors.ink,
                    background: AppColors.elevated,
                    onTap: onCalculator,
                  ),
                  _QuickAction(
                    icon: CupertinoIcons.square_arrow_up,
                    label: AppStrings.tr('निकासी', 'Export', 'निर्यात'),
                    color: AppColors.ink,
                    background: AppColors.elevated,
                    onTap: onExport,
                  ),
                ],
              ),
              SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      AppStrings.tr(
                        'पछिल्लो सापटी',
                        'Recent loans',
                        'हाल के ऋण',
                      ),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onShowLedger,
                    child: LText('सबै हेर्नुहोस्'),
                  ),
                ],
              ),
              if (recent.isEmpty)
                SectionCard(
                  child: EmptyState(
                    icon: Icons.menu_book_rounded,
                    title: 'अहिलेसम्म कुनै सापटी छैन',
                    message:
                        'नाम, साँवा, ब्याजदर र मिति राख्नुहोस्। बाँकी हिसाब '
                        'एपले आफै गणना गर्छ।',
                    action: FilledButton.icon(
                      onPressed: onAddLoan,
                      icon: const Icon(Icons.add_rounded),
                      label: LText(
                        AppStrings.tr(
                          'पहिलो सापटी थप्नुहोस्',
                          'Add your first loan',
                          'पहला ऋण जोड़ें',
                        ),
                      ),
                    ),
                  ),
                )
              else
                for (final loan in recent.take(3)) ...[
                  Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: loan.direction == LoanDirection.given
                            ? AppColors.greenSoft
                            : AppColors.redSoft,
                        child: Icon(
                          loan.direction == LoanDirection.given
                              ? Icons.south_west_rounded
                              : Icons.north_east_rounded,
                          color: loan.direction == LoanDirection.given
                              ? AppColors.green
                              : AppColors.red,
                        ),
                      ),
                      title: LText(
                        loan.partyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: LText(
                        '${formatPercent(loan.annualRate)} • ${formatBs(loan.startDate, withWeekday: false)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: LText(
                        formatMoneyCompact(calculateLoan(loan).totalDue),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.maroon,
                        ),
                      ),
                      onTap: onShowLedger,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              const SizedBox(height: 14),
              Center(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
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
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _YearAmount extends StatelessWidget {
  const _YearAmount({
    required this.label,
    required this.value,
    required this.color,
    required this.background,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final Color background;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMini extends StatelessWidget {
  const _HeroMini({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LText(
            label,
            style: TextStyle(
              color: AppColors.heroMuted,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: LText(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.line, width: 0.5),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
