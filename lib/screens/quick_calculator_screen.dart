import 'package:flutter/material.dart';

import '../core/app_language.dart';
import '../core/bs_date.dart';
import '../core/nepali_text.dart';
import '../models/loan.dart';
import '../models/loan_calc.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// A no-commitment calculator for the question people ask most often:
/// "if I borrow this much at this rate, how much will it become?"
///
/// It reuses the same simple-interest engine as the ledger, so the preview
/// always matches what a saved loan would show.
class QuickCalculatorScreen extends StatefulWidget {
  const QuickCalculatorScreen({super.key});

  @override
  State<QuickCalculatorScreen> createState() => _QuickCalculatorScreenState();
}

class _QuickCalculatorScreenState extends State<QuickCalculatorScreen> {
  final _principal = TextEditingController(text: '100000');
  final _rate = TextEditingController(text: '24');

  DateTime _start = dateOnly(DateTime.now());
  DateTime _asOf = dateOnly(DateTime.now());
  bool _cap = false;

  @override
  void dispose() {
    _principal.dispose();
    _rate.dispose();
    super.dispose();
  }

  double _parse(String value) {
    final text = toAsciiDigits(value).trim();
    if (text.isEmpty) return 0;
    return double.tryParse(text) ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final principal = _parse(_principal.text);
    final rate = _parse(_rate.text);
    final snapshot = calculateLoan(
      Loan(
        id: 'calculator',
        partyName: '',
        principal: principal,
        annualRate: rate,
        startDate: _start,
        capInterestAtPrincipal: _cap,
      ),
      asOf: _asOf,
      capInterestAtPrincipal: _cap,
    );

    return Scaffold(
      appBar: AppBar(
        leading: const IosBackButton(),
        title: LText('छिटो हिसाब'),
      ),
      body: SafeArea(
        child: PageBody(
          child: ListView(
            children: [
              InfoNote(
                title: AppStrings.tr('कागज नचाहिने हिसाब', 'No paperwork'),
                text: AppStrings.tr(
                  'साँवा, दर र अवधि हालेर ब्याज हेर्नुहोस्। यहाँ केही सुरक्षित हुँदैन।',
                  'Enter a principal, rate and period to preview the interest. '
                      'Nothing is saved.',
                  'मूलधन, दर और अवधि डालकर ब्याज देखें। यहाँ कुछ भी सहेजा नहीं जाता।',
                ),
                tone: NoteTone.info,
              ),
              const SizedBox(height: 14),
              SectionCard(
                title: AppStrings.tr('रकम र दर', 'Amount and rate'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _principal,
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
                        labelText: AppStrings.tr(
                          'साँवा (रु)',
                          'Principal (Rs)',
                          'मूलधन (रु)',
                        ),
                        prefixText: '${AppStrings.currencySymbol}  ',
                      ),
                    ),
                    if (principal > 0) ...[
                      SizedBox(height: 5),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Text(
                          amountInWords(principal),
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.muted,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    TextField(
                      controller: _rate,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [DecimalTextInputFormatter()],
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: InputDecoration(
                        labelText: AppStrings.tr(
                          'वार्षिक दर (%)',
                          'Annual rate (%)',
                          'वार्षिक दर (%)',
                        ),
                        suffixText: '%',
                        prefixIcon: const Icon(Icons.percent_rounded),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final preset in const [12.0, 18.0, 24.0, 36.0])
                          ChoiceChip(
                            label: Text('${localizeDigits(preset.toInt())}%'),
                            selected: rate == preset,
                            showCheckmark: false,
                            onSelected: (_) {
                              _rate.text = preset.toInt().toString();
                              setState(() {});
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      rate > 0
                          ? rateExplainer(rate)
                          : AppStrings.tr(
                              'दर लेख्नुहोस् — जस्तै २४%',
                              'Enter a rate — e.g. 24%',
                              'दर लिखें — जैसे 24%',
                            ),
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: rate > 36 ? AppColors.red : AppColors.muted,
                        fontWeight: rate > 36
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: AppStrings.tr('अवधि', 'Period', 'अवधि'),
                subtitle: AppStrings.tr(
                  'मिति वि.सं. मा छान्नुहोस्',
                  'Choose dates in Bikram Sambat',
                  'तिथि वि.सं. में चुनें',
                ),
                child: Column(
                  children: [
                    BsDateField(
                      label: AppStrings.tr(
                        'सुरु मिति',
                        'Start date',
                        'शुरू तिथि',
                      ),
                      value: _start,
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _start = value;
                            if (_asOf.isBefore(_start)) _asOf = _start;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    BsDateField(
                      label: AppStrings.tr(
                        'कति सम्मको हिसाब?',
                        'Calculate up to',
                        'किस तिथि तक?',
                      ),
                      value: _asOf,
                      onChanged: (value) {
                        if (value != null) setState(() => _asOf = value);
                      },
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final months in const [6, 12, 24])
                          ActionChip(
                            label: Text(
                              months == 6
                                  ? AppStrings.tr(
                                      '६ महिना',
                                      '6 months',
                                      '6 महीने',
                                    )
                                  : months == 12
                                  ? AppStrings.tr(
                                      '१ वर्ष',
                                      '1 year',
                                      '1 साल',
                                    )
                                  : AppStrings.tr(
                                      '२ वर्ष',
                                      '2 years',
                                      '2 साल',
                                    ),
                            ),
                            onPressed: () => setState(() {
                              final target = DateTime(
                                _start.year,
                                _start.month + months,
                                _start.day,
                              );
                              _asOf = dateOnly(target);
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: _cap,
                      onChanged: (value) => setState(() => _cap = value),
                      title: Text(
                        AppStrings.tr(
                          'ब्याज साँवामा सीमित गर्ने',
                          'Cap interest at principal',
                          'ब्याज मूलधन तक सीमित',
                        ),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        AppStrings.tr(
                          'देवानी संहिता §४८१ जस्तै: जम्मा ब्याज साँवाभन्दा बढी नहुने।',
                          'Like Civil Code §481: total interest never exceeds '
                              'the principal.',
                          'देवानी संहिता §481 जैसे: कुल ब्याज मूलधन से अधिक नहीं।',
                        ),
                        style: const TextStyle(fontSize: 12.5, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12),
              SectionCard(
                title: AppStrings.tr('नतिजा', 'Result', 'परिणाम'),
                subtitle: AppStrings.tr(
                  'साधारण ब्याज, दिन ÷ ३६५',
                  'Simple interest, days ÷ 365',
                  'साधारण ब्याज, दिन ÷ 365',
                ),
                color: AppColors.goldSoft.withValues(alpha: 0.35),
                borderColor: AppColors.gold,
                child: principal <= 0
                    ? Text(
                        AppStrings.tr(
                          'साँवा लेख्नुभएपछि यहाँ नतिजा देखिन्छ।',
                          'Enter a principal to see the result here.',
                          'मूलधन लिखने पर यहाँ परिणाम दिखेगा।',
                        ),
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.muted,
                        ),
                      )
                    : Column(
                        children: [
                          LabelValueRow(
                            label: AppStrings.tr(
                              'बितेको दिन',
                              'Days elapsed',
                              'बीते दिन',
                            ),
                            value: AppStrings.tr(
                              '${localizeDigits(snapshot.daysElapsed)} दिन',
                              '${localizeDigits(snapshot.daysElapsed)} days',
                              '${localizeDigits(snapshot.daysElapsed)} दिन',
                            ),
                          ),
                          LabelValueRow(
                            label: AppStrings.tr(
                              'जम्मा ब्याज',
                              'Total interest',
                              'कुल ब्याज',
                            ),
                            value: formatMoney(snapshot.interestCharged),
                          ),
                          LabelValueRow(
                            label: AppStrings.tr(
                              'कुल रकम (साँवा + ब्याज)',
                              'Total (principal + interest)',
                              'कुल राशि (मूलधन + ब्याज)',
                            ),
                            value: formatMoney(snapshot.totalDue),
                            valueColor: AppColors.maroon,
                            valueStyle: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.maroon,
                            ),
                          ),
                          LabelValueRow(
                            label: AppStrings.tr(
                              'दैनिक ब्याज',
                              'Daily interest',
                              'दैनिक ब्याज',
                            ),
                            value: AppStrings.tr(
                              '${formatMoney(snapshot.dailyInterest)} / दिन',
                              '${formatMoney(snapshot.dailyInterest)} / day',
                              '${formatMoney(snapshot.dailyInterest)} / दिन',
                            ),
                          ),
                          LabelValueRow(
                            label: AppStrings.tr(
                              'मासिक ब्याज',
                              'Monthly interest',
                              'मासिक ब्याज',
                            ),
                            value: AppStrings.tr(
                              '${formatMoney(snapshot.monthlyInterest)} / महिना',
                              '${formatMoney(snapshot.monthlyInterest)} / month',
                              '${formatMoney(snapshot.monthlyInterest)} / महीना',
                            ),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 14),
              const InfoNote(
                tone: NoteTone.legal,
                text:
                    'यो हिसाब साधारण ब्याज (actual/365) मा आधारित छ। '
                    'चक्रवृद्धि ब्याज लगाइएको छैन। ठूलो रकम वा धितोको हकमा '
                    'कानुनज्ञसँग सल्लाह लिनुहोस्।',
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}
