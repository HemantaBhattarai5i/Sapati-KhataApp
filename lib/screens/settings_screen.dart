import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../core/app_language.dart';
import '../core/bs_date.dart';
import '../core/nepali_text.dart';
import '../data/ledger_store.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'about_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _name = TextEditingController();
  final _rate = TextEditingController();

  bool _capInterest = false;
  bool _includeSettled = true;
  bool _showAdDates = true;
  AppLanguage _language = AppLanguage.nepali;
  AppThemeMode _themeMode = AppThemeMode.system;
  bool _initialized = false;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final settings = LedgerScope.of(context).settings;
    _name.text = settings.ownerName;
    _rate.text = _plainNumber(settings.defaultRate);
    _capInterest = settings.defaultCapInterest;
    _includeSettled = settings.includeSettledInExport;
    _showAdDates = settings.showAdDates;
    _language = settings.language;
    _themeMode = settings.themeMode;
  }

  @override
  void dispose() {
    _name.dispose();
    _rate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final payments = store.loans.fold<int>(
      0,
      (sum, loan) => sum + loan.payments.length,
    );
    final themeLabels = {
      AppThemeMode.system: AppStrings.tr(
        'फोनअनुसार',
        'System',
        'फोन के अनुसार',
      ),
      AppThemeMode.light: AppStrings.tr('उज्यालो', 'Light', 'प्रकाश'),
      AppThemeMode.dark: AppStrings.tr('अँध्यारो', 'Dark', 'अंधेरा'),
    };

    return Scaffold(
      body: SafeArea(
        child: PageBody(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: ListView(
            children: [
              Row(
                children: [
                  const Emblem(size: 50),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LText(
                          'सेटिङ',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 1),
                        LText(
                          'आफ्नो बही अनुकूल बनाउनुहोस्',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: _busy ? null : () => _apply(announce: true),
                    child: const LText('सुरक्षित'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SectionCard(
                title: AppStrings.tr('रूप', 'Appearance', 'रूप'),
                subtitle: AppStrings.tr(
                  'iOS शैली — उज्यालो, अँध्यारो वा फोनअनुसार',
                  'iOS style — light, dark or follow the phone',
                  'iOS शैली — प्रकाश, अंधेरा या फोन के अनुसार',
                ),
                child: CupertinoSlidingSegmentedControl<AppThemeMode>(
                  groupValue: _themeMode,
                  backgroundColor: AppColors.elevated,
                  thumbColor: isDarkAppearance
                      ? const Color(0xFF636366)
                      : Colors.white,
                  onValueChanged: (value) {
                    if (value == null || value == _themeMode) return;
                    setState(() => _themeMode = value);
                    _apply();
                  },
                  children: {
                    for (final mode in AppThemeMode.values)
                      mode: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          themeLabels[mode] ?? '',
                          style: TextStyle(
                            fontFamily: 'Inter', fontFamilyFallback: ['NotoSansDevanagari'],
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                  },
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'भाषा',
                subtitle: 'एपको भाषा छान्नुहोस्',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CupertinoSlidingSegmentedControl<AppLanguage>(
                      groupValue: _language,
                      backgroundColor: AppColors.elevated,
                      thumbColor: isDarkAppearance
                          ? const Color(0xFF636366)
                          : Colors.white,
                      onValueChanged: (value) {
                        if (value == null || value == _language) return;
                        setState(() => _language = value);
                        _apply();
                      },
                      children: {
                        for (final language in AppLanguage.values)
                          language: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              language.nativeLabel,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontFamilyFallback: [
                                  'NotoSansDevanagari',
                                ],
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                      },
                    ),
                    SizedBox(height: 10),
                    Text(
                      AppStrings.tr(
                        'नेपाली पूरा छ। English र हिन्दी मुख्य पर्दामा उपलब्ध छन्; '
                        'कानुनी पाना नेपालीमै रहन्छ।',
                        'Nepali is complete. English and Hindi cover the main '
                        'screens; the legal notes stay in Nepali.',
                        'नेपाली पूरा है। English और हिन्दी मुख्य स्क्रीन पर उपलब्ध '
                        'हैं; कानूनी पृष्ठ नेपाली में ही रहता है।',
                      ),
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'बहीको नाम',
                subtitle: 'निकासी गरिएको फाइलमा देखिन्छ',
                child: TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _apply(announce: true),
                  decoration: InputDecoration(
                    labelText: AppStrings.translate(
                      'घर / परिवारको नाम (नभए खाली)',
                    ),
                    hintText: AppStrings.translate(
                      'जस्तै: शर्मा परिवार, गाउँ — सिन्धुपाल्चोक',
                    ),
                    prefixIcon: const Icon(Icons.home_outlined),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'पूर्वनिर्धारित ब्याजदर',
                subtitle: 'नयाँ सापटी थप्दा यही दर भरिन्छ',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _rate,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [DecimalTextInputFormatter()],
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _apply(announce: true),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: InputDecoration(
                        labelText: AppStrings.translate('वार्षिक दर (%)'),
                        hintText: '24',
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
                            label: LText('${localizeDigits(preset.toInt())}%'),
                            selected: _parsedRate == preset,
                            showCheckmark: false,
                            onSelected: (_) {
                              _rate.text = preset.toInt().toString();
                              setState(() {});
                              _apply();
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LText(
                      _parsedRate > 0
                          ? rateExplainer(_parsedRate)
                          : 'दर लेख्नुहोस् — जस्तै २४%',
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: _parsedRate > 36
                            ? AppColors.red
                            : AppColors.muted,
                        fontWeight: _parsedRate > 36
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'विकल्प',
                child: Column(
                  children: [
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: _capInterest,
                      onChanged: (value) {
                        setState(() => _capInterest = value);
                        _apply();
                      },
                      title: const LText(
                        'ब्याज साँवामा सीमित गर्ने',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const LText(
                        'मुलुकी देवानी संहिता §४८१ अनुसार जम्मा ब्याज '
                        'साँवाभन्दा बढी नहुने विकल्प।',
                        style: TextStyle(fontSize: 12.5, height: 1.4),
                      ),
                    ),
                    const Divider(),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: _includeSettled,
                      onChanged: (value) {
                        setState(() => _includeSettled = value);
                        _apply();
                      },
                      title: const LText(
                        'निकासीमा चुक्ता खाता राख्ने',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const LText(
                        'पुराना तिरिसकेका सापटी पनि फाइलमा समावेश हुन्छन्।',
                        style: TextStyle(fontSize: 12.5, height: 1.4),
                      ),
                    ),
                    const Divider(),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: _showAdDates,
                      onChanged: (value) {
                        setState(() => _showAdDates = value);
                        _apply();
                      },
                      title: const LText(
                        'वि.सं. सँग ई.सं. मिति देखाउने',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const LText(
                        'कागज वा बैंकमा ई.सं. मिति चाहिएमा काम लाग्छ।',
                        style: TextStyle(fontSize: 12.5, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'डाटा',
                subtitle:
                    '${localizeDigits(store.loans.length)} सापटी · '
                    '${localizeDigits(payments)} भुक्तानी यही फोनमा',
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.backup_outlined),
                      title: const LText(
                        'ब्याकअप (JSON) सेयर गर्ने',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const LText(
                        'सबै सापटी, भुक्तानी र सेटिङ एउटा फाइलमा।',
                        style: TextStyle(fontSize: 12.5, height: 1.4),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _busy ? null : () => _shareBackup(context, store),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.copy_all_outlined),
                      title: const LText(
                        'ब्याकअप कपी गर्ने',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const LText(
                        'JSON क्लिपबोर्डमा राख्नुहोस्, चाहिएपछि फिर्ता ल्याउनुहोस्।',
                        style: TextStyle(fontSize: 12.5, height: 1.4),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _busy ? null : () => _copyBackup(store),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.restore_rounded),
                      title: const LText(
                        'ब्याकअप फिर्ता ल्याउने',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const LText(
                        'JSON टाँसेर पुरानो बही फिर्ता ल्याउनुहोस्।',
                        style: TextStyle(fontSize: 12.5, height: 1.4),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _busy ? null : () => _restoreBackup(context, store),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.auto_awesome_outlined),
                      title: const LText(
                        'नमुना सापटी हेर्ने',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const LText(
                        'तीनवटा उदाहरण थपेर एप चलाएर हेर्नुहोस्।',
                        style: TextStyle(fontSize: 12.5, height: 1.4),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _busy ? null : () => _loadSample(context, store),
                    ),
                    Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.delete_forever_outlined,
                        color: AppColors.red,
                      ),
                      title: LText(
                        'सबै सापटी मेटाउने',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.red,
                        ),
                      ),
                      subtitle: const LText(
                        'यो फोनबाट सबै खाता हट्छ। पहिले ब्याकअप लिनुहोस्।',
                        style: TextStyle(fontSize: 12.5, height: 1.4),
                      ),
                      onTap: _busy ? null : () => _clearAll(context, store),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'जानकारी',
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.gavel_rounded),
                      title: const LText(
                        'कानुन, ब्याज र स्रोत',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const LText(
                        '२४% ब्याज, देवानी संहिता र मिटर ब्याजबारे',
                        style: TextStyle(fontSize: 12.5, height: 1.4),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AboutScreen(),
                        ),
                      ),
                    ),
                    const Divider(),
                    const ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.phone_android_rounded),
                      title: LText(
                        'सापटी खाता · संस्करण १.०',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: LText(
                        'पूर्ण रूपमा अफलाइन · डाटा यही फोनमा मात्र',
                        style: TextStyle(fontSize: 12.5, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const InfoNote(
                tone: NoteTone.info,
                text:
                    'यो एपले साधारण ब्याज (actual/365) मात्र गणना गर्छ। '
                    'ब्याज साँवामा जोडेर चक्रवृद्धि गर्दैन। कानुनी विवादमा '
                    'स्थानीय कानुनज्ञसँग सल्लाह लिनुहोस्।',
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  double get _parsedRate {
    final text = toAsciiDigits(_rate.text).trim();
    return double.tryParse(text) ?? 0;
  }

  String _plainNumber(num value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toString();
  }

  Future<void> _apply({bool announce = false}) async {
    final rate = _parsedRate;
    if (rate < 0 || rate > 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: LText('ब्याजदर ० देखि १०० बीच राख्नुहोस्।')),
      );
      return;
    }
    final store = LedgerScope.of(context);
    setState(() => _busy = true);
    await store.updateSettings(
      store.settings.copyWith(
        ownerName: _name.text.trim(),
        defaultRate: rate,
        defaultCapInterest: _capInterest,
        includeSettledInExport: _includeSettled,
        showAdDates: _showAdDates,
        language: _language,
        themeMode: _themeMode,
      ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (announce) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: LText('सेटिङ सुरक्षित भयो')),
      );
    }
  }

  Future<void> _shareBackup(BuildContext context, LedgerStore store) async {
    final now = DateTime.now();
    final bytes = Uint8List.fromList(utf8.encode(store.backupJson()));
    final fileName = 'Sapati-Khata-Backup-${formatAd(now)}.json';
    final size = MediaQuery.sizeOf(context);
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              name: fileName,
              mimeType: 'application/json',
            ),
          ],
          fileNameOverrides: [fileName],
          subject: fileName,
          text: AppStrings.tr(
            'सापटी खाता ब्याकअप — ${formatBs(now, withWeekday: false)}',
            'Sapati Khata backup — ${formatBs(now, withWeekday: false)}',
            'सापटी खाता बैकअप — ${formatBs(now, withWeekday: false)}',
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
        SnackBar(content: LText('ब्याकअप सेयर गर्न सकिएन: $error')),
      );
    }
  }

  Future<void> _copyBackup(LedgerStore store) async {
    await Clipboard.setData(ClipboardData(text: store.backupJson()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: LText(
          AppStrings.tr(
            'ब्याकअप क्लिपबोर्डमा कपी भयो',
            'Backup copied to the clipboard',
            'बैकअप क्लिपबोर्ड में कॉपी हुआ',
          ),
        ),
      ),
    );
  }

  Future<void> _restoreBackup(
    BuildContext context,
    LedgerStore store,
  ) async {
    final controller = TextEditingController();
    final jsonText = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const LText('ब्याकअप फिर्ता ल्याउने'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const LText(
                'यहाँ JSON टाँस्नुहोस् वा क्लिपबोर्डबाट ल्याउनुहोस्। '
                'अहिलेको बही यसले प्रतिस्थापन गर्नेछ।',
                style: TextStyle(fontSize: 13.5, height: 1.45),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: controller,
                minLines: 5,
                maxLines: 9,
                decoration: InputDecoration(
                  hintText: '{"app":"sapati_khata", ...}',
                  border: const OutlineInputBorder(),
                  labelText: AppStrings.translate('ब्याकअप JSON'),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () async {
                    final data = await Clipboard.getData(Clipboard.kTextPlain);
                    if (data?.text != null) {
                      controller.text = data!.text!;
                    }
                  },
                  icon: const Icon(Icons.content_paste_rounded, size: 18),
                  label: const LText('क्लिपबोर्डबाट टाँस्ने'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const LText('रद्द'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const LText('फिर्ता ल्याउने'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (jsonText == null || jsonText.trim().isEmpty) return;
    try {
      final count = await store.restoreBackupJson(jsonText);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: LText(
            AppStrings.trArgs(
              '{0} सापटी फिर्ता ल्याइयो',
              'Restored {0} loans',
              [localizeDigits(count)],
            ),
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: LText(
            AppStrings.trArgs(
              'ब्याकअप पढ्न सकिएन: {0}',
              'Could not read the backup: {0}',
              ['$error'],
            ),
          ),
        ),
      );
    }
  }

  Future<void> _loadSample(BuildContext context, LedgerStore store) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const LText('नमुना सापटी थप्ने?'),
        content: Text(
          store.loans.isEmpty
              ? AppStrings.tr(
                  'तीनवटा उदाहरण सापटी थपिन्छन्, जसलाई पछि मेटाउन सकिन्छ।',
                  'Three sample loans will be added; you can delete them later.',
                  'तीन नमूना उधार जुड़ेंगे, जिन्हें बाद में मिटा सकते हैं।',
                )
              : AppStrings.trArgs(
                  'अहिले भएका {0} सापटी हटेर नमुना सापटी थपिन्छन्। '
                      'पहिले ब्याकअप लिनुहोस्।',
                  'The current {0} loans will be replaced by sample loans. '
                      'Take a backup first.',
                  [localizeDigits(store.loans.length)],
                  hindiText:
                      'अभी के {0} उधार हटकर नमूना उधार जुड़ेंगे। '
                      'पहले बैकअप लें।',
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const LText('रद्द'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const LText('थप्ने'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await store.loadSampleData();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: LText('नमुना सापटी थपियो')),
    );
  }

  Future<void> _clearAll(BuildContext context, LedgerStore store) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const LText('सबै सापटी मेटाउने?'),
        content: Text(
          AppStrings.trArgs(
            '{0} सापटी र तिनका सबै भुक्तानी स्थायी रूपमा मेटिन्छन्। '
                'यो फेरि फर्काउन सकिँदैन।\n\n'
                'पहिले "ब्याकअप (JSON) सेयर गर्ने" प्रयोग गर्नुहोस्।',
            '{0} loans and all their payments will be permanently deleted. '
                'This cannot be undone.\n\n'
                'Use "Share backup (JSON)" first.',
            [localizeDigits(store.loans.length)],
            hindiText:
                '{0} उधार और उनके सभी भुगतान स्थायी रूप से मिट जाएँगे। '
                'इसे वापस नहीं लाया जा सकता।\n\n'
                'पहले "बैकअप (JSON) साझा करें" का उपयोग करें।',
          ),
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
            child: const LText('सबै मेटाउने'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await store.clearAll();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: LText('सबै सापटी मेटियो')),
    );
  }
}
