import 'dart:convert';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

const double kGridStep = 0.5;
const double kWallThick = 0.16;

double snapGrid(double v) => (v / kGridStep).round() * kGridStep;

enum FloorPattern { wood, tile, stone, grass }

class FloorStyle {
  final String id;
  final String label;
  final Color base;
  final Color alt;
  final FloorPattern pattern;

  const FloorStyle({
    required this.id,
    required this.label,
    required this.base,
    required this.alt,
    required this.pattern,
  });
}

const List<FloorStyle> kFloorStyles = [
  FloorStyle(
    id: 'oak',
    label: 'باركيه بلوط',
    base: Color(0xFFD7B48A),
    alt: Color(0xFFC7A073),
    pattern: FloorPattern.wood,
  ),
  FloorStyle(
    id: 'walnut',
    label: 'باركيه جوزي',
    base: Color(0xFFA67B54),
    alt: Color(0xFF926741),
    pattern: FloorPattern.wood,
  ),
  FloorStyle(
    id: 'oak_light',
    label: 'خشب فاتح',
    base: Color(0xFFE6D2B5),
    alt: Color(0xFFD9C29E),
    pattern: FloorPattern.wood,
  ),
  FloorStyle(
    id: 'tile_cream',
    label: 'رخام كريمي',
    base: Color(0xFFECE6DB),
    alt: Color(0xFFDDD5C7),
    pattern: FloorPattern.tile,
  ),
  FloorStyle(
    id: 'tile_blue',
    label: 'سيراميك مائي',
    base: Color(0xFFCFE0E6),
    alt: Color(0xFFBDD3DB),
    pattern: FloorPattern.tile,
  ),
  FloorStyle(
    id: 'stone',
    label: 'حجر خارجي',
    base: Color(0xFFCFC7BA),
    alt: Color(0xFFBFB5A6),
    pattern: FloorPattern.stone,
  ),
  FloorStyle(
    id: 'grass',
    label: 'حديقة',
    base: Color(0xFF93BE7E),
    alt: Color(0xFF82AD6D),
    pattern: FloorPattern.grass,
  ),
];

FloorStyle floorStyleById(String id) {
  return kFloorStyles.firstWhere(
    (e) => e.id == id,
    orElse: () => kFloorStyles.first,
  );
}

class WallColorOption {
  final String label;
  final Color color;
  const WallColorOption(this.label, this.color);
}

const List<WallColorOption> kWallColors = [
  WallColorOption('أبيض دافئ', Color(0xFFF4EFE6)),
  WallColorOption('كريمي', Color(0xFFEDE2D0)),
  WallColorOption('أخضر هادئ', Color(0xFFDCE5D8)),
  WallColorOption('رملي', Color(0xFFE4D5C3)),
  WallColorOption('رمادي سماوي', Color(0xFFDCE3E8)),
  WallColorOption('تيراكوتا فاتح', Color(0xFFDFC4B3)),
  WallColorOption('حجري رمادي', Color(0xFFC8C3BC)),
];

const List<Color> kFurnitureColors = [
  Color(0xFFC87D55),
  Color(0xFF6B8299),
  Color(0xFF6E8C72),
  Color(0xFFD4C3A3),
  Color(0xFF8C6B54),
  Color(0xFF4D4A46),
  Color(0xFFE8DFD3),
  Color(0xFFB85C4B),
];

enum WallSide { n, s, e, w }

extension WallSideExt on WallSide {
  String get labelAr => switch (this) {
    WallSide.n => 'شمال',
    WallSide.s => 'جنوب',
    WallSide.e => 'شرق',
    WallSide.w => 'غرب',
  };

  static WallSide fromName(String s) => WallSide.values.firstWhere(
    (e) => e.name == s,
    orElse: () => WallSide.n,
  );
}

enum OpeningKind { door, window }

class WallOpening {
  final WallSide side;
  final double offset; // 0..1 along wall length
  final double width;
  final OpeningKind kind;

  const WallOpening({
    required this.side,
    required this.offset,
    required this.width,
    required this.kind,
  });

  WallOpening copyWith({
    WallSide? side,
    double? offset,
    double? width,
    OpeningKind? kind,
  }) => WallOpening(
    side: side ?? this.side,
    offset: offset ?? this.offset,
    width: width ?? this.width,
    kind: kind ?? this.kind,
  );

  Map<String, dynamic> toJson() => {
    'side': side.name,
    'offset': offset,
    'width': width,
    'kind': kind.name,
  };

  factory WallOpening.fromJson(Map<String, dynamic> j) => WallOpening(
    side: WallSideExt.fromName('${j['side']}'),
    offset: (j['offset'] as num).toDouble(),
    width: (j['width'] as num).toDouble(),
    kind: j['kind'] == 'window' ? OpeningKind.window : OpeningKind.door,
  );
}

class RoomItem {
  final String id;
  final String type;
  String name;
  double x;
  double z;
  double w;
  double d;
  String floorId;
  Color wallColor;
  bool isRail;
  List<WallOpening> openings;

  RoomItem({
    required this.id,
    required this.type,
    required this.name,
    required this.x,
    required this.z,
    required this.w,
    required this.d,
    required this.floorId,
    required this.wallColor,
    this.isRail = false,
    List<WallOpening>? openings,
  }) : openings = openings ?? [];

  double get area => w * d;

  RoomItem copy() => RoomItem(
    id: id,
    type: type,
    name: name,
    x: x,
    z: z,
    w: w,
    d: d,
    floorId: floorId,
    wallColor: wallColor,
    isRail: isRail,
    openings: openings.map((o) => o.copyWith()).toList(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'name': name,
    'x': x,
    'z': z,
    'w': w,
    'd': d,
    'floorId': floorId,
    'wallColor': wallColor.toARGB32(),
    'isRail': isRail,
    'openings': openings.map((e) => e.toJson()).toList(),
  };

  factory RoomItem.fromJson(Map<String, dynamic> j) => RoomItem(
    id: '${j['id']}',
    type: '${j['type']}',
    name: '${j['name']}',
    x: (j['x'] as num).toDouble(),
    z: (j['z'] as num).toDouble(),
    w: (j['w'] as num).toDouble(),
    d: (j['d'] as num).toDouble(),
    floorId: '${j['floorId']}',
    wallColor: Color((j['wallColor'] as num).toInt()),
    isRail: j['isRail'] == true,
    openings: (j['openings'] as List<dynamic>? ?? [])
        .map((e) => WallOpening.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
  );
}

class FurnitureItem {
  final String id;
  final String type;
  String name;
  double x;
  double z;
  double w;
  double d;
  double h;
  int rot; // 0, 90, 180, 270
  Color color;

  FurnitureItem({
    required this.id,
    required this.type,
    required this.name,
    required this.x,
    required this.z,
    required this.w,
    required this.d,
    required this.h,
    required this.rot,
    required this.color,
  });

  FurnitureItem copy() => FurnitureItem(
    id: id,
    type: type,
    name: name,
    x: x,
    z: z,
    w: w,
    d: d,
    h: h,
    rot: rot,
    color: color,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'name': name,
    'x': x,
    'z': z,
    'w': w,
    'd': d,
    'h': h,
    'rot': rot,
    'color': color.toARGB32(),
  };

  factory FurnitureItem.fromJson(Map<String, dynamic> j) => FurnitureItem(
    id: '${j['id']}',
    type: '${j['type']}',
    name: '${j['name']}',
    x: (j['x'] as num).toDouble(),
    z: (j['z'] as num).toDouble(),
    w: (j['w'] as num).toDouble(),
    d: (j['d'] as num).toDouble(),
    h: (j['h'] as num).toDouble(),
    rot: (j['rot'] as num).toInt(),
    color: Color((j['color'] as num).toInt()),
  );
}

class RoomTemplate {
  final String type;
  final String name;
  final double w;
  final double d;
  final String floorId;
  final Color wallColor;
  final IconData icon;
  final bool isRail;

  const RoomTemplate({
    required this.type,
    required this.name,
    required this.w,
    required this.d,
    required this.floorId,
    required this.wallColor,
    required this.icon,
    this.isRail = false,
  });
}

const List<RoomTemplate> kRoomTemplates = [
  RoomTemplate(
    type: 'living',
    name: 'صالة معيشة',
    w: 5.5,
    d: 4.5,
    floorId: 'oak',
    wallColor: Color(0xFFF4EFE6),
    icon: Icons.weekend_outlined,
  ),
  RoomTemplate(
    type: 'bedroom',
    name: 'غرفة نوم',
    w: 4.5,
    d: 4.0,
    floorId: 'oak_light',
    wallColor: Color(0xFFEDE2D0),
    icon: Icons.bed_outlined,
  ),
  RoomTemplate(
    type: 'kitchen',
    name: 'مطبخ',
    w: 4.0,
    d: 3.5,
    floorId: 'tile_cream',
    wallColor: Color(0xFFF4EFE6),
    icon: Icons.kitchen_outlined,
  ),
  RoomTemplate(
    type: 'bath',
    name: 'حمام',
    w: 2.5,
    d: 2.5,
    floorId: 'tile_blue',
    wallColor: Color(0xFFDCE3E8),
    icon: Icons.bathtub_outlined,
  ),
  RoomTemplate(
    type: 'office',
    name: 'مكتب',
    w: 3.5,
    d: 3.0,
    floorId: 'walnut',
    wallColor: Color(0xFFDCE5D8),
    icon: Icons.work_outline,
  ),
  RoomTemplate(
    type: 'balcony',
    name: 'شرفة',
    w: 5.0,
    d: 2.0,
    floorId: 'stone',
    wallColor: Color(0xFFDCD5C9),
    icon: Icons.deck_outlined,
    isRail: true,
  ),
];

class FurnitureTemplate {
  final String type;
  final String name;
  final double w;
  final double d;
  final double h;
  final Color color;
  final IconData icon;

  const FurnitureTemplate({
    required this.type,
    required this.name,
    required this.w,
    required this.d,
    required this.h,
    required this.color,
    required this.icon,
  });
}

const List<FurnitureTemplate> kFurnitureTemplates = [
  FurnitureTemplate(type: 'sofa',     name: 'كنبة',         w: 2.4, d: 0.95, h: 0.85, color: Color(0xFF6B8299), icon: Icons.chair_outlined),
  FurnitureTemplate(type: 'bed',      name: 'سرير مزدوج',   w: 2.0, d: 2.1,  h: 0.65, color: Color(0xFFD4C3A3), icon: Icons.bed_outlined),
  FurnitureTemplate(type: 'dining',   name: 'طاولة طعام',   w: 1.8, d: 1.1,  h: 0.78, color: Color(0xFF8C6B54), icon: Icons.table_restaurant_outlined),
  FurnitureTemplate(type: 'kitchen',  name: 'وحدة مطبخ',    w: 2.8, d: 0.7,  h: 0.92, color: Color(0xFFE8DFD3), icon: Icons.countertops_outlined),
  FurnitureTemplate(type: 'desk',     name: 'مكتب عمل',     w: 1.5, d: 0.75, h: 0.76, color: Color(0xFFA67B54), icon: Icons.desk_outlined),
  FurnitureTemplate(type: 'tub',      name: 'حوض استحمام',  w: 1.7, d: 0.8,  h: 0.6,  color: Color(0xFFF4F7F8), icon: Icons.bathtub_outlined),
  FurnitureTemplate(type: 'table',    name: 'طاولة قهوة',   w: 1.1, d: 0.65, h: 0.42, color: Color(0xFF8C6B54), icon: Icons.coffee_outlined),
  FurnitureTemplate(type: 'rug',      name: 'سجادة',        w: 2.6, d: 1.8,  h: 0.04, color: Color(0xFFC87D55), icon: Icons.crop_landscape_outlined),
  FurnitureTemplate(type: 'plant',    name: 'شجرة / نبتة',  w: 0.7, d: 0.7,  h: 1.6,  color: Color(0xFF4D7C4F), icon: Icons.park_outlined),
  FurnitureTemplate(type: 'wardrobe', name: 'خزانة ملابس',  w: 1.8, d: 0.6,  h: 2.1,  color: Color(0xFFD4C3A3), icon: Icons.door_sliding_outlined),
];

enum LightingMood { morning, noon, sunset, night }

class LightingPreset {
  final String label;
  final Color skyTop;
  final Color skyBottom;
  final Color grass;
  final double sunX;
  final double sunY;
  final double sunZ;
  final double ambient;
  final double diffuse;
  final double tintR;
  final double tintG;
  final double tintB;
  final double shadowAlpha;
  final double lampGlow;

  const LightingPreset({
    required this.label,
    required this.skyTop,
    required this.skyBottom,
    required this.grass,
    required this.sunX,
    required this.sunY,
    required this.sunZ,
    required this.ambient,
    required this.diffuse,
    required this.tintR,
    required this.tintG,
    required this.tintB,
    required this.shadowAlpha,
    required this.lampGlow,
  });
}

LightingPreset lightingFor(LightingMood mood) => switch (mood) {
  LightingMood.morning => const LightingPreset(
    label: 'صباح',
    skyTop: Color(0xFFDCEAF5),
    skyBottom: Color(0xFFF7ECE0),
    grass: Color(0xFF8EBD77),
    sunX: 0.75, sunY: 0.55, sunZ: 0.35,
    ambient: 0.56, diffuse: 0.46,
    tintR: 1.0, tintG: 0.96, tintB: 0.88,
    shadowAlpha: 0.22, lampGlow: 0.0,
  ),
  LightingMood.noon => const LightingPreset(
    label: 'ظهر',
    skyTop: Color(0xFFCDE1F2),
    skyBottom: Color(0xFFEFF3F6),
    grass: Color(0xFF86B86E),
    sunX: 0.30, sunY: 0.92, sunZ: 0.45,
    ambient: 0.60, diffuse: 0.44,
    tintR: 1.0, tintG: 1.0, tintB: 0.98,
    shadowAlpha: 0.18, lampGlow: 0.0,
  ),
  LightingMood.sunset => const LightingPreset(
    label: 'غروب',
    skyTop: Color(0xFF3E3D5E),
    skyBottom: Color(0xFFE89C6B),
    grass: Color(0xFF6D9458),
    sunX: -0.82, sunY: 0.28, sunZ: 0.48,
    ambient: 0.44, diffuse: 0.62,
    tintR: 1.0, tintG: 0.70, tintB: 0.46,
    shadowAlpha: 0.28, lampGlow: 0.45,
  ),
  LightingMood.night => const LightingPreset(
    label: 'ليل',
    skyTop: Color(0xFF141A2B),
    skyBottom: Color(0xFF24304C),
    grass: Color(0xFF354F3C),
    sunX: -0.35, sunY: 0.72, sunZ: -0.55,
    ambient: 0.32, diffuse: 0.26,
    tintR: 0.59, tintG: 0.71, tintB: 0.92,
    shadowAlpha: 0.32, lampGlow: 1.0,
  ),
};

class ProjectBounds {
  final double minX;
  final double maxX;
  final double minZ;
  final double maxZ;

  const ProjectBounds(this.minX, this.maxX, this.minZ, this.maxZ);

  double get cx => (minX + maxX) / 2;
  double get cz => (minZ + maxZ) / 2;
  double get width => math.max(1.0, maxX - minX);
  double get depth => math.max(1.0, maxZ - minZ);
}

class HouseProject {
  final String id;
  String name;
  List<RoomItem> rooms;
  List<FurnitureItem> furniture;

  HouseProject({
    required this.id,
    required this.name,
    required this.rooms,
    required this.furniture,
  });

  double get totalArea => rooms.fold(0.0, (s, r) => s + r.area);

  ProjectBounds get bounds {
    if (rooms.isEmpty) return const ProjectBounds(-4, 4, -4, 4);
    double minX = double.infinity, maxX = double.negativeInfinity;
    double minZ = double.infinity, maxZ = double.negativeInfinity;
    for (final r in rooms) {
      if (r.x < minX) minX = r.x;
      if (r.x + r.w > maxX) maxX = r.x + r.w;
      if (r.z < minZ) minZ = r.z;
      if (r.z + r.d > maxZ) maxZ = r.z + r.d;
    }
    return ProjectBounds(minX, maxX, minZ, maxZ);
  }

  HouseProject copy() => HouseProject(
    id: id,
    name: name,
    rooms: rooms.map((r) => r.copy()).toList(),
    furniture: furniture.map((f) => f.copy()).toList(),
  );

  String toJsonString() => const JsonEncoder.withIndent('  ').convert({
    'id': id,
    'name': name,
    'rooms': rooms.map((r) => r.toJson()).toList(),
    'furniture': furniture.map((f) => f.toJson()).toList(),
  });

  static HouseProject fromJsonString(String raw) {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return HouseProject(
      id: '${map['id'] ?? 'custom'}',
      name: '${map['name'] ?? 'مشروع مستورد'}',
      rooms: (map['rooms'] as List<dynamic>? ?? [])
          .map((e) => RoomItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      furniture: (map['furniture'] as List<dynamic>? ?? [])
          .map((e) => FurnitureItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  static List<HouseProject> buildPresets() => [
    modernVilla(),
    modernApartment(),
    smartStudio(),
    emptyStarter(),
  ];

  static HouseProject modernVilla() => HouseProject(
    id: 'villa',
    name: 'فيلا عصرية',
    rooms: [
      RoomItem(
        id: 'r1', type: 'balcony', name: 'شرفة أمامية',
        x: -6, z: -7, w: 12, d: 2.5,
        floorId: 'stone', wallColor: const Color(0xFFDCD5C9), isRail: true,
      ),
      RoomItem(
        id: 'r2', type: 'living', name: 'صالة المعيشة',
        x: -6, z: -4.5, w: 7, d: 4.5,
        floorId: 'oak', wallColor: const Color(0xFFF4EFE6),
        openings: const [
          WallOpening(side: WallSide.n, offset: 0.38, width: 1.6, kind: OpeningKind.door),
          WallOpening(side: WallSide.n, offset: 0.75, width: 2.0, kind: OpeningKind.window),
          WallOpening(side: WallSide.w, offset: 0.5, width: 2.2, kind: OpeningKind.window),
          WallOpening(side: WallSide.e, offset: 0.55, width: 1.6, kind: OpeningKind.door),
          WallOpening(side: WallSide.s, offset: 0.557, width: 0.95, kind: OpeningKind.door),
          WallOpening(side: WallSide.s, offset: 0.857, width: 0.95, kind: OpeningKind.door),
        ],
      ),
      RoomItem(
        id: 'r3', type: 'kitchen', name: 'مطبخ وتناول طعام',
        x: 1, z: -4.5, w: 5, d: 4.5,
        floorId: 'tile_cream', wallColor: const Color(0xFFF4EFE6),
        openings: const [
          WallOpening(side: WallSide.n, offset: 0.5, width: 2.0, kind: OpeningKind.window),
          WallOpening(side: WallSide.e, offset: 0.45, width: 1.4, kind: OpeningKind.window),
          WallOpening(side: WallSide.w, offset: 0.55, width: 1.6, kind: OpeningKind.door),
          WallOpening(side: WallSide.s, offset: 0.61, width: 0.85, kind: OpeningKind.door),
        ],
      ),
      RoomItem(
        id: 'r4', type: 'bedroom', name: 'غرفة نوم رئيسية',
        x: -6, z: 0, w: 5, d: 4.5,
        floorId: 'walnut', wallColor: const Color(0xFFEDE2D0),
        openings: const [
          WallOpening(side: WallSide.w, offset: 0.5, width: 1.8, kind: OpeningKind.window),
          WallOpening(side: WallSide.s, offset: 0.5, width: 1.8, kind: OpeningKind.window),
          WallOpening(side: WallSide.n, offset: 0.78, width: 0.95, kind: OpeningKind.door),
        ],
      ),
      RoomItem(
        id: 'r5', type: 'bedroom', name: 'غرفة نوم ٢',
        x: -1, z: 0, w: 4, d: 4.5,
        floorId: 'oak_light', wallColor: const Color(0xFFDCE5D8),
        openings: const [
          WallOpening(side: WallSide.s, offset: 0.5, width: 1.6, kind: OpeningKind.window),
          WallOpening(side: WallSide.n, offset: 0.25, width: 0.95, kind: OpeningKind.door),
        ],
      ),
      RoomItem(
        id: 'r6', type: 'bath', name: 'حمام رئيسي',
        x: 3, z: 0, w: 3, d: 2.5,
        floorId: 'tile_blue', wallColor: const Color(0xFFDCE3E8),
        openings: const [
          WallOpening(side: WallSide.e, offset: 0.5, width: 0.9, kind: OpeningKind.window),
          WallOpening(side: WallSide.n, offset: 0.35, width: 0.85, kind: OpeningKind.door),
        ],
      ),
      RoomItem(
        id: 'r7', type: 'office', name: 'مكتب منزلي',
        x: 3, z: 2.5, w: 3, d: 2,
        floorId: 'oak', wallColor: const Color(0xFFE4D5C3),
        openings: const [
          WallOpening(side: WallSide.e, offset: 0.5, width: 1.0, kind: OpeningKind.window),
          WallOpening(side: WallSide.s, offset: 0.5, width: 1.2, kind: OpeningKind.window),
        ],
      ),
    ],
    furniture: [
      FurnitureItem(id: 'f1', type: 'rug', name: 'سجادة', x: -2.6, z: -2.1, w: 3.2, d: 2.2, h: 0.04, rot: 0, color: const Color(0xFFC87D55)),
      FurnitureItem(id: 'f2', type: 'sofa', name: 'كنبة رئيسية', x: -2.6, z: -1.1, w: 2.8, d: 0.95, h: 0.85, rot: 0, color: const Color(0xFF6B8299)),
      FurnitureItem(id: 'f3', type: 'sofa', name: 'كنبة جانبية', x: -4.8, z: -2.3, w: 2.0, d: 0.9, h: 0.85, rot: 90, color: const Color(0xFF6B8299)),
      FurnitureItem(id: 'f4', type: 'table', name: 'طاولة قهوة', x: -2.6, z: -2.3, w: 1.2, d: 0.7, h: 0.42, rot: 0, color: const Color(0xFF8C6B54)),
      FurnitureItem(id: 'f5', type: 'plant', name: 'نبتة داخلية', x: -5.3, z: -3.8, w: 0.65, d: 0.65, h: 1.5, rot: 0, color: const Color(0xFF4D7C4F)),
      FurnitureItem(id: 'f6', type: 'kitchen', name: 'وحدة مطبخ', x: 3.6, z: -4.0, w: 3.6, d: 0.7, h: 0.92, rot: 0, color: const Color(0xFFE8DFD3)),
      FurnitureItem(id: 'f7', type: 'dining', name: 'طاولة طعام', x: 3.4, z: -1.7, w: 2.0, d: 1.1, h: 0.78, rot: 0, color: const Color(0xFF8C6B54)),
      FurnitureItem(id: 'f8', type: 'bed', name: 'سرير مزدوج', x: -3.7, z: 3.2, w: 2.1, d: 2.1, h: 0.68, rot: 180, color: const Color(0xFFD4C3A3)),
      FurnitureItem(id: 'f9', type: 'wardrobe', name: 'خزانة ملابس', x: -5.4, z: 1.5, w: 1.9, d: 0.6, h: 2.1, rot: 90, color: const Color(0xFFD4C3A3)),
      FurnitureItem(id: 'f10', type: 'rug', name: 'سجادة نوم', x: -3.7, z: 2.5, w: 2.8, d: 2.0, h: 0.04, rot: 0, color: const Color(0xFFE8DFD3)),
      FurnitureItem(id: 'f11', type: 'bed', name: 'سرير', x: 1.0, z: 3.1, w: 1.8, d: 2.0, h: 0.65, rot: 180, color: const Color(0xFF6E8C72)),
      FurnitureItem(id: 'f12', type: 'desk', name: 'مكتب دراسة', x: 1.8, z: 0.8, w: 1.4, d: 0.7, h: 0.76, rot: 0, color: const Color(0xFFA67B54)),
      FurnitureItem(id: 'f13', type: 'tub', name: 'حوض استحمام', x: 4.8, z: 1.9, w: 1.8, d: 0.85, h: 0.6, rot: 0, color: const Color(0xFFF4F7F8)),
      FurnitureItem(id: 'f14', type: 'desk', name: 'مكتب عمل', x: 4.5, z: 3.6, w: 1.6, d: 0.75, h: 0.76, rot: 0, color: const Color(0xFF8C6B54)),
      FurnitureItem(id: 'f15', type: 'plant', name: 'شجرة زينة', x: -5.2, z: -6.1, w: 0.8, d: 0.8, h: 1.9, rot: 0, color: const Color(0xFF4D7C4F)),
      FurnitureItem(id: 'f16', type: 'plant', name: 'شجرة زينة', x: 5.1, z: -6.1, w: 0.8, d: 0.8, h: 1.8, rot: 0, color: const Color(0xFF5A8C57)),
      FurnitureItem(id: 'f17', type: 'table', name: 'جلسة خارجية', x: 0.0, z: -5.8, w: 1.3, d: 0.8, h: 0.45, rot: 0, color: const Color(0xFFC87D55)),
    ],
  );

  static HouseProject modernApartment() => HouseProject(
    id: 'apartment',
    name: 'شقة عصرية',
    rooms: [
      RoomItem(
        id: 'a1', type: 'living', name: 'صالة وطعام',
        x: -5, z: -4, w: 6, d: 4.5,
        floorId: 'oak', wallColor: const Color(0xFFF4EFE6),
        openings: const [
          WallOpening(side: WallSide.n, offset: 0.5, width: 2.2, kind: OpeningKind.window),
          WallOpening(side: WallSide.w, offset: 0.5, width: 1.6, kind: OpeningKind.door),
          WallOpening(side: WallSide.e, offset: 0.5, width: 1.4, kind: OpeningKind.door),
          WallOpening(side: WallSide.s, offset: 0.625, width: 0.9, kind: OpeningKind.door),
        ],
      ),
      RoomItem(
        id: 'a2', type: 'kitchen', name: 'مطبخ',
        x: 1, z: -4, w: 4, d: 4.5,
        floorId: 'tile_cream', wallColor: const Color(0xFFEDE2D0),
        openings: const [
          WallOpening(side: WallSide.n, offset: 0.5, width: 1.5, kind: OpeningKind.window),
          WallOpening(side: WallSide.w, offset: 0.5, width: 1.4, kind: OpeningKind.door),
        ],
      ),
      RoomItem(
        id: 'a3', type: 'bedroom', name: 'غرفة نوم رئيسية',
        x: -5, z: 0.5, w: 5, d: 4,
        floorId: 'walnut', wallColor: const Color(0xFFF4EFE6),
        openings: const [
          WallOpening(side: WallSide.s, offset: 0.5, width: 1.8, kind: OpeningKind.window),
          WallOpening(side: WallSide.n, offset: 0.75, width: 0.9, kind: OpeningKind.door),
        ],
      ),
      RoomItem(
        id: 'a4', type: 'office', name: 'غرفة مكتب',
        x: 0, z: 0.5, w: 2.5, d: 4,
        floorId: 'oak_light', wallColor: const Color(0xFFDCE5D8),
        openings: const [
          WallOpening(side: WallSide.s, offset: 0.5, width: 1.2, kind: OpeningKind.window),
        ],
      ),
      RoomItem(
        id: 'a5', type: 'bath', name: 'حمام',
        x: 2.5, z: 0.5, w: 2.5, d: 4,
        floorId: 'tile_blue', wallColor: const Color(0xFFDCE3E8),
        openings: const [
          WallOpening(side: WallSide.e, offset: 0.5, width: 0.9, kind: OpeningKind.window),
        ],
      ),
    ],
    furniture: [
      FurnitureItem(id: 'af1', type: 'sofa', name: 'كنبة', x: -2.0, z: -1.4, w: 2.6, d: 0.95, h: 0.85, rot: 0, color: const Color(0xFF6E8C72)),
      FurnitureItem(id: 'af2', type: 'table', name: 'طاولة قهوة', x: -2.0, z: -2.5, w: 1.2, d: 0.7, h: 0.42, rot: 0, color: const Color(0xFF8C6B54)),
      FurnitureItem(id: 'af3', type: 'kitchen', name: 'مطبخ', x: 3.1, z: -3.5, w: 3.2, d: 0.7, h: 0.92, rot: 0, color: const Color(0xFFE8DFD3)),
      FurnitureItem(id: 'af4', type: 'dining', name: 'طاولة طعام', x: 3.0, z: -1.2, w: 1.7, d: 1.0, h: 0.78, rot: 0, color: const Color(0xFFA67B54)),
      FurnitureItem(id: 'af5', type: 'bed', name: 'سرير مزدوج', x: -2.6, z: 2.8, w: 2.0, d: 2.1, h: 0.65, rot: 180, color: const Color(0xFFD4C3A3)),
      FurnitureItem(id: 'af6', type: 'desk', name: 'مكتب', x: 1.25, z: 3.2, w: 1.5, d: 0.7, h: 0.76, rot: 0, color: const Color(0xFF8C6B54)),
      FurnitureItem(id: 'af7', type: 'tub', name: 'حوض استحمام', x: 3.8, z: 3.4, w: 1.7, d: 0.8, h: 0.6, rot: 0, color: const Color(0xFFF4F7F8)),
    ],
  );

  static HouseProject smartStudio() => HouseProject(
    id: 'studio',
    name: 'استوديو ذكي',
    rooms: [
      RoomItem(
        id: 's1', type: 'balcony', name: 'شرفة',
        x: -3.5, z: -5, w: 7.5, d: 2,
        floorId: 'stone', wallColor: const Color(0xFFDCD5C9), isRail: true,
      ),
      RoomItem(
        id: 's2', type: 'living', name: 'معيشة ونوم',
        x: -3.5, z: -3, w: 5, d: 6,
        floorId: 'oak', wallColor: const Color(0xFFF4EFE6),
        openings: const [
          WallOpening(side: WallSide.n, offset: 0.5, width: 1.6, kind: OpeningKind.door),
          WallOpening(side: WallSide.w, offset: 0.5, width: 2.0, kind: OpeningKind.window),
        ],
      ),
      RoomItem(
        id: 's3', type: 'kitchen', name: 'مطبخ مصغر',
        x: 1.5, z: -3, w: 2.5, d: 3,
        floorId: 'tile_cream', wallColor: const Color(0xFFEDE2D0),
        openings: const [
          WallOpening(side: WallSide.n, offset: 0.5, width: 1.2, kind: OpeningKind.window),
        ],
      ),
      RoomItem(
        id: 's4', type: 'bath', name: 'حمام',
        x: 1.5, z: 0, w: 2.5, d: 3,
        floorId: 'tile_blue', wallColor: const Color(0xFFDCE3E8),
        openings: const [
          WallOpening(side: WallSide.e, offset: 0.5, width: 0.9, kind: OpeningKind.window),
        ],
      ),
    ],
    furniture: [
      FurnitureItem(id: 'sf1', type: 'bed', name: 'سرير', x: -1.8, z: 1.4, w: 1.9, d: 2.0, h: 0.65, rot: 180, color: const Color(0xFF6B8299)),
      FurnitureItem(id: 'sf2', type: 'sofa', name: 'كنبة', x: -1.1, z: -1.5, w: 2.2, d: 0.9, h: 0.85, rot: 0, color: const Color(0xFFC87D55)),
      FurnitureItem(id: 'sf3', type: 'kitchen', name: 'مطبخ', x: 2.75, z: -2.4, w: 2.0, d: 0.65, h: 0.92, rot: 0, color: const Color(0xFFE8DFD3)),
      FurnitureItem(id: 'sf4', type: 'tub', name: 'حوض استحمام', x: 2.75, z: 2.0, w: 1.6, d: 0.8, h: 0.6, rot: 0, color: const Color(0xFFF4F7F8)),
      FurnitureItem(id: 'sf5', type: 'plant', name: 'نبتة', x: -2.8, z: -4.1, w: 0.7, d: 0.7, h: 1.6, rot: 0, color: const Color(0xFF4D7C4F)),
    ],
  );

  static HouseProject emptyStarter() => HouseProject(
    id: 'empty',
    name: 'مشروع فارغ',
    rooms: [
      RoomItem(
        id: 'e1', type: 'living', name: 'صالة رئيسية',
        x: -3, z: -2.5, w: 6, d: 5,
        floorId: 'oak', wallColor: const Color(0xFFF4EFE6),
        openings: const [
          WallOpening(side: WallSide.s, offset: 0.5, width: 1.4, kind: OpeningKind.door),
          WallOpening(side: WallSide.n, offset: 0.5, width: 2.0, kind: OpeningKind.window),
        ],
      ),
    ],
    furniture: [],
  );
}

@immutable
class SelectionRef {
  final bool isRoom;
  final String id;
  const SelectionRef.room(this.id) : isRoom = true;
  const SelectionRef.furniture(this.id) : isRoom = false;

  @override
  bool operator ==(Object other) =>
      other is SelectionRef && other.isRoom == isRoom && other.id == id;

  @override
  int get hashCode => Object.hash(isRoom, id);
}
