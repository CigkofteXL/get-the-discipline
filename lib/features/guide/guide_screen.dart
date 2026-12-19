import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_l10n.dart';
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

  String get readTime => AppL10n.isEnglish ? readTimeEn : readTimeTr;
  String get title => AppL10n.isEnglish ? titleEn : titleTr;
  String get summary => AppL10n.isEnglish ? summaryEn : summaryTr;
  List<String> get points => AppL10n.isEnglish ? pointsEn : pointsTr;
  String get actionStep => AppL10n.isEnglish ? actionStepEn : actionStepTr;
}

const List<String> _kGuideCategoryKeys = [
  'all',
  'emergency',
  'system',
  'psychology',
  'habit',
];

String _guideCategoryLabel(String key) {
  switch (key) {
    case 'emergency':
      return AppL10n.t('Acil Durum', 'Emergency');
    case 'system':
      return AppL10n.t('Sistem', 'System');
    case 'psychology':
      return AppL10n.t('Psikoloji', 'Psychology');
    case 'habit':
      return AppL10n.t('Alışkanlık', 'Habits');
    default:
      return AppL10n.t('Tümü', 'All');
  }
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
      'When an urge hits, your brain tricks you into thinking the discomfort will never end. In reality, most intense waves subside within 15–20 minutes.',
      'Do not try to commit to "never again" in that moment. Only commit to: "I am not doing it for the next 20 minutes."',
      'You cannot beat an urge while lying down with a phone in your hand. Change your physical state: stand up, splash cold water on your face, leave the room.',
      'Never negotiate with an urge ("what is the harm in just one peek?"). The moment you debate it, you have already lost. Notice the thought and immediately switch to physical action.',
    ],
    actionStepTr:
        'Bir sonraki dürtü anında ekranı kilitle, telefonu masaya bırak ve 10 dakika boyunca başka bir odada bekle.',
    actionStepEn:
        'The next time an urge strikes, lock your screen, leave your phone on a desk, and spend 10 minutes in another room.',
    icon: Icons.waves_rounded,
  ),
  _GuideArticle(
    categoryKey: 'system',
    readTimeTr: '3 dk',
    readTimeEn: '3 min',
    titleTr: 'İradeye Güvenme, Kaçış Yollarını Kilitle',
    titleEn: 'Don’t Rely on Willpower — Lock the Escape Routes',
    summaryTr:
        'Bağımlılıkta irade gün sonunda biter; seni ayakta tutan şey koyduğun sürtünmedir.',
    summaryEn:
        'Willpower drains by the end of the day; friction is what keeps you standing.',
    pointsTr: [
      'Akşam yorgunken ve zihnin dağınıkken irade kasın en zayıf halindedir. Kararı güçlü olduğun gündüz saatlerinde sistem kurarak ver.',
      'İstenmeyen bir davranışa ulaşmak 3 saniye sürüyorsa (tarayıcı açmak, gizli sekme, VPN uygulaması), eninde sonunda o 3 saniyeye yenilirsin.',
      'Sürtünme ekle: tetikleyici hesapları takipten çık, yer imlerini sil, özel site engelleyiciyi veya DNS filtresini aç. Ulaşmayı 3 saniyeden 5 dakikaya çıkardığında çoğu dürtü zaten kırılır.',
      'Kendini "ben iradeli adamım, engellemeye gerek yok" diye test etme. Tetikleyicilere bilerek yaklaşmak güç değil, gereksiz risktir.',
    ],
    pointsEn: [
      'When you are tired and scattered at night, your willpower is at its lowest. Make the decision during the day by building barriers while your head is clear.',
      'If reaching an unwanted habit takes 3 seconds (opening a browser, incognito tab, or VPN app), those 3 seconds will eventually win.',
      'Add friction: unfollow triggering accounts, delete bookmarks, turn on the local site blocker or DNS filter. Stretching access from 3 seconds to 5 minutes kills most urges.',
      'Do not test yourself by saying "I have strong willpower, I do not need blockers." Walking near triggers on purpose is not strength; it is unnecessary risk.',
    ],
    actionStepTr:
        'Ayarlar → Özel Engelleme Listesi bölümüne seni en çok aşağı çeken 3 siteyi hemen ekle ve yerel engelleyiciyi aç.',
    actionStepEn:
        'Open Settings → Custom Blocklist, add the 3 sites that pull you down most, and switch on the local blocker right now.',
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
      'Taking your phone to bed with "just 5 minutes" almost never stays 5 minutes. The later you stay up, the faster self-control drops.',
      'End the alarm excuse: buy a cheap desk clock or charge your phone across the room where you cannot reach it from bed.',
      'Shutting screens down 30 minutes before sleep to read, write tomorrow’s 3 tasks, or simply unwind cuts late-night crises in half.',
    ],
    actionStepTr:
        'Bu gece şarj aletini yatağın başından söküp kalkmadan ulaşamayacağın bir yere taşı.',
    actionStepEn:
        'Tonight, unplug your charger next to your bed and move it somewhere you have to stand up to reach.',
    icon: Icons.bedtime_outlined,
  ),
  _GuideArticle(
    categoryKey: 'psychology',
    readTimeTr: '3 dk',
    readTimeEn: '3 min',
    titleTr: 'Bozduktan Sonra "Nasılsa Gitti" Tuzağı',
    titleEn: 'Avoiding the "What-the-Hell" Binge Trap',
    summaryTr:
        'Tek bir hata serini bitirir ama asıl zararı ardından gelen pes etme döngüsü verir.',
    summaryEn:
        'One slip ends a streak, but the real damage comes from the binge that follows.',
    pointsTr: [
      'İnsanların çoğu tek bir kaymadan sonra "nasılsa sıfırlandı, yarın/pazartesi baştan başlarım" deyip günlerce üst üste aynı hatayı tekrarlar.',
      'Bir merdivenden tek basamak düştüğünde "nasılsa düştüm" deyip kendini en aşağıya yuvarlamazsın; ayağa kalkıp devam edersin.',
      'Suçluluk ve kendinden nefret etmek seni düzeltmez; aksine kötü hissettirdiği için beynin acıyı uyuşturmak adına tekrar aynı bağımlılığa kaçar.',
      'Hemen soğukkanlı analiz yap: Saat kaçtı? Ne hissediyordun? Hangi uygulama/site tetikledi? Bir dahaki sefere o adımı nasıl kapatacaksın?',
    ],
    pointsEn: [
      'After a single slip, many people think "the streak is gone anyway, I will restart Monday" and repeat the mistake for days.',
      'If you trip on one step of a staircase, you do not throw yourself down the rest of the stairs. You stand up and keep climbing.',
      'Shame and self-hatred do not fix the habit; they create emotional pain that pushes your brain right back into the same escape.',
      'Run a calm post-mortem immediately: What time was it? What were you feeling? Which app or site opened the door? How will you block that step next time?',
    ],
    actionStepTr:
        'Bozulma yaşarsan aynı dakika sıfırlama kaydını dürüstçe gir, tek bir sebep not et ve günü daha fazla uzatmadan toparlan.',
    actionStepEn:
        'If a slip happens, log the reset honestly right away, write one clear lesson, and recover immediately without extending the damage.',
    icon: Icons.restart_alt_rounded,
  ),
  _GuideArticle(
    categoryKey: 'psychology',
    readTimeTr: '2 dk',
    readTimeEn: '2 min',
    titleTr: 'HALT Kontrolü: Aç, Kızgın, Yalnız, Yorgun',
    titleEn: 'HALT Check: Hungry, Angry, Lonely, Tired',
    summaryTr:
        'Çoğu zaman istediğin şey o alışkanlık değil; bastırmaya çalıştığın başka bir histir.',
    summaryEn:
        'Most of the time you do not want the habit — you want relief from an underlying state.',
    pointsTr: [
      'Dürtü geldiğinde kendine 4 kısa soru sor: Aç mıyım? Kızgın/stresli miyim? Yalnız mıyım? Yorgun muyum?',
      'Beyin bu 4 temel ihtiyacı çözmek yerine en hızlı ve ucuz dopamin kaynağına yönelmeyi öğrenmiştir.',
      'Yorgunsan çözüm ekran değil uykudur. Stresliysen çözüm kaçış değil yürüyüş, spor veya sorunu kağıda yazmaktır. Yalnızsan bir arkadaşını ara ya da aile odasına geç.',
      'Asıl ihtiyacı fark edip doğrudan onu karşıladığında dürtünün gücü hızla düşer.',
    ],
    pointsEn: [
      'When a craving hits, ask four quick questions: Am I Hungry? Angry/stressed? Lonely? Tired?',
      'Your brain learned to reach for cheap dopamine instead of solving those four basic needs.',
      'If you are tired, the cure is sleep — not a screen. If stressed, walk, train, or write the problem down. If lonely, call a friend or step into a shared room.',
      'Once you name and address the real need, the urge loses most of its grip.',
    ],
    actionStepTr:
        'Akşamları zorlandığında önce "şu an hangisiyim: aç, stresli, yalnız, yorgun?" diye kendine sor.',
    actionStepEn:
        'Tonight, before reacting to any craving, ask yourself: "Which one am I right now — hungry, stressed, lonely, or tired?"',
    icon: Icons.psychology_outlined,
  ),
  _GuideArticle(
    categoryKey: 'habit',
    readTimeTr: '3 dk',
    readTimeEn: '3 min',
    titleTr: 'Boşluğu Doldurmak: Yerine Ne Koyacaksın?',
    titleEn: 'Filling the Void: What Will Replace It?',
    summaryTr:
        'Kötü bir alışkanlığı sadece kesip yerine boşluk bırakırsan eski alışkanlık geri döner.',
    summaryEn:
        'If you cut a bad habit and leave empty space behind, the old habit walks right back in.',
    pointsTr: [
      'Günde 1–2 saatini alan bir alışkanlığı bıraktığında elinde büyük bir boşluk ve huzursuzluk kalır. Bu normaldir, beynin yeni dengeye alışıyor.',
      'Sadece "yapmayacağım" hedefi yetmez; "o saatte şunu yapacağım" planı gerekir.',
      'Fiziksel yük boşaltımı (spor, şınav, hızlı yürüyüş), zihinsel odak (ders, yazılım, kitap, beceri öğrenme) ve gerçek sosyal temas en güçlü yedek alışkanlıklardır.',
      'İlk hafta mükemmellik bekleme. Her gün tamamlanabilir 3–4 küçük görev belirleyip düzenli tik atmak, ağır bir program yapıp 2. gün bırakmaktan kat kat iyidir.',
    ],
    pointsEn: [
      'Quitting a habit that consumed 1–2 hours a day leaves an uncomfortable void. That restlessness is normal — your brain is recalibrating.',
      '"I will not do X" is not enough. You need "at that hour, I will do Y."',
      'Physical output (training, push-ups, brisk walks), deep mental focus (studying, coding, reading), and real social contact are the strongest replacements.',
      'Do not aim for perfection in week one. Completing 3–4 realistic daily tasks consistently beats designing an extreme routine and quitting on day two.',
    ],
    actionStepTr:
        'Görevler sekmesinde her gün kesinlikle yapabileceğin en fazla 4 temel görev belirle; fazlasını temizle.',
    actionStepEn:
        'In the Tasks tab, keep at most 4 core daily tasks you can realistically finish every single day, and trim the rest.',
    icon: Icons.track_changes_rounded,
  ),
  _GuideArticle(
    categoryKey: 'habit',
    readTimeTr: '2 dk',
    readTimeEn: '2 min',
    titleTr: 'Sosyal Medya ve Sonsuz Kaydırmayı Kesme',
    titleEn: 'Breaking Endless Scrolling & Short-Form Feeds',
    summaryTr:
        'Kısa videolar sadece vakit çalmaz; dikkatini dağıtıp diğer bağımlılıkları da tetikler.',
    summaryEn:
        'Short-form feeds do not just steal time — they shred focus and trigger other relapses.',
    pointsTr: [
      'Reels, Shorts ve TikTok gibi kısa dikey video akışları, saniyeler içinde yüksek uyarım vererek beyni sürekli yenilik aramaya alıştırır.',
      'Masum başlayan bir kaydırma seansı, algoritma yüzünden dakikalar içinde tetikleyici içeriklere kayabilir.',
      'Gereksiz bildirimlerin tamamını kapat; telefona sadece sen karar verdiğinde gir, o seni çağırdığında değil.',
      'Çok vakit yiyen uygulamaları ana ekrandan kaldırıp tarayıcıdan kullanmak veya yerel site engelleyici listesine eklemek refleksif açılışları büyük ölçüde keser.',
    ],
    pointsEn: [
      'Reels, Shorts, and TikTok deliver rapid stimulation every few seconds, training your brain to crave constant novelty.',
      'An innocent scrolling session can slide into triggering content within minutes thanks to recommendation algorithms.',
      'Turn off all non-essential notifications; open your phone only when you decide to, not when it summons you.',
      'Removing time-sink apps from your home screen or blocking them with Scheduled Strict Mode breaks the automatic muscle-memory tap.',
    ],
    actionStepTr:
        'Ana ekranında refleksle bastığın en dikkat dağıtıcı 2 uygulamayı sil veya gizli bir klasöre taşı.',
    actionStepEn:
        'Delete or move the 2 most distracting apps you tap on autopilot off your home screen right now.',
    icon: Icons.phonelink_erase_rounded,
  ),
];

class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key});

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideArticleSheet extends StatelessWidget {
  const _GuideArticleSheet({required this.article});

  final _GuideArticle article;

  @override
  Widget build(BuildContext context) {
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
                      _guideCategoryLabel(article.categoryKey).toUpperCase(),
                      style: GtdText.label(
                        size: 9.5,
                        color: GtdColors.accent,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    AppL10n.t(
                      '${article.readTime} okuma',
                      '${article.readTime} read',
                    ),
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
                article.title,
                style: GtdText.display(
                  size: 22,
                  letterSpacing: -0.5,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                article.summary,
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
                    ...article.points.map((point) {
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
                            AppL10n.t('BUGÜN UYGULA', 'APPLY TODAY'),
                            style: GtdText.label(
                              size: 10,
                              color: GtdColors.accent,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            article.actionStep,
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
      builder: (_) => _GuideArticleSheet(article: article),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = _selectedCategoryKey == 'all'
        ? _kGuideArticles
        : _kGuideArticles
            .where((a) => a.categoryKey == _selectedCategoryKey)
            .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 108),
      children: [
        GtdSectionHeader(
          title: AppL10n.t('REHBER · ÇEVRİMDIŞI', 'GUIDE · OFFLINE'),
        ),
        const SizedBox(height: 6),
        Text(
          AppL10n.t(
            'Laf kalabalığı olmadan, dürtü anında ve günlük düzende işe yarayan kısa notlar.',
            'No fluff — short, practical playbooks for urges and daily discipline.',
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
            children: _kGuideCategoryKeys.map((catKey) {
              final selected = _selectedCategoryKey == catKey;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedCategoryKey = catKey);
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
                      _guideCategoryLabel(catKey),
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
                                _guideCategoryLabel(article.categoryKey)
                                    .toUpperCase(),
                                style: GtdText.label(
                                  size: 9.5,
                                  color: GtdColors.accent,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '· ${article.readTime}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: GtdColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            article.title,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: GtdColors.textPrimary,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            article.summary,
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
