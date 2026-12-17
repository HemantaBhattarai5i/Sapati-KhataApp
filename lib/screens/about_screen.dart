import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../ui/theme.dart';
import '../ui/widgets.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const IosBackButton(),
        title: const LText('कानुन, ब्याज र स्रोत'),
      ),
      body: SafeArea(
        child: PageBody(
          child: ListView(
            children: [
              SectionCard(
                color: AppColors.goldSoft.withValues(alpha: 0.4),
                borderColor: AppColors.gold,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Emblem(size: 58),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LText(
                            'सापटी खाता',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          LText(
                            'गाउँले लेनदेनको डिजिटल बही',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const LText(
                            'साहु र ऋणी दुवैले बुझ्ने सरल हिसाब, नेपाली '
                            'मिति र कागजी निकासी। पूर्ण रूपमा अफलाइन।',
                            style: TextStyle(fontSize: 13.5, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const _BodyCard(
                title: 'यो एप किन बनाइयो?',
                children: [
                  _Paragraph(
                    'नेपालका गाउँघरमा सापटी दिने–लिने काम आज पनि '
                    'तमसुक, साक्षी र औंठाछापसँगै चल्छ। तर ब्याजको हिसाब '
                    'प्रायः कापीको कुनामा वा मनमा रहन्छ। वर्षौंपछि '
                    '"कति तिरियो, कति बाँकी" भन्ने विवाद हुने गरेको छ।',
                  ),
                  _Paragraph(
                    'यो एपले नाम, साँवा, वार्षिक दर, सुरु मिति र फिर्ता '
                    'मिति राखेर ब्याज र बाँकी रकम आफै गणना गर्छ। '
                    'हरेक भुक्तानी रेकर्ड हुन्छ र आवश्यक पर्दा Excel वा '
                    'ODF फाइलमा निकासी गर्न सकिन्छ।',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: '२४% ब्याजको सरल हिसाब',
                subtitle: 'वार्षिक साधारण ब्याज · चक्रवृद्धि होइन',
                child: Column(
                  children: [
                    const LabelValueRow(
                      label: 'साँवा',
                      value: 'रु १,००,०००',
                      showDivider: true,
                    ),
                    const LabelValueRow(
                      label: 'वार्षिक दर',
                      value: '२४%',
                      showDivider: true,
                    ),
                    LabelValueRow(
                      label: 'वर्षको ब्याज',
                      value: 'रु २४,०००',
                      valueColor: AppColors.maroon,
                      valueStyle: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.maroon,
                      ),
                      showDivider: true,
                    ),
                    const LabelValueRow(
                      label: 'महिनाको ब्याज',
                      value: 'रु २,०००',
                      showDivider: true,
                    ),
                    const LabelValueRow(
                      label: 'दिनको ब्याज (३६५ दिन)',
                      value: 'रु ६५.७५',
                      showDivider: true,
                    ),
                    const LabelValueRow(
                      label: 'प्रति सय मासिक',
                      value: 'रु २.००',
                      showDivider: true,
                    ),
                    const SizedBox(height: 8),
                    const InfoNote(
                      tone: NoteTone.info,
                      title: 'गणना सूत्र',
                      text:
                          'ब्याज = साँवा × वार्षिक दर × बितेको दिन ÷ ३६५। '
                          'तिरेको रकम पहिले ब्याजमा, त्यसपछि साँवामा जम्मा '
                          'हुन्छ। यसैले ब्याज मात्र तिर्दा साँवा घट्दैन।',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const _BodyCard(
                title: 'कानुनी आधार',
                children: [
                  _Point(
                    icon: Icons.menu_book_rounded,
                    title: 'मुलुकी देवानी संहिता, २०७४ — दफा ४७४–४९२',
                    body:
                        'तमसुक (ऋण कागज) र ऋणको व्यवस्था गर्छ। दफा ४७८ '
                        'अनुसार पक्षहरूले ब्याजदर तोक्न सक्छन्।',
                  ),
                  _Point(
                    icon: Icons.balance_rounded,
                    title: 'दफा ४८१ — ब्याज साँवामा सीमित',
                    body:
                        'जम्मा ब्याज साँवाभन्दा बढी हुन नपाउने व्यवस्था '
                        'छ। लामो अवधिको ऋणमा यो सीमा महत्त्वपूर्ण हुन्छ। '
                        'एपमा "ब्याज साँवामा सीमित" विकल्पले यही लागू गर्छ।',
                  ),
                  _Point(
                    icon: Icons.block_rounded,
                    title: 'चक्रवृद्धि ब्याज सामान्यतया निषेध',
                    body:
                        'व्यक्तिगत/उपभोक्ता ऋणमा ब्याजमा ब्याज जोड्ने '
                        'अभ्यास कानुनले रोक्छ। यो एपले कहिल्यै चक्रवृद्धि '
                        'गणना गर्दैन।',
                  ),
                  _Point(
                    icon: Icons.schedule_rounded,
                    title: 'हक दाबीको अवधि',
                    body:
                        'ऋणको हक दाबी गर्ने म्याद सामान्यतया १० वर्ष '
                        'मानिन्छ। म्याद नाघ्नुअघि लिखित माग वा नवीकरण '
                        'गर्नु उचित हुन्छ।',
                  ),
                  _Point(
                    icon: Icons.badge_outlined,
                    title: 'मनी लेनदेन ऐन, २०२५ (१९७८)',
                    body:
                        'नाफाका लागि ऋण दिने व्यक्ति स्थानीय तहमा दर्ता '
                        'हुनुपर्छ। दर्ता नगरी उच्च ब्याज लिनु गैरकानुनी '
                        'मिटर ब्याज मानिन्छ।',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const _BodyCard(
                title: 'चलनचल्तीका ऋणका किसिम',
                children: [
                  _Point(
                    icon: Icons.diamond_outlined,
                    title: 'कपाली',
                    body:
                        'सुन, चाँदी वा गहना धितो राखेर लिने सापटी। साहुले '
                        'गहना आफ्नो जिम्मामा राख्छ। गहनाको तौल र विवरण '
                        'लिखित रूपमा राख्नुहोस्।',
                  ),
                  _Point(
                    icon: Icons.landscape_outlined,
                    title: 'दृष्टि बन्धक',
                    body:
                        'जग्गा–घरको धितो राख्ने तर भोगचलन ऋणीसँगै रहने '
                        'किसिम। लिखित तमसुक र वडा/मालपोत प्रमाणीकरण '
                        'महत्त्वपूर्ण हुन्छ।',
                  ),
                  _Point(
                    icon: Icons.agriculture_outlined,
                    title: 'भोग बन्धक',
                    body:
                        'धितोको जग्गा साहुले भोगचलन गरेर ब्याजबापत फाइदा '
                        'लिने परम्परागत किसिम। आज यसलाई लिखित सम्झौता र '
                        'उचित मूल्यांकनसहित मात्र प्रयोग गर्नुपर्छ।',
                  ),
                  _Point(
                    icon: Icons.gavel_outlined,
                    title: 'लाखबन्धक',
                    body:
                        'निश्चित रकम र अवधिका लागि जग्गा धितो राख्ने '
                        'किसिम। अवधिभित्र नतिरे धितो जाने जस्ता कडा सर्त '
                        'राख्नुअघि कानुनज्ञसँग जाँच्नुहोस्; सबै सर्त '
                        'कानुनसम्मत हुनुपर्छ।',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const _BodyCard(
                title: 'मिटर ब्याजबाट बच्न',
                children: [
                  _Paragraph(
                    'मासिक ३–१०% ब्याज, ब्याजमा ब्याज, जग्गा–घरको कागज '
                    'राखी दबाब दिने, र लिखित कागज नराख्ने अभ्यास मिटर '
                    'ब्याजका मुख्य लक्षण हुन्। यस्तो ऋणले परिवारको '
                    'जमिन र घर नै जान सक्छ।',
                  ),
                  InfoNote(
                    tone: NoteTone.warning,
                    title: 'तीनवटा सुरक्षित बानी',
                    text:
                        '१) हरेक सापटीको लिखित तमसुक राख्नुहोस्। '
                        '२) हरेक भुक्तानीको रसिद वा एपमा प्रविष्टि राख्नुहोस्। '
                        '३) ब्याजदर, म्याद र धितो स्पष्ट लेख्नुहोस्।',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const _BodyCard(
                title: 'एपको गणना विधि',
                children: [
                  _Paragraph(
                    'साधारण ब्याज, वास्तविक दिन ÷ ३६५। कुनै पनि बिन्दुमा '
                    'ब्याज साँवामा जोडिँदैन, त्यसैले चक्रवृद्धि हुँदैन। '
                    'भुक्तानी पहिले त्यतिबेलासम्म जम्मा भएको ब्याजमा, '
                    'त्यसपछि साँवामा लगाइन्छ।',
                  ),
                  _Paragraph(
                    'मिति वि.सं. (बिक्रम सम्बत) मा छानिन्छ र फोनमा ई.सं. '
                    'मा सुरक्षित हुन्छ। निकासी फाइलमा दुवै मिति देखिन्छ।',
                  ),
                  _Paragraph(
                    'सबै डाटा यही फोनको स्थानीय भण्डारणमा रहन्छ; कुनै '
                    'सर्भर वा इन्टरनेट चाहिँदैन।',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'स्रोतहरू',
                subtitle: 'थप पढ्न वा कानुनज्ञसँग जाँच्न',
                child: Column(
                  children: [
                    _SourceTile(
                      title: 'नेपाल कानुन आयोग',
                      detail: 'मुलुकी देवानी संहिता, २०७४',
                      url: 'https://lawcommission.gov.np/',
                    ),
                    const Divider(),
                    _SourceTile(
                      title: 'Common Law Chambers',
                      detail: 'Money Lending and Interest Rate Law in Nepal',
                      url: 'https://www.commonlawchambers.com/',
                    ),
                    const Divider(),
                    _SourceTile(
                      title: 'Mijar Law Associates',
                      detail: 'Tamasuk and Loan Agreement Rules',
                      url: 'https://mijarlaw.com/',
                    ),
                    const Divider(),
                    _SourceTile(
                      title: 'Alpine Law Associates',
                      detail: 'Borrowing and Lending Law in Nepal',
                      url: 'https://alpinelaw.com.np/',
                    ),
                    const Divider(),
                    _SourceTile(
                      title: 'नेपाल राष्ट्र बैंक',
                      detail: 'ब्याजदर, वित्तीय साक्षरता र निर्देशन',
                      url: 'https://www.nrb.org.np/',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const InfoNote(
                tone: NoteTone.legal,
                title: 'महत्त्वपूर्ण',
                text:
                    'यहाँ दिइएको जानकारी सामान्य बुझाइका लागि मात्र हो; '
                    'कानुनी सल्लाह होइन। ठूलो रकम, धितो वा विवादको '
                    'अवस्थामा स्थानीय कानुनज्ञ वा सम्बन्धित निकायसँग '
                    'सल्लाह लिनुहोस्।',
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}

class _BodyCard extends StatelessWidget {
  const _BodyCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _Paragraph extends StatelessWidget {
  const _Paragraph(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return LText(
      text,
      style: const TextStyle(fontSize: 14.5, height: 1.62),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.goldSoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: AppColors.maroon),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LText(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                ),
              ),
              SizedBox(height: 2),
              LText(
                body,
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppColors.muted,
                  height: 1.55,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.title,
    required this.detail,
    required this.url,
  });

  final String title;
  final String detail;
  final String url;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => _open(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(Icons.link_rounded, size: 20, color: AppColors.maroon),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LText(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  LText(
                    detail,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.open_in_new_rounded,
              size: 17,
              color: AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: LText('लिङ्क खोल्न सकिएन।')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: LText('लिङ्क खोल्न सकिएन।')),
        );
      }
    }
  }
}
