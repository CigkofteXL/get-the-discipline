import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/gtd_l10n.dart';
import '../../core/theme/app_theme.dart';

class _GuideArticle {
  const _GuideArticle({
    required this.categoryKey,
    required this.readTimeTr,
    required this.readTimeEn,
    required this.titleTr,
    required this.titleEn,
    required this.summaryTr,
    required this.summaryEn,
    required this.pointsTr,
    required this.pointsEn,
    required this.actionStepTr,
    required this.actionStepEn,
    required this.icon,
  });

  final String categoryKey;
  final String readTimeTr;
  final String readTimeEn;
  final String titleTr;
  final String titleEn;
  final String summaryTr;
  final String summaryEn;
  final List<String> pointsTr;
  final List<String> pointsEn;
  final String actionStepTr;
  final String actionStepEn;
  final IconData icon;
}

const List<({String key, String tr, String en})> _kGuideCategories = [
  (key: 'all', tr: 'Tümü', en: 'All'),
  (key: 'emergency', tr: 'Acil Durum', en: 'Emergency'),
  (key: 'system', tr: 'Sistem', en: 'Systems'),
  (key: 'psychology', tr: 'Psikoloji', en: 'Psychology'),
  (key: 'habit', tr: 'Alışkanlık', en: 'Habits'),
];

String _categoryLabelFor(String key, bool isEn) {
  for (final c in _kGuideCategories) {
    if (c.key == key) return isEn ? c.en : c.tr;
  }
  return key;
}

const List<_GuideArticle> _kGuideArticles = [
  _GuideArticle(
    categoryKey: 'emergency',
    readTimeTr: '2 dk',
    readTimeEn: '2 min',
    titleTr: 'Dürtü Dalgasını Atlatma (20 Dakika Kuralı)',
    titleEn: 'Surfing the Urge Wave (The 20-Minute Rule)',
    summaryTr:
        'En şiddetli istek bile sonsuza kadar sürmez; yükselir, zirve yapar ve söner.',
    summaryEn:
        'Even the strongest craving does not last forever; it rises, peaks, and fades.',
    pointsTr: [
      'Dürtü geldiğinde beynin seni "bunu yapmazsan bu his hiç geçmeyecek" diye kandırır. Gerçekte çoğu yoğun dalga 15–20 dakika içinde zayıflar.',
      'O anda "bir daha asla yapmayacağım" diye büyük kararlar almaya çalışma. Sadece "önümüzdeki 20 dakika yapmıyorum" de.',
      'Yatar pozisyonda ve elinde telefonla bekleyerek dürtüyü yenemezsin. Ortamı fiziksel olarak değiştir: ayağa kalk, yüzünü soğuk suyla yıka, odadan çık.',
      'Dürtüyle tartışmaya girme ("bir kere baksam ne olur?" sorusunu cevaplamaya başladığın an pazarlık kaybetmişsindir). Düşünceyi fark et ve hemen başka bir eyleme geç.',
    ],
    pointsEn: [
      'When an urge hits, your brain tricks you into thinking the feeling will never pass. In reality, most intense waves fade within 15–20 minutes.',
      'Do not try to make grand "never again" vows in that moment. Just commit to not acting for the next 20 minutes.',
      'You cannot beat an urge lying in bed with your phone in hand. Change your physical state: stand up, splash cold water on your face, leave the room.',
      'Never negotiate with an urge. The moment you answer "what if I just peek once?", you have already started losing. Notice the thought and switch actions immediately.',
    ],
    actionStepTr:
        'Bir sonraki dürtü anında ekranı kilitle, telefonu masaya bırak ve 10 dakika boyunca başka bir odada bekle.',
    actionStepEn:
        'Next time an urge hits, lock your screen, leave your phone on a desk, and spend 10 minutes in another room.',
    icon: Icons.waves_rounded,
  ),
  _GuideArticle(
    categoryKey: 'system',
    readTimeTr: '3 dk',
    readTimeEn: '3 min',
    titleTr: 'İradeye Güvenme, Kaçış Yollarını Kilitle',
    titleEn: 'Don\'t Rely on Willpower — Lock the Exits',
    summaryTr:
        'Bağımlılıkta irade gün sonunda biter; seni ayakta tutan şey koyduğun sürtünmedir.',
    summaryEn:
        'Willpower runs low by evening; friction is what actually keeps you clean.',
    pointsTr: [
      'Akşam yorgunken ve zihnin dağınıkken irade kasın en zayıf halindedir. Kararı güçlü olduğun gündüz saatlerinde sistem kurarak ver.',
      'İstenmeyen bir davranışa ulaşmak 3 saniye sürüyorsa (tarayıcı açmak, gizli sekme, VPN uygulaması), eninde sonunda o 3 saniyeye yenilirsin.',
      'Sürtünme ekle: tetikleyici hesapları takipten çık, yer imlerini sil, özel site engelleyiciyi veya DNS filtresini aç. Ulaşmayı 3 saniyeden 5 dakikaya çıkardığında çoğu dürtü zaten kırılır.',
      'Kendini "ben iradeli adamım, engellemeye gerek yok" diye test etme. Tetikleyicilere bilerek yaklaşmak güç değil, gereksiz risktir.',
    ],
    pointsEn: [
      'Late at night when you are tired, willpower is at its lowest. Make your decisions while you are sharp by building barriers during the day.',
      'If relapse is 3 seconds away (opening a browser, incognito tab, or VPN), sooner or later those 3 seconds will win.',
      'Add friction: unfollow triggering accounts, remove bookmarks, turn on the local site blocker or DNS filter. Turning 3 seconds into 5 minutes breaks most urges.',
      'Stop testing yourself with "I have strong willpower, I don\'t need blockers." Getting close to triggers is unnecessary risk, not strength.',
    ],
    actionStepTr:
        'Ayarlar → Özel Engelleme Listesi bölümüne seni en çok aşağı çeken 3 siteyi hemen ekle ve yerel engelleyiciyi aç.',
    actionStepEn:
        'Go to Settings → Custom Blocklist, add the top 3 sites that pull you down, and enable the local blocker now.',
    icon: Icons.lock_outline_rounded,
  ),
  _GuideArticle(
    categoryKey: 'system',
    readTimeTr: '2 dk',
    readTimeEn: '2 min',
    titleTr: 'Gece Telefonu Yatağa Sokmama Kuralı',
    titleEn: 'The No-Phone-in-Bed Rule',
    summaryTr:
        'Bozulmaların büyük çoğunluğu gece yalnızken, yorgunken ve ekrana bakarken yaşanır.',
    summaryEn:
        'Most relapses happen late at night when you are alone, tired, and staring at a screen.',
    pointsTr: [
      'Gece yatağa telefonla girdiğinde "5 dakika bakıp yatacağım" sözü neredeyse hiç tutmaz. Uyku geciktikçe oto-kontrol daha da düşer.',
      'Alarm bahanesini bitirmek için ucuz bir masa saati al ya da telefonu yatağından uzanıp alamayacağın bir masada/başka odada şarja tak.',
      'Yatmadan 30 dakika önce ekranı kapatıp kitap okumak, ertesi günün 3 kısa görevini yazmak veya sadece dinlenmek gece krizlerini yarı yarıya azaltır.',
    ],
    pointsEn: [
      'Bringing your phone into bed for "just 5 minutes" almost never stays 5 minutes. As sleep gets delayed, self-control drops sharply.',
      'Kill the alarm excuse: buy a cheap desk clock or charge your phone across the room where you have to get up to reach it.',
      'Putting the screen away 30 minutes before bed to read or write tomorrow\'s 3 tasks cuts nighttime urges in half.',
    ],
    actionStepTr:
        'Bu gece şarj aletini yatağın başından söküp kalkmadan ulaşamayacağın bir yere taşı.',
    actionStepEn:
        'Tonight, unplug your charger from beside your bed and move it somewhere you cannot reach without standing up.',
    icon: Icons.bedtime_outlined,
  ),
  _GuideArticle(
    categoryKey: 'psychology',
    readTimeTr: '3 dk',
    readTimeEn: '3 min',
    titleTr: 'Bozduktan Sonra "Nasılsa Gitti" Tuzağı',
    titleEn: 'The "I Already Messed Up" Trap',
    summaryTr:
        'Tek bir hata serini bitirir ama asıl zararı ardından gelen pes etme döngüsü verir.',
    summaryEn:
        'A single slip resets the counter, but the real damage comes from the binge that follows.',
    pointsTr: [
      'İnsanların çoğu tek bir kaymadan sonra "nasılsa sıfırlandı, yarın/pazartesi baştan başlarım" deyip günlerce üst üste aynı hatayı tekrarlar.',
      'Bir merdivenden tek basamak düştüğünde "nasılsa düştüm" deyip kendini en aşağıya yuvarlamazsın; ayağa kalkıp devam edersin.',
      'Suçluluk ve kendinden nefret etmek seni düzeltmez; aksine kötü hissettirdiği için beynin acıyı uyuşturmak adına tekrar aynı bağımlılığa kaçar.',
      'Hemen soğukkanlı analiz yap: Saat kaçtı? Ne hissediyordun? Hangi uygulama/site tetikledi? Bir dahaki sefere o adımı nasıl kapatacaksın?',
    ],
    pointsEn: [
      'After one slip, most people say "my streak is gone anyway, I\'ll restart Monday" and spiral for days.',
      'If you trip on one step of a staircase, you do not throw yourself down the rest of the stairs — you stand up and keep climbing.',
      'Shame and self-hatred do not fix you; they create pain that drives your brain right back to the habit to numb it.',
      'Run a calm post-mortem: What time was it? What were you feeling? Which app or site triggered it? How will you block that path next time?',
    ],
    actionStepTr:
        'Bozulma yaşarsan aynı dakika sıfırlama kaydını dürüstçe gir, tek bir sebep not et ve günü daha fazla uzatmadan toparlan.',
    actionStepEn:
        'If you slip, log it honestly right away, write one concrete trigger note, and stop the spiral on the spot.',
    icon: Icons.restart_alt_rounded,
  ),
  _GuideArticle(
    categoryKey: 'psychology',
    readTimeTr: '2 dk',
    readTimeEn: '2 min',
    titleTr: 'HALT Kontrolü: Aç, Kızgın, Yalnız, Yorgun',
    titleEn: 'The HALT Check: Hungry, Angry, Lonely, Tired',
    summaryTr:
        'Çoğu zaman istediğin şey o alışkanlık değil; bastırmaya çalıştığın başka bir histir.',
    summaryEn:
        'Most of the time you do not actually want the habit — you are trying to escape an underlying state.',
    pointsTr: [
      'Dürtü geldiğinde kendine 4 kısa soru sor: Aç mıyım? Kızgın/stresli miyim? Yalnız mıyım? Yorgun muyum?',
      'Beyin bu 4 temel ihtiyacı çözmek yerine en hızlı ve ucuz dopamin kaynağına yönelmeyi öğrenmiştir.',
      'Yorgunsan çözüm ekran değil uykudur. Stresliysen çözüm kaçış değil yürüyüş, spor veya sorunu kağıda yazmaktır. Yalnızsan bir arkadaşını ara ya da aile odasına geç.',
      'Asıl ihtiyacı fark edip doğrudan onu karşıladığında dürtünün gücü hızla düşer.',
    ],
    pointsEn: [
      'When an urge strikes, ask four quick questions: Am I Hungry? Angry/stressed? Lonely? Tired?',
      'Your brain has learned to reach for cheap dopamine instead of addressing those four basic needs.',
      'If you are tired, the cure is sleep, not a screen. If stressed, walk, train, or write the problem down. If lonely, call a friend or sit with family.',
      'Once you meet the real need directly, the urge loses most of its pull.',
    ],
    actionStepTr:
        'Akşamları zorlandığında önce "şu an hangisiyim: aç, stresli, yalnız, yorgun?" diye kendine sor.',
    actionStepEn:
        'Whenever evenings feel heavy, pause and ask: "Which one am I right now — hungry, stressed, lonely, or tired?"',
    icon: Icons.psychology_outlined,
  ),
  _GuideArticle(
    categoryKey: 'habit',
    readTimeTr: '3 dk',
    readTimeEn: '3 min',
    titleTr: 'Boşluğu Doldurmak: Yerine Ne Koyacaksın?',
    titleEn: 'Fill the Void: What Replaces the Habit?',
    summaryTr:
        'Kötü bir alışkanlığı sadece kesip yerine boşluk bırakırsan eski alışkanlık geri döner.',
    summaryEn:
        'If you cut a bad habit and leave empty space behind, the old habit will walk right back in.',
    pointsTr: [
      'Günde 1–2 saatini alan bir alışkanlığı bıraktığında elinde büyük bir boşluk ve huzursuzluk kalır. Bu normaldir, beynin yeni dengeye alışıyor.',
      'Sadece "yapmayacağım" hedefi yetmez; "o saatte şunu yapacağım" planı gerekir.',
      'Fiziksel yük boşaltımı (spor, şınav, hızlı yürüyüş), zihinsel odak (ders, yazılım, kitap, beceri öğrenme) ve gerçek sosyal temas en güçlü yedek alışkanlıklardır.',
      'İlk hafta mükemmellik bekleme. Her gün tamamlanabilir 3–4 küçük görev belirleyip düzenli tik atmak, ağır bir program yapıp 2. gün bırakmaktan kat kat iyidir.',
    ],
    pointsEn: [
      'Dropping a habit that took 1–2 hours a day leaves restless empty time. That is normal — your brain is recalibrating.',
      'A "don\'t do X" goal is not enough; you need a clear "at that hour I will do Y" plan.',
      'Physical effort (training, push-ups, brisk walks), deep focus (study, coding, reading), and real social contact are the strongest replacements.',
      'Do not chase perfection in week one. Completing 3–4 realistic daily tasks beats burning out on day two of an extreme schedule.',
    ],
    actionStepTr:
        'Görevler sekmesinde her gün kesinlikle yapabileceğin en fazla 4 temel görev belirle; fazlasını temizle.',
    actionStepEn:
        'In the Tasks tab, keep up to 4 core daily tasks you can realistically complete every single day.',
    icon: Icons.track_changes_rounded,
  ),
  _GuideArticle(
    categoryKey: 'habit',
    readTimeTr: '2 dk',
    readTimeEn: '2 min',
    titleTr: 'Sosyal Medya ve Sonsuz Kaydırmayı Kesme',
    titleEn: 'Breaking Endless Scrolling and Short-Form Feeds',
    summaryTr:
        'Kısa videolar sadece vakit çalmaz; dikkatini dağıtıp diğer bağımlılıkları da tetikler.',
    summaryEn:
        'Short-form feeds do not just steal time; they fracture focus and trigger other bad habits.',
    pointsTr: [
      'Reels, Shorts ve TikTok gibi kısa dikey video akışları, saniyeler içinde yüksek uyarım vererek beyni sürekli yenilik aramaya alıştırır.',
      'Masum başlayan bir kaydırma seansı, algoritma yüzünden dakikalar içinde tetikleyici içeriklere kayabilir.',
      'Gereksiz bildirimlerin tamamını kapat; telefona sadece sen karar verdiğinde gir, o seni çağırdığında değil.',
      'Çok vakit yiyen uygulamaları ana ekrandan kaldırıp tarayıcıdan kullanmak veya yerel site engelleyici listesine eklemek refleksif açılışları büyük ölçüde keser.',
    ],
    pointsEn: [
      'Reels, Shorts, and TikTok deliver rapid hits of novelty that wire your brain for constant stimulation.',
      'An innocent scrolling session can drift into triggering content within minutes thanks to recommendation feeds.',
      'Turn off non-essential notifications so you open your phone by choice, not on command.',
      'Remove time-sink apps from your home screen or add them to your blocker list to stop reflexive opening.',
    ],
    actionStepTr:
        'Ana ekranında refleksle bastığın en dikkat dağıtıcı 2 uygulamayı sil veya gizli bir klasöre taşı.',
    actionStepEn:
        'Remove the 2 most distracting apps from your home screen or hide them inside a deep folder today.',
    icon: Icons.phonelink_erase_rounded,
  ),
];

class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key, this.isEnglish = false});

  final bool isEnglish;

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideArticleSheet extends StatelessWidget {
  const _GuideArticleSheet({
    required this.article,
    required this.isEnglish,
  });

  final _GuideArticle article;
  final bool isEnglish;

  @override
  Widget build(BuildContext context) {
    final l = GtdL10n(isEn: isEnglish);
    final category = _categoryLabelFor(article.categoryKey, isEnglish);
    final readTime = isEnglish ? article.readTimeEn : article.readTimeTr;
    final title = isEnglish ? article.titleEn : article.titleTr;
    final summary = isEnglish ? article.summaryEn : article.summaryTr;
    final points = isEnglish ? article.pointsEn : article.pointsTr;
    final actionStep = isEnglish ? article.actionStepEn : article.actionStepTr;

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      expand: false,
      builder: (ctx, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: GtdColors.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: GtdColors.accentSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      category.toUpperCase(),
                      style: GtdText.label(
                        size: 9.5,
                        color: GtdColors.accent,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l.t('$readTime okuma', '$readTime read'),
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: GtdColors.textMuted,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: GtdColors.textSecondary,
                      size: 20,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: GtdText.display(
                  size: 22,
                  letterSpacing: -0.5,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                summary,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: GtdColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: [
                    ...points.map((point) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              margin: const EdgeInsets.only(top: 7),
                              decoration: const BoxDecoration(
                                color: GtdColors.accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                point,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: GtdColors.textPrimary,
                                  height: 1.6,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: GtdColors.accentSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: GtdColors.accent.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.t('BUGÜN UYGULA', 'APPLY TODAY'),
                            style: GtdText.label(
                              size: 10,
                              color: GtdColors.accent,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            actionStep,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: GtdColors.textPrimary,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GuideScreenState extends State<GuideScreen> {
  String _selectedCategoryKey = 'all';

  void _openArticle(_GuideArticle article) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: GtdColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: GtdColors.borderStrong),
      ),
      builder: (_) => _GuideArticleSheet(
        article: article,
        isEnglish: widget.isEnglish,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEn = widget.isEnglish;
    final l = GtdL10n(isEn: isEn);
    final visible = _selectedCategoryKey == 'all'
        ? _kGuideArticles
        : _kGuideArticles
            .where((a) => a.categoryKey == _selectedCategoryKey)
            .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 108),
      children: [
        GtdSectionHeader(
          title: l.t('REHBER · ÇEVRİMDIŞI', 'GUIDE · OFFLINE'),
        ),
        const SizedBox(height: 6),
        Text(
          l.t(
            'Laf kalabalığı olmadan, dürtü anında ve günlük düzende işe yarayan kısa notlar.',
            'No fluff — short, practical notes for urges and daily discipline.',
          ),
          style: const TextStyle(
            fontSize: 13,
            color: GtdColors.textSecondary,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _kGuideCategories.map((cat) {
              final selected = _selectedCategoryKey == cat.key;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedCategoryKey = cat.key);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color:
                          selected ? GtdColors.textPrimary : GtdColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected
                            ? GtdColors.textPrimary
                            : GtdColors.borderSubtle,
                      ),
                    ),
                    child: Text(
                      isEn ? cat.en : cat.tr,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color:
                            selected ? GtdColors.bg : GtdColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),
        ...visible.map((article) {
          final category = _categoryLabelFor(article.categoryKey, isEn);
          final readTime = isEn ? article.readTimeEn : article.readTimeTr;
          final title = isEn ? article.titleEn : article.titleTr;
          final summary = isEn ? article.summaryEn : article.summaryTr;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: () => _openArticle(article),
              borderRadius: BorderRadius.circular(20),
              child: GtdCard(
                padding: const EdgeInsets.all(18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: GtdColors.accentSoft,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: GtdColors.accent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Icon(
                        article.icon,
                        size: 19,
                        color: GtdColors.accent,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                category.toUpperCase(),
                                style: GtdText.label(
                                  size: 9.5,
                                  color: GtdColors.accent,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '· $readTime',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: GtdColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: GtdColors.textPrimary,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            summary,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: GtdColors.textSecondary,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: GtdColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
