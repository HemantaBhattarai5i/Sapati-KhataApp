import 'package:flutter/material.dart';

import '../core/app_language.dart';
import '../core/bs_date.dart';
import '../core/nepali_text.dart';
import '../data/ledger_store.dart';
import '../export/export_model.dart';
import '../export/export_service.dart';
import '../models/loan.dart';
import '../models/loan_calc.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  ExportFormat _format = ExportFormat.xlsx;
  bool _busy = false;
  ExportOutcome? _lastOutcome;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final loans = _loansForExport(store);
    final payments = loans.fold<int>(
      0,
      (sum, loan) => sum + loan.payments.length,
    );
    final hasData = loans.isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: PageBody(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: ListView(
            children: [
              const _Header(),
              const SizedBox(height: 16),
              InfoNote(
                tone: NoteTone.info,
                title: 'एउटै फाइलमा चार पाना',
                text:
                    'सारांश, ऋण खाता, तिरेको र कानुनी टिपोट — सबै एकै '
                    'स्प्रेडसिट फाइलमा जान्छ। Excel वा LibreOffice मा खोल्न '
                    'सकिन्छ, प्रिन्ट पनि गर्न सकिन्छ।',
              ),
              const SizedBox(height: 14),
              SectionCard(
                title: 'फाइलको ढाँचा छान्नुहोस्',
                subtitle: 'दुवैमा एउटै विवरण हुन्छ',
                child: Column(
                  children: [
                    _FormatOption(
                      selected: _format == ExportFormat.xlsx,
                      icon: Icons.grid_on_rounded,
                      title: 'Excel',
                      subtitle: 'Microsoft Excel, WPS, Google Sheets',
                      badge: '.xlsx',
                      onTap: () =>
                          setState(() => _format = ExportFormat.xlsx),
                    ),
                    const SizedBox(height: 10),
                    _FormatOption(
                      selected: _format == ExportFormat.ods,
                      icon: Icons.table_chart_outlined,
                      title: 'ODF स्प्रेडसिट',
                      subtitle: 'LibreOffice, OpenOffice, सरकारी कार्यालय',
                      badge: '.ods',
                      onTap: () => setState(() => _format = ExportFormat.ods),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'के-के समावेश हुन्छ?',
                subtitle: hasData
                    ? AppStrings.tr(
                        '${localizeDigits(loans.length)} सापटी · '
                            '${localizeDigits(payments)} भुक्तानी',
                        '${localizeDigits(loans.length)} loans · '
                            '${localizeDigits(payments)} payments',
                        '${localizeDigits(loans.length)} उधार · '
                            '${localizeDigits(payments)} भुगतान',
                      )
                    : 'अहिले निकासी गर्ने विवरण छैन',
                trailing: IconButton.filledTonal(
                  tooltip: AppStrings.translate('निकासीको जानकारी'),
                  onPressed: () => _showSheetInfo(context),
                  icon: const Icon(Icons.info_outline_rounded),
                ),
                child: Column(
                  children: [
                    _SheetRow(
                      icon: Icons.dashboard_outlined,
                      title: 'सारांश',
                      detail: 'कुल साँवा, ब्याज, लिन/तिर्न बाँकी र संख्या',
                    ),
                    const Divider(),
                    _SheetRow(
                      icon: Icons.menu_book_outlined,
                      title: 'ऋण खाता',
                      detail: 'हरेक सापटीको नाम, मिति, दर, धितो र बाँकी',
                    ),
                    const Divider(),
                    _SheetRow(
                      icon: Icons.receipt_long_outlined,
                      title: 'तिरेको',
                      detail: 'सबै भुक्तानीको मिति, रकम र कैफियत',
                    ),
                    const Divider(),
                    _SheetRow(
                      icon: Icons.gavel_rounded,
                      title: 'कानुनी टिपोट',
                      detail: 'देवानी संहिता, मिटर ब्याज र स्रोतहरू',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'निकासी विकल्प',
                child: SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: store.settings.includeSettledInExport,
                  onChanged: (value) async {
                    await store.updateSettings(
                      store.settings.copyWith(includeSettledInExport: value),
                    );
                  },
                  title: const LText(
                    'चुक्ता भएका सापटी पनि राख्ने',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const LText(
                    'बन्द गर्दा पुराना चुक्ता खाता फाइलमा जाँदैनन्।',
                    style: TextStyle(fontSize: 12.5, height: 1.4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _busy || !hasData ? null : () => _save(context),
                icon: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.download_rounded),
                label: LText(
                  _busy
                      ? 'फाइल तयार हुँदै...'
                      : '${_format.extension.toUpperCase()} फाइल सुरक्षित गर्नुहोस्',
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _busy || !hasData ? null : () => _share(context),
                icon: const Icon(Icons.ios_share_rounded),
                label: const LText('फाइल सेयर गर्नुहोस्'),
              ),
              if (!hasData) ...[
                const SizedBox(height: 10),
                LText(
                  'पहिले गृह पानामा गएर कम्तीमा एउटा सापटी थप्नुहोस्।',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ],
              if (_lastOutcome != null) ...[
                const SizedBox(height: 14),
                _LastFileCard(
                  outcome: _lastOutcome!,
                  onShare: () => _shareOutcome(context, _lastOutcome!),
                ),
              ],
              const SizedBox(height: 16),
              const InfoNote(
                tone: NoteTone.legal,
                title: 'फाइल कहाँ जान्छ?',
                text:
                    'एन्ड्रोइडमा फाइल Downloads फोल्डरमा सुरक्षित हुन्छ। '
                    'वेब संस्करणमा ब्राउजरले डाउनलोड गर्छ। फाइल अरूलाई '
                    'पठाउन "सेयर" बटन प्रयोग गर्नुहोस्।',
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  List<Loan> _loansForExport(LedgerStore store) {
    if (store.settings.includeSettledInExport) return store.loans;
    return store.loans
        .where((loan) => calculateLoan(loan).status != LoanStatus.settled)
        .toList();
  }

  ExportOutcome _buildOutcome(LedgerStore store) {
    final book = buildExportBook(
      loans: _loansForExport(store),
      settings: store.settings,
    );
    final bytes = buildExportBytes(book, _format);
    return ExportOutcome(
      fileName: '${book.fileBaseName}.${_format.extension}',
      savedPath: '',
      bytes: bytes,
      format: _format,
    );
  }

  Future<void> _save(BuildContext context) async {
    final store = LedgerScope.of(context);
    setState(() => _busy = true);
    try {
      final book = buildExportBook(
        loans: _loansForExport(store),
        settings: store.settings,
      );
      final outcome = await saveExport(book, _format);
      if (!context.mounted) return;
      setState(() => _lastOutcome = outcome);
      await _showSaved(context, outcome);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: LText('फाइल सुरक्षित गर्न सकिएन: $error')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share(BuildContext context) async {
    final store = LedgerScope.of(context);
    setState(() => _busy = true);
    try {
      final outcome = _buildOutcome(store);
      if (!context.mounted) return;
      setState(() => _lastOutcome = outcome);
      await _shareOutcome(context, outcome);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: LText('सेयर गर्न सकिएन: $error')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareOutcome(
    BuildContext context,
    ExportOutcome outcome,
  ) async {
    final size = MediaQuery.sizeOf(context);
    try {
      await shareExport(
        outcome,
        sharePositionOrigin: Rect.fromCenter(
          center: Offset(size.width / 2, size.height / 2),
          width: 1,
          height: 1,
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: LText('सेयर गर्न सकिएन: $error')),
      );
    }
  }

  Future<void> _showSaved(
    BuildContext context,
    ExportOutcome outcome,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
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
            const SizedBox(height: 18),
            Icon(
              Icons.check_circle_rounded,
              size: 54,
              color: AppColors.green,
            ),
            const SizedBox(height: 10),
            LText(
              'फाइल सुरक्षित भयो',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            SizedBox(height: 4),
            LText(
              outcome.fileName,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (outcome.savedPath.trim().isNotEmpty) ...[
              SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.line),
                ),
                child: SelectableText(
                  outcome.savedPath,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.muted,
                    height: 1.4,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () async {
                Navigator.of(sheetContext).pop();
                await _shareOutcome(context, outcome);
              },
              icon: const Icon(Icons.ios_share_rounded),
              label: const LText('अरूलाई सेयर गर्नुहोस्'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(sheetContext).pop(),
              child: const LText('ठीक छ, बन्द गर्नुहोस्'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSheetInfo(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const LText('फाइलमा के हुन्छ?'),
        content: SingleChildScrollView(
          child: Text(
            AppStrings.tr(
              'सारांश पाना: कुल साँवा, लिन बाँकी, तिर्न बाँकी, ब्याज र '
                  'म्याद नाघेका खाताको संख्या।\n\n'
                  'ऋण खाता पाना: हरेक सापटीको नाम, फोन, साँवा, दर, सुरु र '
                  'फिर्ता मिति (वि.सं. र ई.सं.), ब्याज, तिरेको, बाँकी, धितो '
                  'र तमसुक नम्बर।\n\n'
                  'तिरेको पाना: सबै भुक्तानीको मिति, रकम र कैफियत।\n\n'
                  'कानुनी टिपोट पाना: मुलुकी देवानी संहिता, मनी लेनदेन ऐन, '
                  'मिटर ब्याजको जोखिम र स्रोतहरू।\n\n'
                  'सबै रकम रु (नेपाली रुपैयाँ) मा र साधारण ब्याज (वर्ष ३६५ '
                  'दिन) मा गणना गरिएको हुन्छ।',
              'Summary sheet: total principal, amounts to receive and pay, '
                  'interest and the number of overdue loans.\n\n'
                  'Loan ledger sheet: name, phone, principal, rate, start and '
                  'due dates (BS and AD), interest, paid, balance, collateral '
                  'and tamasuk number for each loan.\n\n'
                  'Payments sheet: date, amount and note for every payment.\n\n'
                  'Legal notes sheet: Civil Code, Money Lenders Act, meter '
                  'interest risks and sources.\n\n'
                  'All amounts are in Rs (Nepali rupees) and use simple '
                  'interest (365-day year).',
              'सारांश पन्ना: कुल मूलधन, लेना और देना बाकी, ब्याज और अतिदेय '
                  'खातों की संख्या।\n\n'
                  'कर्ज़ बही पन्ना: हर उधार का नाम, फोन, मूलधन, दर, प्रारंभ '
                  'और देय तिथि (वि.सं. और ई.सं.), ब्याज, चुकाया, बाकी, जमानत '
                  'और तमसुक नंबर।\n\n'
                  'भुगतान पन्ना: हर भुगतान की तिथि, राशि और टिप्पणी।\n\n'
                  'कानूनी टिप्पणी पन्ना: दीवानी संहिता, मनी लेनदेन अधिनियम, '
                  'मीटर ब्याज के जोखिम और स्रोत।\n\n'
                  'सभी राशियाँ रु (नेपाली रुपये) में और साधारण ब्याज (वर्ष '
                  '365 दिन) में गणना की गई हैं।',
            ),
            style: const TextStyle(fontSize: 15, height: 1.55),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const LText('बुझें'),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Emblem(size: 50),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LText(
                'निकासी',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 1),
              LText(
                'खातालाई Excel वा ODF फाइलमा लैजानुहोस्',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FormatOption extends StatelessWidget {
  const _FormatOption({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final String badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: selected ? AppColors.goldSoft : AppColors.paper,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.ink : AppColors.line,
            width: selected ? 1.4 : 0.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: selected ? AppColors.maroon : AppColors.cream,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                icon,
                color: selected ? AppColors.onAccent : AppColors.ink,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LText(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: selected ? AppColors.maroon : AppColors.ink,
                    ),
                  ),
                  SizedBox(height: 2),
                  LText(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: selected ? AppColors.maroon : AppColors.cream,
                borderRadius: BorderRadius.circular(20),
              ),
              child: LText(
                badge,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.onAccent : AppColors.muted,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              size: 21,
              color: selected ? AppColors.maroon : AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetRow extends StatelessWidget {
  const _SheetRow({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 21, color: AppColors.maroon),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LText(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 1),
                LText(
                  detail,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.muted,
                    height: 1.4,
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

class _LastFileCard extends StatelessWidget {
  const _LastFileCard({required this.outcome, required this.onShare});

  final ExportOutcome outcome;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.greenSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.green.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.description_rounded, color: AppColors.green),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LText(
                  'पछिल्लो फाइल',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                LText(
                  outcome.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                LText(
                  '${localizeDigits(outcome.bytes.length ~/ 1024)} KB · '
                  '${formatBs(DateTime.now(), withWeekday: false)}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            tooltip: AppStrings.translate('फेरि सेयर गर्ने'),
            onPressed: onShare,
            icon: const Icon(Icons.ios_share_rounded),
          ),
        ],
      ),
    );
  }
}
