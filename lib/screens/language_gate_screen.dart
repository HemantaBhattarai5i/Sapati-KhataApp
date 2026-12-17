import 'package:flutter/material.dart';

import '../core/app_language.dart';
import '../data/ledger_store.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Shown once, before the ledger, so a first-time user can pick the language
/// they are comfortable with. The choice is remembered in [LedgerStore].
class LanguageGateScreen extends StatelessWidget {
  const LanguageGateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final descriptions = {
      AppLanguage.nepali: AppStrings.tr(
        'नेपाली — गाउँले हिसाबका लागि',
        'Nepali — for everyday village accounts',
        'नेपाली — गाँव के हिसाब के लिए',
      ),
      AppLanguage.english: AppStrings.tr(
        'English — simple and clear',
        'English — simple and clear',
        'English — सरल र स्पष्ट',
      ),
      AppLanguage.hindi: AppStrings.tr(
        'हिन्दी — आसान हिसाब',
        'Hindi — easy to follow',
        'हिन्दी — आसान हिसाब',
      ),
    };

    return Scaffold(
      body: SafeArea(
        child: PageBody(
          padding: const EdgeInsets.fromLTRB(20, 36, 20, 28),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: Emblem(size: 76)),
                const SizedBox(height: 22),
                Text(
                  AppStrings.tr('सापटी खाता', 'Sapati Khata', 'सापटी खाता'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    color: AppColors.maroon,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppStrings.tr(
                    'गाउँले लेनदेनको डिजिटल बही',
                    'A simple digital ledger for village lending',
                    'गाँव के लेन-देन की सरल डिजिटल बही',
                  ),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 34),
                Text(
                  AppStrings.tr(
                    'कृपया आफ्नो भाषा छान्नुहोस्',
                    'Please choose your language',
                    'कृपया अपनी भाषा चुनें',
                  ),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppStrings.tr(
                    'तपाईं यसलाई पछि सेटिङमा बदल्न सक्नुहुन्छ।',
                    'You can change it later in Settings.',
                    'आप इसे बाद में सेटिंग्स में बदल सकते हैं।',
                  ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                SizedBox(height: 18),
                for (final language in AppLanguage.values) ...[
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => store.completeLanguageOnboarding(language),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: AppColors.elevated,
                              child: LText(
                                language.code.toUpperCase(),
                                style: TextStyle(
                                  color: AppColors.ink,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  LText(
                                    language.nativeLabel,
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    descriptions[language] ?? '',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 18),
                Center(
                  child: LText(
                    '१००% अफलाइन • निजी • नि:शुल्क',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
