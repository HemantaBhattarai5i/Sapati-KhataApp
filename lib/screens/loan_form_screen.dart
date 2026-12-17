import 'package:flutter/material.dart';

import '../core/app_language.dart';
import '../core/bs_date.dart';
import '../core/nepali_text.dart';
import '../data/ledger_store.dart';
import '../models/loan.dart';
import '../models/loan_calc.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class LoanFormScreen extends StatefulWidget {
  const LoanFormScreen({super.key, this.loan});

  final Loan? loan;

  @override
  State<LoanFormScreen> createState() => _LoanFormScreenState();
}

class _LoanFormScreenState extends State<LoanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _principal;
  late final TextEditingController _rate;
  late final TextEditingController _documentNo;
  late final TextEditingController _collateralNote;
  late final TextEditingController _notes;

  late LoanDirection _direction;
  late DateTime _startDate;
  DateTime? _dueDate;
  late CollateralType _collateral;
  late bool _capInterest;
  bool _saving = false;
  bool _initialized = false;

  bool get _editing => widget.loan != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final loan = widget.loan;
    final settings = LedgerScope.of(context).settings;
    _name = TextEditingController(text: loan?.partyName ?? '');
    _phone = TextEditingController(text: loan?.partyPhone ?? '');
    _principal = TextEditingController(
      text: loan == null ? '' : _plainNumber(loan.principal),
    );
    _rate = TextEditingController(
      text: _plainNumber(loan?.annualRate ?? settings.defaultRate),
    );
    _documentNo = TextEditingController(text: loan?.documentNo ?? '');
    _collateralNote = TextEditingController(text: loan?.collateralNote ?? '');
    _notes = TextEditingController(text: loan?.notes ?? '');
    _direction = loan?.direction ?? LoanDirection.given;
    _startDate = dateOnly(loan?.startDate ?? DateTime.now());
    _dueDate = loan?.dueDate;
    _collateral = loan?.collateral ?? CollateralType.none;
    _capInterest =
        loan?.capInterestAtPrincipal ?? settings.defaultCapInterest;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _principal.dispose();
    _rate.dispose();
    _documentNo.dispose();
    _collateralNote.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final principal = _parse(_principal.text);
    final rate = _parse(_rate.text);
    final preview = _previewLoan(principal, rate);
    final snapshot = calculateLoan(preview);

    return Scaffold(
      appBar: AppBar(
        leading: const IosBackButton(),
        title: LText(_editing ? 'सापटी सम्पादन' : 'नयाँ सापटी'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InfoNote(
                      title: _editing ? 'विवरण सच्याउनुहोस्' : 'सजिलो तरिकाले भर्नुहोस्',
                      text: _editing
                          ? 'पुरानो सापटीको विवरण परिवर्तन गर्नुभयो भने ब्याज र बाँकी रकम स्वतः पुनः गणना हुन्छ।'
                          : 'तारा (*) चिह्न भएका खाली ठाउँ भर्नुहोस्। ब्याज र बाँकी रकम एपले आफै गणना गर्छ।',
                      tone: NoteTone.info,
                    ),
                    const SizedBox(height: 14),
                    SectionCard(
                      title: 'कसको सापटी?',
                      subtitle: 'पैसा दिनुभयो कि लिनुभयो?',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _DirectionOption(
                                  selected:
                                      _direction == LoanDirection.given,
                                  icon: Icons.south_west_rounded,
                                  title: 'मैले दिएको',
                                  subtitle: 'अरूले मलाई तिर्नुपर्ने',
                                  onTap: () => setState(
                                    () => _direction = LoanDirection.given,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _DirectionOption(
                                  selected:
                                      _direction == LoanDirection.taken,
                                  icon: Icons.north_east_rounded,
                                  title: 'मैले लिएको',
                                  subtitle: 'मैले अरूलाई तिर्नुपर्ने',
                                  onTap: () => setState(
                                    () => _direction = LoanDirection.taken,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _name,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: AppStrings.translate(
                                _direction == LoanDirection.given
                                    ? 'ऋणीको नाम *'
                                    : 'साहुको नाम *',
                              ),
                              hintText: AppStrings.translate('जस्तै: कमला दिदी'),
                              prefixIcon: const Icon(
                                Icons.person_outline_rounded,
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return AppStrings.translate('नाम लेख्नुहोस्');
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _phone,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: AppStrings.tr(
                                'फोन नम्बर (वैकल्पिक)',
                                'Phone number (optional)',
                                'फ़ोन नंबर (वैकल्पिक)',
                              ),
                              hintText: '९८४१००००००',
                              prefixIcon: const Icon(Icons.phone_outlined),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SectionCard(
                      title: 'साँवा र ब्याज',
                      subtitle: 'वार्षिक साधारण ब्याज',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _principal,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [DecimalTextInputFormatter()],
                            textInputAction: TextInputAction.next,
                            onChanged: (_) => setState(() {}),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: InputDecoration(
                              labelText: AppStrings.translate('साँवा (रु) *'),
                              hintText: '100000',
                              prefixText:
                                  '${AppStrings.currencySymbol}  ',
                            ),
                            validator: (value) {
                              final parsed = _parse(value ?? '');
                              if (parsed <= 0) {
                                return AppStrings.translate(
                                  'साँवा ० भन्दा बढी हुनुपर्छ',
                                );
                              }
                              return null;
                            },
                          ),
                          SizedBox(height: 7),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: LText(
                              principal > 0
                                  ? amountInWords(principal)
                                  : 'अक्षरमा: —',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.muted,
                                height: 1.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _rate,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [DecimalTextInputFormatter()],
                            textInputAction: TextInputAction.done,
                            onChanged: (_) => setState(() {}),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: InputDecoration(
                              labelText: AppStrings.translate(
                                'वार्षिक ब्याज दर (%) *',
                              ),
                              hintText: '24',
                              suffixText: '%',
                              prefixIcon: const Icon(Icons.percent_rounded),
                            ),
                            validator: (value) {
                              final parsed = _parse(value ?? '');
                              if (parsed < 0) {
                                return AppStrings.translate(
                                  'ब्याजदर ० वा बढी हुनुपर्छ',
                                );
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final preset in const [12.0, 18.0, 24.0, 36.0])
                                ChoiceChip(
                                  label: LText('${localizeDigits(preset.toInt())}%'),
                                  selected: rate == preset,
                                  showCheckmark: false,
                                  onSelected: (_) {
                                    _rate.text = preset.toInt().toString();
                                    setState(() {});
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          LText(
                            rate > 0
                                ? rateExplainer(rate)
                                : 'दर लेख्नुहोस् — जस्तै २४%',
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.45,
                              color: rate > 36
                                  ? AppColors.red
                                  : AppColors.muted,
                              fontWeight: rate > 36
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                          if (rate > 36) ...[
                            const SizedBox(height: 8),
                            const InfoNote(
                              tone: NoteTone.warning,
                              text:
                                  'यो दर सामान्यभन्दा धेरै उच्च छ। कानुनअनुसार जम्मा ब्याज '
                                  'साँवाभन्दा बढी हुन नहुने र चक्रवृद्धि ब्याज निषेध '
                                  'गरिएको छ — स्थानीय कानुनज्ञसँग जाँच्नुहोस्।',
                            ),
                          ],
                          const SizedBox(height: 6),
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            value: _capInterest,
                            onChanged: (value) =>
                                setState(() => _capInterest = value),
                            title: const LText(
                              'ब्याज साँवामा सीमित गर्ने',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: const LText(
                              'देवानी संहिता §४८१ अनुसार जम्मा ब्याज साँवाभन्दा बढी '
                              'नहुने व्यवस्था हो। लामो अवधिको ऋणमा मात्र फरक पर्छ।',
                              style: TextStyle(fontSize: 12.5, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SectionCard(
                      title: 'मिति',
                      subtitle: 'वि.सं. (बिक्रम सम्बत) मा छान्नुहोस्',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          BsDateField(
                            label: 'सुरु मिति *',
                            value: _startDate,
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() {
                                _startDate = value;
                                if (_dueDate != null &&
                                    _dueDate!.isBefore(_startDate)) {
                                  _dueDate = null;
                                }
                              });
                            },
                          ),
                          const SizedBox(height: 12),
                          BsDateField(
                            label: 'फिर्ता मिति / म्याद (नभए खाली)',
                            value: _dueDate,
                            allowClear: true,
                            helper: 'म्याद नाघेपछि एपले रातोमा देखाउँछ।',
                            onChanged: (value) => setState(() => _dueDate = value),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ActionChip(
                                avatar: const Icon(
                                  Icons.add_rounded,
                                  size: 16,
                                ),
                                label: const LText('६ महिना'),
                                onPressed: () => setState(
                                  () => _dueDate = _addMonths(_startDate, 6),
                                ),
                              ),
                              ActionChip(
                                avatar: const Icon(
                                  Icons.add_rounded,
                                  size: 16,
                                ),
                                label: const LText('१ वर्ष'),
                                onPressed: () => setState(
                                  () => _dueDate = _addMonths(_startDate, 12),
                                ),
                              ),
                              ActionChip(
                                avatar: const Icon(
                                  Icons.add_rounded,
                                  size: 16,
                                ),
                                label: const LText('२ वर्ष'),
                                onPressed: () => setState(
                                  () => _dueDate = _addMonths(_startDate, 24),
                                ),
                              ),
                              if (_dueDate != null)
                                ActionChip(
                                  avatar: const Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                  ),
                                  label: const LText('म्याद हटाउने'),
                                  onPressed: () =>
                                      setState(() => _dueDate = null),
                                ),
                            ],
                          ),
                          if (_dueDate != null) ...[
                            SizedBox(height: 10),
                            LText(
                              'अवधि: ${localizeDigits(_dueDate!.difference(_startDate).inDays)} दिन',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SectionCard(
                      title: 'धितो र कागज',
                      subtitle: 'तमसुक, जग्गा, सुन वा जमानी',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DropdownButtonFormField<CollateralType>(
                            initialValue: _collateral,
                            decoration: InputDecoration(
                              labelText: AppStrings.translate('धितोको प्रकार'),
                              prefixIcon: const Icon(Icons.shield_outlined),
                            ),
                            items: [
                              for (final type in CollateralType.values)
                                DropdownMenuItem(
                                  value: type,
                                  child: LText(type.label),
                                ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _collateral = value);
                              }
                            },
                          ),
                          if (_collateral != CollateralType.none) ...[
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _collateralNote,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: AppStrings.translate('धितोको विवरण'),
                                hintText: AppStrings.translate(
                                  'जस्तै: कित्ता नं. १२३, सुनको सिक्री',
                                ),
                                prefixIcon: const Icon(
                                  Icons.description_outlined,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _documentNo,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: AppStrings.translate(
                                'तमसुक / कागज नम्बर',
                              ),
                              hintText: AppStrings.translate('जस्तै: तमसुक ०१'),
                              prefixIcon: const Icon(Icons.numbers_rounded),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _notes,
                            minLines: 2,
                            maxLines: 4,
                            textInputAction: TextInputAction.newline,
                            decoration: InputDecoration(
                              labelText: AppStrings.translate('सम्झना / कैफियत'),
                              hintText: AppStrings.translate(
                                'जस्तै: गाई किन्न लिएको, ब्याज तिरेको विवरण...',
                              ),
                              alignLabelWithHint: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 12),
                    SectionCard(
                      title: 'अहिलेको हिसाब',
                      subtitle: 'आजको मितिसम्म स्वतः गणना',
                      trailing: Icon(
                        Icons.calculate_outlined,
                        color: AppColors.maroon,
                      ),
                      color: AppColors.goldSoft.withValues(alpha: 0.35),
                      borderColor: AppColors.gold,
                      child: principal > 0
                          ? Column(
                              children: [
                                LabelValueRow(
                                  label: 'बितेको दिन',
                                  value:
                                      '${localizeDigits(snapshot.daysElapsed)} दिन',
                                ),
                                LabelValueRow(
                                  label: 'जम्मा ब्याज',
                                  value: formatMoney(snapshot.interestCharged),
                                ),
                                LabelValueRow(
                                  label: 'कुल बाँकी (साँवा + ब्याज)',
                                  value: formatMoney(snapshot.totalDue),
                                  valueColor: AppColors.maroon,
                                  valueStyle: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.maroon,
                                  ),
                                ),
                                LabelValueRow(
                                  label: 'दैनिक ब्याज',
                                  value:
                                      '${formatMoney(snapshot.dailyInterest)} / दिन',
                                ),
                                if (_editing &&
                                    (widget.loan?.payments.isNotEmpty ?? false))
                                  Padding(
                                    padding: EdgeInsets.only(top: 6),
                                    child: LText(
                                      'पहिले तिरेको रकम पनि हिसाबमा समावेश छ।',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ),
                              ],
                            )
                          : LText(
                              'साँवा लेख्नुभएपछि यहाँ ब्याज र बाँकी रकम देखिन्छ।',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.muted,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: StickyBottomBar(
        child: FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: _saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.save_outlined),
          label: LText(_saving ? 'सुरक्षित हुँदै...' : 'सापटी सुरक्षित गर्नुहोस्'),
        ),
      ),
    );
  }

  Loan _previewLoan(double principal, double rate) {
    return Loan(
      id: widget.loan?.id ?? 'preview',
      partyName: _name.text,
      direction: _direction,
      principal: principal,
      annualRate: rate,
      startDate: _startDate,
      dueDate: _dueDate,
      payments: widget.loan?.payments ?? [],
      capInterestAtPrincipal: _capInterest,
      settled: false,
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final principal = _parse(_principal.text);
    final rate = _parse(_rate.text);
    if (_dueDate != null && _dueDate!.isBefore(_startDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: LText('फिर्ता मिति सुरु मितिभन्दा अघि हुन सक्दैन।')),
      );
      return;
    }
    setState(() => _saving = true);
    final store = LedgerScope.of(context);
    final now = DateTime.now();
    final loan = Loan(
      id: widget.loan?.id ?? newId(),
      partyName: _name.text.trim(),
      partyPhone: _phone.text.trim(),
      direction: _direction,
      principal: principal,
      annualRate: rate,
      startDate: _startDate,
      dueDate: _dueDate,
      collateral: _collateral,
      collateralNote: _collateralNote.text.trim(),
      documentNo: _documentNo.text.trim(),
      notes: _notes.text.trim(),
      settled: widget.loan?.settled ?? false,
      capInterestAtPrincipal: _capInterest,
      payments: widget.loan?.payments ?? [],
      createdAt: widget.loan?.createdAt ?? now,
      updatedAt: now,
    );
    try {
      await store.upsertLoan(loan);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: LText(
            _editing ? 'सापटी अद्यावधिक भयो' : 'सापटी सुरक्षित भयो',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: LText('सुरक्षित गर्न सकिएन: $error')),
      );
    }
  }

  double _parse(String value) {
    final text = toAsciiDigits(value).trim();
    if (text.isEmpty) return 0;
    return double.tryParse(text) ?? 0;
  }

  String _plainNumber(num value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toString();
  }

  DateTime _addMonths(DateTime date, int months) {
    final target = DateTime(date.year, date.month + months, 1);
    final lastDay = DateTime(target.year, target.month + 1, 0).day;
    final day = date.day > lastDay ? lastDay : date.day;
    return DateTime(target.year, target.month, day);
  }
}

class _DirectionOption extends StatelessWidget {
  const _DirectionOption({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: selected ? AppColors.goldSoft : AppColors.paper,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.ink : AppColors.line,
            width: selected ? 1.4 : 0.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: selected ? AppColors.maroon : AppColors.muted),
            const SizedBox(height: 7),
            LText(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.maroon : AppColors.ink,
              ),
            ),
            SizedBox(height: 2),
            LText(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
