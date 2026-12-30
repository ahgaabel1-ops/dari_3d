import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/house_models.dart';

enum ViewMode { plan2d, view3d, split }

class ProjectController extends ChangeNotifier {
  ProjectController() {
    _presets = HouseProject.buildPresets();
    _project = _presets.first.copy();
    _savedProjects = _presets.map((p) => p.copy()).toList();
    if (_project.rooms.length > 1) {
      _selection = SelectionRef.room(_project.rooms[1].id);
    }
    _syncCameraCenters();
  }

  late List<HouseProject> _presets;
  late HouseProject _project;
  late List<HouseProject> _savedProjects;
  final List<HouseProject> _undoStack = [];
  int _idCounter = 200;

  SelectionRef? _selection;
  ViewMode viewMode = ViewMode.view3d;
  bool showGrid = true;
  bool showLabels = true;
  bool showDimensions = true;
  bool showRoof = false;
  double wallHeight = 2.6;
  LightingMood lightingMood = LightingMood.morning;
  double costPerSqm = 350;

  // 2D camera state
  double cam2dCx = 0;
  double cam2dCz = -1;
  double cam2dScale = 28;

  // 3D camera state
  double yaw = 0.68;
  double pitch = 0.60;
  double zoom3d = 1.0;
  double target3dX = 0;
  double target3dZ = -1;

  HouseProject get project => _project;
  List<HouseProject> get savedProjects => List.unmodifiable(_savedProjects);
  SelectionRef? get selection => _selection;
  bool get canUndo => _undoStack.isNotEmpty;

  RoomItem? get selectedRoom {
    if (_selection == null || !_selection!.isRoom) return null;
    for (final r in _project.rooms) {
      if (r.id == _selection!.id) return r;
    }
    return null;
  }

  FurnitureItem? get selectedFurniture {
    if (_selection == null || _selection!.isRoom) return null;
    for (final f in _project.furniture) {
      if (f.id == _selection!.id) return f;
    }
    return null;
  }

  String _nextId(String prefix) => '${prefix}_${++_idCounter}';

  void pushHistory() {
    _undoStack.add(_project.copy());
    if (_undoStack.length > 35) _undoStack.removeAt(0);
  }

  void undo() {
    if (_undoStack.isEmpty) return;
    _project = _undoStack.removeLast();
    _selection = null;
    notifyListeners();
  }

  void _syncCameraCenters() {
    final b = _project.bounds;
    cam2dCx = b.cx;
    cam2dCz = b.cz;
    target3dX = b.cx;
    target3dZ = b.cz;
  }

  void fit2DCamera(Size size) {
    final b = _project.bounds;
    cam2dCx = b.cx;
    cam2dCz = b.cz;
    if (size.width > 40 && size.height > 40) {
      final sx = (size.width * 0.80) / math.max(4, b.width);
      final sz = (size.height * 0.72) / math.max(4, b.depth);
      cam2dScale = math.min(sx, sz).clamp(14.0, 62.0);
    }
    notifyListeners();
  }

  void setViewMode(ViewMode mode) {
    viewMode = mode;
    notifyListeners();
  }

  void setSelection(SelectionRef? ref) {
    _selection = ref;
    notifyListeners();
  }

  void loadProject(HouseProject p) {
    _project = p.copy();
    _undoStack.clear();
    _selection = _project.rooms.length > 1
        ? SelectionRef.room(_project.rooms[1].id)
        : (_project.rooms.isNotEmpty
            ? SelectionRef.room(_project.rooms.first.id)
            : null);
    _syncCameraCenters();
    notifyListeners();
  }

  void saveCurrentAsCopy(String newName) {
    final copy = _project.copy()..name = newName.trim().isEmpty ? _project.name : newName.trim();
    final saved = HouseProject(
      id: _nextId('proj'),
      name: copy.name,
      rooms: copy.rooms,
      furniture: copy.furniture,
    );
    _savedProjects.insert(0, saved);
    notifyListeners();
  }

  bool importProjectJson(String raw) {
    try {
      final imported = HouseProject.fromJsonString(raw);
      if (imported.rooms.isEmpty) return false;
      _savedProjects.insert(0, imported.copy());
      loadProject(imported);
      return true;
    } catch (_) {
      return false;
    }
  }

  void resetCurrentPreset() {
    final preset = _presets.firstWhere(
      (p) => p.id == _project.id,
      orElse: () => HouseProject.modernVilla(),
    );
    loadProject(preset);
  }

  // ==================== ROOM CRUD ====================
  void addRoom(RoomTemplate tpl) {
    pushHistory();
    final b = _project.bounds;
    final room = RoomItem(
      id: _nextId('r'),
      type: tpl.type,
      name: tpl.name,
      x: snapGrid(b.maxX),
      z: snapGrid(b.minZ),
      w: tpl.w,
      d: tpl.d,
      floorId: tpl.floorId,
      wallColor: tpl.wallColor,
      isRail: tpl.isRail,
      openings: tpl.isRail
          ? []
          : const [
              WallOpening(side: WallSide.s, offset: 0.5, width: 1.1, kind: OpeningKind.door),
              WallOpening(side: WallSide.n, offset: 0.5, width: 1.4, kind: OpeningKind.window),
            ],
    );
    _project.rooms.add(room);
    _selection = SelectionRef.room(room.id);
    _syncCameraCenters();
    notifyListeners();
  }

  void updateSelectedRoom({
    String? name,
    double? w,
    double? d,
    String? floorId,
    Color? wallColor,
  }) {
    final r = selectedRoom;
    if (r == null) return;
    if (name != null) r.name = name;
    if (w != null) r.w = w.clamp(1.5, 12.0);
    if (d != null) r.d = d.clamp(1.5, 10.0);
    if (floorId != null) r.floorId = floorId;
    if (wallColor != null) r.wallColor = wallColor;
    notifyListeners();
  }

  void addOpeningToSelectedRoom(OpeningKind kind) {
    final r = selectedRoom ?? (_project.rooms.isNotEmpty ? _project.rooms.first : null);
    if (r == null) return;
    pushHistory();
    final used = r.openings.map((o) => o.side).toSet();
    final side = WallSide.values.firstWhere(
      (s) => !used.contains(s),
      orElse: () => WallSide.values[r.openings.length % 4],
    );
    r.openings.add(
      WallOpening(
        side: side,
        offset: 0.5,
        width: kind == OpeningKind.door ? 1.0 : 1.4,
        kind: kind,
      ),
    );
    _selection = SelectionRef.room(r.id);
    notifyListeners();
  }

  void removeOpening(int index) {
    final r = selectedRoom;
    if (r == null || index < 0 || index >= r.openings.length) return;
    pushHistory();
    r.openings.removeAt(index);
    notifyListeners();
  }

  void clearOpenings() {
    final r = selectedRoom;
    if (r == null) return;
    pushHistory();
    r.openings.clear();
    notifyListeners();
  }

  void duplicateSelectedRoom() {
    final r = selectedRoom;
    if (r == null) return;
    pushHistory();
    final copy = r.copy();
    final dup = RoomItem(
      id: _nextId('r'),
      type: copy.type,
      name: copy.name,
      x: copy.x + 1.0,
      z: copy.z + 1.0,
      w: copy.w,
      d: copy.d,
      floorId: copy.floorId,
      wallColor: copy.wallColor,
      isRail: copy.isRail,
      openings: copy.openings,
    );
    _project.rooms.add(dup);
    _selection = SelectionRef.room(dup.id);
    notifyListeners();
  }

  void deleteSelected() {
    final sel = _selection;
    if (sel == null) return;
    pushHistory();
    if (sel.isRoom) {
      _project.rooms.removeWhere((r) => r.id == sel.id);
    } else {
      _project.furniture.removeWhere((f) => f.id == sel.id);
    }
    _selection = null;
    notifyListeners();
  }

  // ==================== FURNITURE CRUD ====================
  void addFurniture(FurnitureTemplate tpl) {
    pushHistory();
    final target = selectedRoom ?? (_project.rooms.isNotEmpty ? _project.rooms.first : null);
    final cx = target != null ? target.x + target.w / 2 : 0.0;
    final cz = target != null ? target.z + target.d / 2 : 0.0;
    final item = FurnitureItem(
      id: _nextId('f'),
      type: tpl.type,
      name: tpl.name,
      x: cx,
      z: cz,
      w: tpl.w,
      d: tpl.d,
      h: tpl.h,
      rot: 0,
      color: tpl.color,
    );
    _project.furniture.add(item);
    _selection = SelectionRef.furniture(item.id);
    notifyListeners();
  }

  void rotateSelectedFurniture() {
    final f = selectedFurniture;
    if (f == null) return;
    pushHistory();
    f.rot = (f.rot + 90) % 360;
    notifyListeners();
  }

  void recolorSelectedFurniture(Color color) {
    final f = selectedFurniture;
    if (f == null) return;
    pushHistory();
    f.color = color;
    notifyListeners();
  }

  void duplicateSelectedFurniture() {
    final f = selectedFurniture;
    if (f == null) return;
    pushHistory();
    final dup = FurnitureItem(
      id: _nextId('f'),
      type: f.type,
      name: f.name,
      x: f.x + 0.6,
      z: f.z + 0.6,
      w: f.w,
      d: f.d,
      h: f.h,
      rot: f.rot,
      color: f.color,
    );
    _project.furniture.add(dup);
    _selection = SelectionRef.furniture(dup.id);
    notifyListeners();
  }

  // ==================== CAMERA & SCENE CONTROLS ====================
  void setWallHeight(double h) {
    wallHeight = h.clamp(0.0, 3.2);
    notifyListeners();
  }

  void setLightingMood(LightingMood mood) {
    lightingMood = mood;
    notifyListeners();
  }

  void setCameraPreset(String preset) {
    if (preset == 'iso') {
      yaw = 0.68;
      pitch = 0.60;
      zoom3d = 1.0;
    } else if (preset == 'front') {
      yaw = 0.0;
      pitch = 0.30;
      zoom3d = 1.08;
    } else if (preset == 'top') {
      yaw = 0.0;
      pitch = 1.46;
      zoom3d = 1.08;
    }
    notifyListeners();
  }

  void orbit3D(double dx, double dy) {
    yaw -= dx * 0.0085;
    pitch = (pitch + dy * 0.0068).clamp(0.16, 1.48);
    notifyListeners();
  }

  void zoom3DBy(double factor) {
    zoom3d = (zoom3d * factor).clamp(0.55, 2.4);
    notifyListeners();
  }

  void zoom2DBy(double factor) {
    cam2dScale = (cam2dScale * factor).clamp(12.0, 90.0);
    notifyListeners();
  }

  void pan2DBy(double dxPx, double dyPx) {
    cam2dCx -= dxPx / cam2dScale;
    cam2dCz -= dyPx / cam2dScale;
    notifyListeners();
  }

  void toggleGrid() { showGrid = !showGrid; notifyListeners(); }
  void toggleLabels() { showLabels = !showLabels; notifyListeners(); }
  void toggleDimensions() { showDimensions = !showDimensions; notifyListeners(); }
  void toggleRoof() { showRoof = !showRoof; notifyListeners(); }
  void setCostPerSqm(double value) { costPerSqm = value.clamp(0, 100000); notifyListeners(); }

  void refresh() => notifyListeners();
}
