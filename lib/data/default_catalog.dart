import '../models/play_record.dart';

class VenuePreset {
  const VenuePreset({
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    this.isOnline = false,
  });

  final String name;
  final GameCategory category;
  final double latitude;
  final double longitude;
  final bool isOnline;
}

class MachineCatalogItem {
  const MachineCatalogItem({
    required this.name,
    required this.maker,
    required this.category,
  });

  final String name;
  final String maker;
  final GameCategory category;

  String get displayLabel => maker.isEmpty ? name : '$name（$maker）';

  Map<String, dynamic> toJson() => {
        'name': name,
        'maker': maker,
        'category': category.key,
      };

  factory MachineCatalogItem.fromJson(Map<String, dynamic> json) =>
      MachineCatalogItem(
        name: (json['name'] as String? ?? '').trim(),
        maker: (json['maker'] as String? ?? '').trim(),
        category: GameCategoryX.fromKey(json['category'] as String?),
      );
}

class ParticipantCatalogItem {
  const ParticipantCatalogItem({
    required this.name,
    required this.subtitle,
    required this.category,
  });

  final String name;
  final String subtitle;
  final GameCategory category;

  String get displayLabel => subtitle.isEmpty ? name : '$name（$subtitle）';

  Map<String, dynamic> toJson() => {
        'name': name,
        'subtitle': subtitle,
        'category': category.key,
      };

  factory ParticipantCatalogItem.fromJson(Map<String, dynamic> json) =>
      ParticipantCatalogItem(
        name: (json['name'] as String? ?? '').trim(),
        subtitle: (json['subtitle'] as String? ?? '').trim(),
        category: GameCategoryX.fromKey(json['category'] as String?),
      );
}

/// Factual bundled offline catalog (venues with coordinates, popular machine
/// titles, and major racing participants). Updated optionally from static JSON.
class DefaultCatalog {
  DefaultCatalog._();

  static const String catalogVersion = '2026.12';

  static const List<VenuePreset> publicVenues = [
    // JRA 10 Racecourses + major WINS & NAR
    VenuePreset(name: '東京競馬場', category: GameCategory.horseRacing, latitude: 35.6629, longitude: 139.4852),
    VenuePreset(name: '中山競馬場', category: GameCategory.horseRacing, latitude: 35.7259, longitude: 139.9614),
    VenuePreset(name: '京都競馬場', category: GameCategory.horseRacing, latitude: 34.9067, longitude: 135.7248),
    VenuePreset(name: '阪神競馬場', category: GameCategory.horseRacing, latitude: 34.7795, longitude: 135.3627),
    VenuePreset(name: '中京競馬場', category: GameCategory.horseRacing, latitude: 35.0664, longitude: 136.9896),
    VenuePreset(name: '札幌競馬場', category: GameCategory.horseRacing, latitude: 43.0764, longitude: 141.3248),
    VenuePreset(name: '函館競馬場', category: GameCategory.horseRacing, latitude: 41.7819, longitude: 140.7736),
    VenuePreset(name: '福島競馬場', category: GameCategory.horseRacing, latitude: 37.7661, longitude: 140.4803),
    VenuePreset(name: '新潟競馬場', category: GameCategory.horseRacing, latitude: 37.9499, longitude: 139.1856),
    VenuePreset(name: '小倉競馬場', category: GameCategory.horseRacing, latitude: 33.8384, longitude: 130.8757),
    VenuePreset(name: '大井競馬場（TCK）', category: GameCategory.horseRacing, latitude: 35.5931, longitude: 139.7408),
    VenuePreset(name: '川崎競馬場', category: GameCategory.horseRacing, latitude: 35.5303, longitude: 139.7089),
    VenuePreset(name: '船橋競馬場', category: GameCategory.horseRacing, latitude: 35.6897, longitude: 139.9949),
    VenuePreset(name: '浦和競馬場', category: GameCategory.horseRacing, latitude: 35.8551, longitude: 139.6695),
    VenuePreset(name: 'ウインズ新宿', category: GameCategory.horseRacing, latitude: 35.6892, longitude: 139.7043),
    VenuePreset(name: 'ウインズ後楽園', category: GameCategory.horseRacing, latitude: 35.7061, longitude: 139.7524),
    VenuePreset(name: 'ウインズ梅田', category: GameCategory.horseRacing, latitude: 34.7031, longitude: 135.5023),
    VenuePreset(name: 'ウインズ難波', category: GameCategory.horseRacing, latitude: 34.6615, longitude: 135.5008),
    VenuePreset(name: 'ネット投票（即PAT等）', category: GameCategory.horseRacing, latitude: 0, longitude: 0, isOnline: true),

    // Boat Race all 24 stadiums
    VenuePreset(name: 'ボートレース桐生', category: GameCategory.boatRace, latitude: 36.4167, longitude: 139.2981),
    VenuePreset(name: 'ボートレース戸田', category: GameCategory.boatRace, latitude: 35.8047, longitude: 139.6562),
    VenuePreset(name: 'ボートレース江戸川', category: GameCategory.boatRace, latitude: 35.7016, longitude: 139.8511),
    VenuePreset(name: 'ボートレース平和島', category: GameCategory.boatRace, latitude: 35.5878, longitude: 139.7406),
    VenuePreset(name: 'ボートレース多摩川', category: GameCategory.boatRace, latitude: 35.6562, longitude: 139.4981),
    VenuePreset(name: 'ボートレース浜名湖', category: GameCategory.boatRace, latitude: 34.6962, longitude: 137.5597),
    VenuePreset(name: 'ボートレース蒲郡', category: GameCategory.boatRace, latitude: 34.8195, longitude: 137.2044),
    VenuePreset(name: 'ボートレース常滑', category: GameCategory.boatRace, latitude: 34.8962, longitude: 136.8323),
    VenuePreset(name: 'ボートレース津', category: GameCategory.boatRace, latitude: 34.6887, longitude: 136.5177),
    VenuePreset(name: 'ボートレース三国', category: GameCategory.boatRace, latitude: 36.2248, longitude: 136.1742),
    VenuePreset(name: 'ボートレースびわこ', category: GameCategory.boatRace, latitude: 35.0226, longitude: 135.8648),
    VenuePreset(name: 'ボートレース住之江', category: GameCategory.boatRace, latitude: 34.6094, longitude: 135.4757),
    VenuePreset(name: 'ボートレース尼崎', category: GameCategory.boatRace, latitude: 34.7254, longitude: 135.3947),
    VenuePreset(name: 'ボートレース鳴門', category: GameCategory.boatRace, latitude: 34.1837, longitude: 134.6143),
    VenuePreset(name: 'ボートレース丸亀', category: GameCategory.boatRace, latitude: 34.3007, longitude: 133.7905),
    VenuePreset(name: 'ボートレース児島', category: GameCategory.boatRace, latitude: 34.4472, longitude: 133.8165),
    VenuePreset(name: 'ボートレース宮島', category: GameCategory.boatRace, latitude: 34.3125, longitude: 132.3036),
    VenuePreset(name: 'ボートレース徳山', category: GameCategory.boatRace, latitude: 34.0273, longitude: 131.8381),
    VenuePreset(name: 'ボートレース下関', category: GameCategory.boatRace, latitude: 34.0067, longitude: 131.0033),
    VenuePreset(name: 'ボートレース若松', category: GameCategory.boatRace, latitude: 33.8962, longitude: 130.7681),
    VenuePreset(name: 'ボートレース芦屋', category: GameCategory.boatRace, latitude: 33.8834, longitude: 130.6789),
    VenuePreset(name: 'ボートレース福岡', category: GameCategory.boatRace, latitude: 33.5973, longitude: 130.3988),
    VenuePreset(name: 'ボートレース唐津', category: GameCategory.boatRace, latitude: 33.4317, longitude: 130.0112),
    VenuePreset(name: 'ボートレース大村', category: GameCategory.boatRace, latitude: 32.8935, longitude: 129.9538),
    VenuePreset(name: 'テレボート（ネット投票）', category: GameCategory.boatRace, latitude: 0, longitude: 0, isOnline: true),

    // Major Keirin velodromes
    VenuePreset(name: '京王閣競輪場', category: GameCategory.keirin, latitude: 35.6473, longitude: 139.5322),
    VenuePreset(name: '立川競輪場', category: GameCategory.keirin, latitude: 35.7024, longitude: 139.4239),
    VenuePreset(name: '川崎競輪場', category: GameCategory.keirin, latitude: 35.5241, longitude: 139.7145),
    VenuePreset(name: '平塚競輪場', category: GameCategory.keirin, latitude: 35.3292, longitude: 139.3652),
    VenuePreset(name: '大宮競輪場', category: GameCategory.keirin, latitude: 35.9182, longitude: 139.6334),
    VenuePreset(name: '松戸競輪場', category: GameCategory.keirin, latitude: 35.8034, longitude: 139.9145),
    VenuePreset(name: '静岡競輪場', category: GameCategory.keirin, latitude: 34.9718, longitude: 138.4192),
    VenuePreset(name: '名古屋競輪場', category: GameCategory.keirin, latitude: 35.1707, longitude: 136.8548),
    VenuePreset(name: '岸和田競輪場', category: GameCategory.keirin, latitude: 34.4773, longitude: 135.3824),
    VenuePreset(name: '小倉競輪場', category: GameCategory.keirin, latitude: 33.8763, longitude: 130.8924),
    VenuePreset(name: 'ネット投票（KEIRIN.JP等）', category: GameCategory.keirin, latitude: 0, longitude: 0, isOnline: true),

    // Auto Race all 5 circuits
    VenuePreset(name: '川口オートレース場', category: GameCategory.autoRace, latitude: 35.8142, longitude: 139.7144),
    VenuePreset(name: '伊勢崎オートレース場', category: GameCategory.autoRace, latitude: 36.3347, longitude: 139.1731),
    VenuePreset(name: '浜松オートレース場', category: GameCategory.autoRace, latitude: 34.7289, longitude: 137.7176),
    VenuePreset(name: '飯塚オートレース場', category: GameCategory.autoRace, latitude: 33.6352, longitude: 130.6928),
    VenuePreset(name: '山陽オートレース場', category: GameCategory.autoRace, latitude: 34.0419, longitude: 131.1247),
    VenuePreset(name: 'ネット投票（AutoRace.JP）', category: GameCategory.autoRace, latitude: 0, longitude: 0, isOnline: true),

    // Poker default presets
    VenuePreset(name: 'オンラインポーカー', category: GameCategory.poker, latitude: 0, longitude: 0, isOnline: true),
    VenuePreset(name: 'ホームゲーム', category: GameCategory.poker, latitude: 0, longitude: 0, isOnline: true),
  ];

  static const List<MachineCatalogItem> machines = [
    // Popular Smart Slots / A-Type
    MachineCatalogItem(name: 'スマスロ北斗の拳', maker: 'サミー', category: GameCategory.slot),
    MachineCatalogItem(name: 'スマスロ モンキーターンV', maker: '山佐', category: GameCategory.slot),
    MachineCatalogItem(name: 'マイジャグラーV', maker: '北電子', category: GameCategory.slot),
    MachineCatalogItem(name: 'アイムジャグラーEX', maker: '北電子', category: GameCategory.slot),
    MachineCatalogItem(name: 'ファンキージャグラー2', maker: '北電子', category: GameCategory.slot),
    MachineCatalogItem(name: 'ゴーゴージャグラー3', maker: '北電子', category: GameCategory.slot),
    MachineCatalogItem(name: 'ハッピージャグラーV III', maker: '北電子', category: GameCategory.slot),
    MachineCatalogItem(name: 'パチスロ 革命機ヴァルヴレイヴ', maker: 'SANKYO', category: GameCategory.slot),
    MachineCatalogItem(name: 'パチスロ からくりサーカス', maker: 'SANKYO', category: GameCategory.slot),
    MachineCatalogItem(name: 'L戦国乙女4 戦乱に閃く炯眼の軍師', maker: '平和', category: GameCategory.slot),
    MachineCatalogItem(name: 'Lゴッドイーター リザレクション', maker: '山佐', category: GameCategory.slot),
    MachineCatalogItem(name: 'Lパチスロ かぐや様は告らせたい', maker: 'SANKYO', category: GameCategory.slot),
    MachineCatalogItem(name: 'スマスロ モンスターハンターライズ', maker: 'エンターライズ', category: GameCategory.slot),
    MachineCatalogItem(name: 'L ToLOVEるダークネス', maker: '平和', category: GameCategory.slot),
    MachineCatalogItem(name: 'スマスロ バジリスク～甲賀忍法帖～絆2 天膳', maker: 'ユニバーサル', category: GameCategory.slot),
    MachineCatalogItem(name: 'L押忍！番長4', maker: '大都技研', category: GameCategory.slot),
    MachineCatalogItem(name: 'スマスロ 聖闘士星矢 海皇覚醒 CUSTOM EDITION', maker: '三洋', category: GameCategory.slot),
    MachineCatalogItem(name: 'スマスロ 痛いのは嫌なので防御力に極振りしたいと思います。', maker: 'サミー', category: GameCategory.slot),
    MachineCatalogItem(name: 'Lチバリヨ2', maker: 'ネット', category: GameCategory.slot),
    MachineCatalogItem(name: '沖ドキ！GOLD', maker: 'ユニバーサル', category: GameCategory.slot),
    MachineCatalogItem(name: '沖ドキ！BLACK', maker: 'ユニバーサル', category: GameCategory.slot),
    MachineCatalogItem(name: 'パチスロ 甲鉄城のカバネリ', maker: 'サミー', category: GameCategory.slot),
    MachineCatalogItem(name: '新ハナビ', maker: 'ユニバーサル', category: GameCategory.slot),
    MachineCatalogItem(name: 'バーサスリヴァイズ', maker: 'ユニバーサル', category: GameCategory.slot),
    MachineCatalogItem(name: 'パチスロ ディスクアップ2', maker: 'サミー', category: GameCategory.slot),
    MachineCatalogItem(name: 'スマスロ バイオハザード5', maker: 'エンターライズ', category: GameCategory.slot),
    MachineCatalogItem(name: 'L東京喰種', maker: 'スパイキー', category: GameCategory.slot),
    MachineCatalogItem(name: 'スマスロ スーパーブラックジャック', maker: '山佐', category: GameCategory.slot),
    MachineCatalogItem(name: 'L麻雀物語', maker: '平和', category: GameCategory.slot),
    MachineCatalogItem(name: 'L吉宗', maker: '大都技研', category: GameCategory.slot),

    // Popular Pachinko
    MachineCatalogItem(name: '新世紀エヴァンゲリオン～未来への咆哮～', maker: 'ビスティ', category: GameCategory.pachinko),
    MachineCatalogItem(name: 'ぱちんこ シン・エヴァンゲリオン Type レイ', maker: 'ビスティ', category: GameCategory.pachinko),
    MachineCatalogItem(name: 'e Re:ゼロから始める異世界生活 season2', maker: '大都技研', category: GameCategory.pachinko),
    MachineCatalogItem(name: 'e北斗の拳10', maker: 'サミー', category: GameCategory.pachinko),
    MachineCatalogItem(name: 'P大海物語5', maker: '三洋', category: GameCategory.pachinko),
    MachineCatalogItem(name: 'P大海物語5 スペシャル', maker: '三洋', category: GameCategory.pachinko),
    MachineCatalogItem(name: 'PA大海物語5 Withアグネス・ラム', maker: '三洋', category: GameCategory.pachinko),
    MachineCatalogItem(name: 'Pスーパー海物語 IN 沖縄5', maker: '三洋', category: GameCategory.pachinko),
    MachineCatalogItem(name: 'eからくりサーカス2 魔王ver.', maker: 'SANKYO', category: GameCategory.pachinko),
    MachineCatalogItem(name: 'P魔法少女まどか☆マギカ3', maker: '京楽', category: GameCategory.pachinko),
    MachineCatalogItem(name: 'Pフィーバー 機動戦士ガンダムユニコーン 再来', maker: 'SANKYO', category: GameCategory.pachinko),
    MachineCatalogItem(name: 'eフィーバー 炎炎ノ消防隊2', maker: 'SANKYO', category: GameCategory.pachinko),
    MachineCatalogItem(name: 'e 番長 漢の頂', maker: '大都技研', category: GameCategory.pachinko),
    MachineCatalogItem(name: 'P牙狼11～冴島大河～XX', maker: 'サンセイR&D', category: GameCategory.pachinko),
    MachineCatalogItem(name: 'e花の慶次～傾奇一転', maker: 'ニューギン', category: GameCategory.pachinko),
    MachineCatalogItem(name: 'P北斗の拳 暴凶星', maker: 'サミー', category: GameCategory.pachinko),
    MachineCatalogItem(name: 'Pアズールレーン THE ANIMATION 異次元トリガー', maker: '京楽', category: GameCategory.pachinko),
    MachineCatalogItem(name: 'P戦国乙女7 終焉の関ヶ原', maker: '平和', category: GameCategory.pachinko),
    MachineCatalogItem(name: 'e東京喰種', maker: 'ビスティ', category: GameCategory.pachinko),
    MachineCatalogItem(name: 'Pルパン三世 ONE COLLECTION', maker: '平和', category: GameCategory.pachinko),
  ];

  static const List<ParticipantCatalogItem> participants = [
    // JRA Jockeys & notable horses
    ParticipantCatalogItem(name: 'C.ルメール', subtitle: '騎手・JRA', category: GameCategory.horseRacing),
    ParticipantCatalogItem(name: '川田 将雅', subtitle: '騎手・JRA', category: GameCategory.horseRacing),
    ParticipantCatalogItem(name: '戸崎 圭太', subtitle: '騎手・JRA', category: GameCategory.horseRacing),
    ParticipantCatalogItem(name: '武 豊', subtitle: '騎手・JRA', category: GameCategory.horseRacing),
    ParticipantCatalogItem(name: '横山 武史', subtitle: '騎手・JRA', category: GameCategory.horseRacing),
    ParticipantCatalogItem(name: '松山 弘平', subtitle: '騎手・JRA', category: GameCategory.horseRacing),
    ParticipantCatalogItem(name: '坂井 瑠星', subtitle: '騎手・JRA', category: GameCategory.horseRacing),
    ParticipantCatalogItem(name: '鮫島 克駿', subtitle: '騎手・JRA', category: GameCategory.horseRacing),
    ParticipantCatalogItem(name: '岩田 望来', subtitle: '騎手・JRA', category: GameCategory.horseRacing),
    ParticipantCatalogItem(name: '菅原 明良', subtitle: '騎手・JRA', category: GameCategory.horseRacing),
    ParticipantCatalogItem(name: 'M.デムーロ', subtitle: '騎手・JRA', category: GameCategory.horseRacing),
    ParticipantCatalogItem(name: 'J.モレイラ', subtitle: '騎手・短期免許', category: GameCategory.horseRacing),
    ParticipantCatalogItem(name: 'レガレイラ', subtitle: '競走馬・G1', category: GameCategory.horseRacing),
    ParticipantCatalogItem(name: 'ドウデュース', subtitle: '競走馬・G1', category: GameCategory.horseRacing),
    ParticipantCatalogItem(name: 'ダノンデサイル', subtitle: '競走馬・G1', category: GameCategory.horseRacing),
    ParticipantCatalogItem(name: 'アーバンシック', subtitle: '競走馬・G1', category: GameCategory.horseRacing),
    ParticipantCatalogItem(name: 'フォーエバーヤング', subtitle: '競走馬・ダート', category: GameCategory.horseRacing),
    ParticipantCatalogItem(name: 'チェルヴィニア', subtitle: '競走馬・G1', category: GameCategory.horseRacing),

    // Boat Race A1 Racers
    ParticipantCatalogItem(name: '4320 峰 竜太', subtitle: '佐賀・A1', category: GameCategory.boatRace),
    ParticipantCatalogItem(name: '4418 茅原 悠紀', subtitle: '岡山・A1', category: GameCategory.boatRace),
    ParticipantCatalogItem(name: '4238 毒島 誠', subtitle: '群馬・A1', category: GameCategory.boatRace),
    ParticipantCatalogItem(name: '4371 西山 貴浩', subtitle: '福岡・A1', category: GameCategory.boatRace),
    ParticipantCatalogItem(name: '4262 馬場 貴也', subtitle: '滋賀・A1', category: GameCategory.boatRace),
    ParticipantCatalogItem(name: '4444 桐生 順平', subtitle: '埼玉・A1', category: GameCategory.boatRace),
    ParticipantCatalogItem(name: '4024 井口 佳典', subtitle: '三重・A1', category: GameCategory.boatRace),
    ParticipantCatalogItem(name: '3897 白井 英治', subtitle: '山口・A1', category: GameCategory.boatRace),
    ParticipantCatalogItem(name: '3941 池田 浩二', subtitle: '愛知・A1', category: GameCategory.boatRace),
    ParticipantCatalogItem(name: '4502 遠藤 エミ', subtitle: '滋賀・A1', category: GameCategory.boatRace),
    ParticipantCatalogItem(name: '4503 上野 真之介', subtitle: '佐賀・A1', category: GameCategory.boatRace),
    ParticipantCatalogItem(name: '4831 羽野 直也', subtitle: '福岡・A1', category: GameCategory.boatRace),

    // Keirin S-Class
    ParticipantCatalogItem(name: '古性 優作', subtitle: '大阪・SS', category: GameCategory.keirin),
    ParticipantCatalogItem(name: '脇本 雄太', subtitle: '福井・SS', category: GameCategory.keirin),
    ParticipantCatalogItem(name: '郡司 浩平', subtitle: '神奈川・SS', category: GameCategory.keirin),
    ParticipantCatalogItem(name: '眞杉 匠', subtitle: '栃木・SS', category: GameCategory.keirin),
    ParticipantCatalogItem(name: '新山 響平', subtitle: '青森・SS', category: GameCategory.keirin),
    ParticipantCatalogItem(name: '清水 裕友', subtitle: '山口・SS', category: GameCategory.keirin),

    // Auto Race S-Class
    ParticipantCatalogItem(name: '青山 周平', subtitle: '伊勢崎・S1', category: GameCategory.autoRace),
    ParticipantCatalogItem(name: '鈴木 圭一郎', subtitle: '浜松・S1', category: GameCategory.autoRace),
    ParticipantCatalogItem(name: '高橋 貢', subtitle: '伊勢崎・S級', category: GameCategory.autoRace),
    ParticipantCatalogItem(name: '荒尾 聡', subtitle: '飯塚・S級', category: GameCategory.autoRace),
  ];
}
