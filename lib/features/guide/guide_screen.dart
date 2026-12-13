import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';

class _GuideArticle {
  const _GuideArticle({
    required this.category,
    required this.readTime,
    required this.title,
    required this.summary,
    required this.points,
    required this.actionStep,
    required this.icon,
  });

  final String category;
  final String readTime;
  final String title;
  final String summary;
  final List<String> points;
  final String actionStep;
  final IconData icon;
}

const List<String> _kGuideCategories = [
  'Tümü',
  'Acil Durum',
  'Sistem',
  'Psikoloji',
  'Alışkanlık',
];

const List<_GuideArticle> _kGuideArticles = [
  _GuideArticle(
    category: 'Acil Durum',
    readTime: '2 dk',
    title: 'Dürtü Dalgasını Atlatma (20 Dakika Kuralı)',
    summary: 'En şiddetli istek bile sonsuza kadar sürmez; yükselir, zirve yapar ve söner.',
    points: [
      'Dürtü geldiğinde beynin seni "bunu yapmazsan bu his hiç geçmeyecek" diye kandırır. Gerçekte çoğu yoğun dalga 15–20 dakika içinde zayıflar.',
      'O anda "bir daha asla yapmayacağım" diye büyük kararlar almaya çalışma. Sadece "önümüzdeki 20 dakika yapmıyorum" de.',
      'Yatar pozisyonda ve elinde telefonla bekleyerek dürtüyü yenemezsin. Ortamı fiziksel olarak değiştir: ayağa kalk, yüzünü soğuk suyla yıka, odadan çık.',
      'Dürtüyle tartışmaya girme ("bir kere baksam ne olur?" sorusunu cevaplamaya başladığın an pazarlık kaybetmişsindir). Düşünceyi fark et ve hemen başka bir eyleme geç.',
    ],
    actionStep: 'Bir sonraki dürtü anında ekranı kilitle, telefonu masaya bırak ve 10 dakika boyunca başka bir odada bekle.',
    icon: Icons.waves_rounded,
  ),
  _GuideArticle(
    category: 'Sistem',
    readTime: '3 dk',
    title: 'İradeye Güvenme, Kaçış Yollarını Kilitle',
    summary: 'Bağımlılıkta irade gün sonunda biter; seni ayakta tutan şey koyduğun sürtünmedir.',
    points: [
      'Akşam yorgunken ve zihnin dağınıkken irade kasın en zayıf halindedir. Kararı güçlü olduğun gündüz saatlerinde sistem kurarak ver.',
      'İstenmeyen bir davranışa ulaşmak 3 saniye sürüyorsa (tarayıcı açmak, gizli sekme, VPN uygulaması), eninde sonunda o 3 saniyeye yenilirsin.',
      'Sürtünme ekle: tetikleyici hesapları takipten çık, yer imlerini sil, özel site engelleyiciyi veya DNS filtresini aç. Ulaşmayı 3 saniyeden 5 dakikaya çıkardığında çoğu dürtü zaten kırılır.',
      'Kendini "ben iradeli adamım, engellemeye gerek yok" diye test etme. Tetikleyicilere bilerek yaklaşmak güç değil, gereksiz risktir.',
    ],
    actionStep: 'Ayarlar → Özel Engelleme Listesi bölümüne seni en çok aşağı çeken 3 siteyi hemen ekle ve yerel engelleyiciyi aç.',
    icon: Icons.lock_outline_rounded,
  ),
  _GuideArticle(
    category: 'Sistem',
    readTime: '2 dk',
    title: 'Gece Telefonu Yatağa Sokmama Kuralı',
    summary: 'Bozulmaların büyük çoğunluğu gece yalnızken, yorgunken ve ekrana bakarken yaşanır.',
    points: [
      'Gece yatağa telefonla girdiğinde "5 dakika bakıp yatacağım" sözü neredeyse hiç tutmaz. Uyku geciktikçe oto-kontrol daha da düşer.',
      'Alarm bahanesini bitirmek için ucuz bir masa saati al ya da telefonu yatağından uzanıp alamayacağın bir masada/başka odada şarja tak.',
      'Yatmadan 30 dakika önce ekranı kapatıp kitap okumak, ertesi günün 3 kısa görevini yazmak veya sadece dinlenmek gece krizlerini yarı yarıya azaltır.',
    ],
    actionStep: 'Bu gece şarj aletini yatağın başından söküp kalkmadan ulaşamayacağın bir yere taşı.',
    icon: Icons.bedtime_outlined,
  ),
  _GuideArticle(
    category: 'Psikoloji',
    readTime: '3 dk',
    title: 'Bozduktan Sonra "Nasılsa Gitti" Tuzağı',
    summary: 'Tek bir hata serini bitirir ama asıl zararı ardından gelen pes etme döngüsü verir.',
    points: [
      'İnsanların çoğu tek bir kaymadan sonra "nasılsa sıfırlandı, yarın/pazartesi baştan başlarım" deyip günlerce üst üste aynı hatayı tekrarlar.',
      'Bir merdivenden tek basamak düştüğünde "nasılsa düştüm" deyip kendini en aşağıya yuvarlamazsın; ayağa kalkıp devam edersin.',
      'Suçluluk ve kendinden nefret etmek seni düzeltmez; aksine kötü hissettirdiği için beynin acıyı uyuşturmak adına tekrar aynı bağımlılığa kaçar.',
      'Hemen soğukkanlı analiz yap: Saat kaçtı? Ne hissediyordun? Hangi uygulama/site tetikledi? Bir dahaki sefere o adımı nasıl kapatacaksın?',
    ],
    actionStep: 'Bozulma yaşarsan aynı dakika sıfırlama kaydını dürüstçe gir, tek bir sebep not et ve günü daha fazla uzatmadan toparlan.',
    icon: Icons.restart_alt_rounded,
  ),
  _GuideArticle(
    category: 'Psikoloji',
    readTime: '2 dk',
    title: 'HALT Kontrolü: Aç, Kızgın, Yalnız, Yorgun',
    summary: 'Çoğu zaman istediğin şey o alışkanlık değil; bastırmaya çalıştığın başka bir histir.',
    points: [
      'Dürtü geldiğinde kendine 4 kısa soru sor: Aç mıyım? Kızgın/stresli miyim? Yalnız mıyım? Yorgun muyum?',
      'Beyin bu 4 temel ihtiyacı çözmek yerine en hızlı ve ucuz dopamin kaynağına yönelmeyi öğrenmiştir.',
      'Yorgunsan çözüm ekran değil uykudur. Stresliysen çözüm kaçış değil yürüyüş, spor veya sorunu kağıda yazmaktır. Yalnızsan bir arkadaşını ara ya da aile odasına geç.',
      'Asıl ihtiyacı fark edip doğrudan onu karşıladığında dürtünün gücü hızla düşer.',
    ],
    actionStep: 'Akşamları zorlandığında önce "şu an hangisiyim: aç, stresli, yalnız, yorgun?" diye kendine sor.',
    icon: Icons.psychology_outlined,
  ),
  _GuideArticle(
    category: 'Alışkanlık',
    readTime: '3 dk',
    title: 'Boşluğu Doldurmak: Yerine Ne Koyacaksın?',
    summary: 'Kötü bir alışkanlığı sadece kesip yerine boşluk bırakırsan eski alışkanlık geri döner.',
    points: [
      'Günde 1–2 saatini alan bir alışkanlığı bıraktığında elinde büyük bir boşluk ve huzursuzluk kalır. Bu normaldir, beynin yeni dengeye alışıyor.',
      'Sadece "yapmayacağım" hedefi yetmez; "o saatte şunu yapacağım" planı gerekir.',
      'Fiziksel yük boşaltımı (spor, şınav, hızlı yürüyüş), zihinsel odak (ders, yazılım, kitap, beceri öğrenme) ve gerçek sosyal temas en güçlü yedek alışkanlıklardır.',
      'İlk hafta mükemmellik bekleme. Her gün tamamlanabilir 3–4 küçük görev belirleyip düzenli tik atmak, ağır bir program yapıp 2. gün bırakmaktan kat kat iyidir.',
    ],
    actionStep: 'Görevler sekmesinde her gün kesinlikle yapabileceğin en fazla 4 temel görev belirle; fazlasını temizle.',
    icon: Icons.track_changes_rounded,
  ),
  _GuideArticle(
    category: 'Alışkanlık',
    readTime: '2 dk',
    title: 'Sosyal Medya ve Sonsuz Kaydırmayı Kesme',
    summary: 'Kısa videolar sadece vakit çalmaz; dikkatini dağıtıp diğer bağımlılıkları da tetikler.',
    points: [
      'Reels, Shorts ve TikTok gibi kısa dikey video akışları, saniyeler içinde yüksek uyarım vererek beyni sürekli yenilik aramaya alıştırır.',
      'Masum başlayan bir kaydırma seansı, algoritma yüzünden dakikalar içinde tetikleyici içeriklere kayabilir.',
      'Gereksiz bildirimlerin tamamını kapat; telefona sadece sen karar verdiğinde gir, o seni çağırdığında değil.',
      'Çok vakit yiyen uygulamaları ana ekrandan kaldırıp tarayıcıdan kullanmak veya yerel site engelleyici listesine eklemek refleksif açılışları büyük ölçüde keser.',
    ],
    actionStep: 'Ana ekranında refleksle bastığın en dikkat dağıtıcı 2 uygulamayı sil veya gizli bir klasöre taşı.',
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
                      article.category.toUpperCase(),
                      style: GtdText.label(
                        size: 9.5,
                        color: GtdColors.accent,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${article.readTime} okuma',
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
                            'BUGÜN UYGULA',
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
  String _selectedCategory = 'Tümü';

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
    final visible = _selectedCategory == 'Tümü'
        ? _kGuideArticles
        : _kGuideArticles
            .where((a) => a.category == _selectedCategory)
            .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 108),
      children: [
        const GtdSectionHeader(
          title: 'REHBER · ÇEVRİMDIŞI',
        ),
        const SizedBox(height: 6),
        const Text(
          'Laf kalabalığı olmadan, dürtü anında ve günlük düzende işe yarayan kısa notlar.',
          style: TextStyle(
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
              final selected = _selectedCategory == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedCategory = cat);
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
                      cat,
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
                                article.category.toUpperCase(),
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
