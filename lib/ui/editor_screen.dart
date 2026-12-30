import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/house_models.dart';
import '../painters/floor_plan_2d_painter.dart';
import '../painters/house_3d_painter.dart';
import '../state/project_controller.dart';
import 'sheets_and_dialogs.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key});

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  final ProjectController _ctrl = ProjectController();
  bool _initialFitDone = false;

  // 2D drag interaction state
  String? _dragKind; // 'room' | 'furn' | 'resize' | 'pan'
  String? _dragId;
  Offset? _dragStartScreen;
  double _origX = 0, _origZ = 0, _origW = 0, _origD = 0;
  double _baseScale2d = 28;
  double _baseZoom3d = 1.0;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 720;
    final cs = Theme.of(context).colorScheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final activeMode =
              (!isWide && _ctrl.viewMode == ViewMode.split) ? ViewMode.view3d : _ctrl.viewMode;

          return Scaffold(
            appBar: AppBar(
              titleSpacing: 12,
              elevation: 0,
              scrolledUnderElevation: 1,
              title: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: const LinearGradient(
                        colors: [Color(0xFFC07443), Color(0xFF834824)],
                      ),
                    ),
                    child: const Icon(Icons.home_rounded, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'داري 3D — ${_ctrl.project.name}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${_ctrl.project.totalArea.toStringAsFixed(1)} م² • ${_ctrl.project.rooms.length} غرف • ${_ctrl.project.furniture.length} أثاث',
                          style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'تراجع',
                  onPressed: _ctrl.canUndo ? _ctrl.undo : null,
                  icon: const Icon(Icons.undo_rounded),
                ),
                IconButton(
                  tooltip: 'المشاريع',
                  onPressed: () => showProjectsSheet(context, _ctrl),
                  icon: const Icon(Icons.folder_open_rounded),
                ),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(48),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: SegmentedButton<ViewMode>(
                    showSelectedIcon: false,
                    segments: [
                      const ButtonSegment(
                        value: ViewMode.plan2d,
                        label: Text('مخطط 2D'),
                        icon: Icon(Icons.grid_on_rounded, size: 16),
                      ),
                      if (isWide)
                        const ButtonSegment(
                          value: ViewMode.split,
                          label: Text('مقسّم'),
                          icon: Icon(Icons.vertical_split_rounded, size: 16),
                        ),
                      const ButtonSegment(
                        value: ViewMode.view3d,
                        label: Text('عرض 3D'),
                        icon: Icon(Icons.view_in_ar_rounded, size: 16),
                      ),
                    ],
                    selected: {activeMode},
                    onSelectionChanged: (set) => _ctrl.setViewMode(set.first),
                  ),
                ),
              ),
            ),
            body: switch (activeMode) {
              ViewMode.plan2d => _build2DPane(context),
              ViewMode.view3d => _build3DPane(context),
              ViewMode.split => Row(
                children: [
                  Expanded(child: _build2DPane(context)),
                  VerticalDivider(width: 1, color: cs.outlineVariant),
                  Expanded(child: _build3DPane(context)),
                ],
              ),
            },
            bottomNavigationBar: SafeArea(
              child: Container(
                decoration: BoxDecoration(
                  color: cs.surface,
                  border: Border(top: BorderSide(color: cs.outlineVariant)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: _DockItem(
                        icon: Icons.add_home_work_outlined,
                        label: 'إضافة',
                        accent: true,
                        onTap: () => showAddSheet(context, _ctrl),
                      ),
                    ),
                    Expanded(
                      child: _DockItem(
                        icon: Icons.tune_rounded,
                        label: 'تعديل',
                        onTap: () => showEditSheet(context, _ctrl),
                      ),
                    ),
                    Expanded(
                      child: _DockItem(
                        icon: Icons.analytics_outlined,
                        label: 'المساحات',
                        onTap: () => showStatsSheet(context, _ctrl),
                      ),
                    ),
                    Expanded(
                      child: _DockItem(
                        icon: Icons.folder_copy_outlined,
                        label: 'المشاريع',
                        onTap: () => showProjectsSheet(context, _ctrl),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _build2DPane(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        if (!_initialFitDone && size.width > 50 && size.height > 50) {
          _initialFitDone = true;
          WidgetsBinding.instance.addPostFrameCallback((_) => _ctrl.fit2DCamera(size));
        }

        return Stack(
          children: [
            GestureDetector(
              onTapUp: (d) => _handle2DTap(d.localPosition, size),
              onScaleStart: (d) => _handle2DStart(d, size),
              onScaleUpdate: (d) => _handle2DUpdate(d, size),
              onScaleEnd: (_) {
                _dragKind = null;
                _dragId = null;
              },
              child: CustomPaint(
                size: size,
                painter: FloorPlan2DPainter(ctrl: _ctrl, isDark: isDark),
              ),
            ),
            // Hint pill
            Positioned(
              top: 10,
              right: 10,
              child: _FloatPill(
                child: const Text(
                  'اسحب الغرفة للتحريك • الزاوية لتغيير الحجم',
                  style: TextStyle(fontSize: 11),
                ),
              ),
            ),
            // 2D quick controls
            Positioned(
              bottom: 12,
              right: 10,
              child: _FloatPill(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.add, size: 18),
                      onPressed: () => _ctrl.zoom2DBy(1.18),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.remove, size: 18),
                      onPressed: () => _ctrl.zoom2DBy(0.84),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'توسيط',
                      icon: const Icon(Icons.center_focus_strong, size: 18),
                      onPressed: () => _ctrl.fit2DCamera(size),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'الشبكة',
                      icon: Icon(
                        Icons.grid_4x4,
                        size: 18,
                        color: _ctrl.showGrid ? kBrand : null,
                      ),
                      onPressed: _ctrl.toggleGrid,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _handle2DTap(Offset pos, Size size) {
    final wp = screenToWorld2D(pos, size, _ctrl);
    for (int i = _ctrl.project.furniture.length - 1; i >= 0; i--) {
      final f = _ctrl.project.furniture[i];
      final hw = (f.rot % 180 == 0 ? f.w : f.d) / 2;
      final hd = (f.rot % 180 == 0 ? f.d : f.w) / 2;
      if (wp.x >= f.x - hw && wp.x <= f.x + hw && wp.z >= f.z - hd && wp.z <= f.z + hd) {
        _ctrl.setSelection(SelectionRef.furniture(f.id));
        return;
      }
    }
    for (int i = _ctrl.project.rooms.length - 1; i >= 0; i--) {
      final r = _ctrl.project.rooms[i];
      if (wp.x >= r.x && wp.x <= r.x + r.w && wp.z >= r.z && wp.z <= r.z + r.d) {
        _ctrl.setSelection(SelectionRef.room(r.id));
        return;
      }
    }
    _ctrl.setSelection(null);
  }

  void _handle2DStart(ScaleStartDetails d, Size size) {
    _baseScale2d = _ctrl.cam2dScale;
    _dragStartScreen = d.localFocalPoint;
    if (d.pointerCount > 1) {
      _dragKind = 'pinch';
      return;
    }

    final wp = screenToWorld2D(d.localFocalPoint, size, _ctrl);

    // Resize handle check
    final selRoom = _ctrl.selectedRoom;
    if (selRoom != null) {
      final hp = worldToScreen2D(selRoom.x + selRoom.w, selRoom.z + selRoom.d, size, _ctrl);
      if ((d.localFocalPoint - hp).distance < 22) {
        _ctrl.pushHistory();
        _dragKind = 'resize';
        _dragId = selRoom.id;
        _origX = wp.x;
        _origZ = wp.z;
        _origW = selRoom.w;
        _origD = selRoom.d;
        return;
      }
    }

    // Furniture hit
    for (int i = _ctrl.project.furniture.length - 1; i >= 0; i--) {
      final f = _ctrl.project.furniture[i];
      final hw = (f.rot % 180 == 0 ? f.w : f.d) / 2;
      final hd = (f.rot % 180 == 0 ? f.d : f.w) / 2;
      if (wp.x >= f.x - hw && wp.x <= f.x + hw && wp.z >= f.z - hd && wp.z <= f.z + hd) {
        _ctrl.setSelection(SelectionRef.furniture(f.id));
        _ctrl.pushHistory();
        _dragKind = 'furn';
        _dragId = f.id;
        _origX = f.x;
        _origZ = f.z;
        return;
      }
    }

    // Room hit
    for (int i = _ctrl.project.rooms.length - 1; i >= 0; i--) {
      final r = _ctrl.project.rooms[i];
      if (wp.x >= r.x && wp.x <= r.x + r.w && wp.z >= r.z && wp.z <= r.z + r.d) {
        _ctrl.setSelection(SelectionRef.room(r.id));
        _ctrl.pushHistory();
        _dragKind = 'room';
        _dragId = r.id;
        _origX = r.x;
        _origZ = r.z;
        return;
      }
    }

    _dragKind = 'pan';
    _origX = _ctrl.cam2dCx;
    _origZ = _ctrl.cam2dCz;
  }

  void _handle2DUpdate(ScaleUpdateDetails d, Size size) {
    if (d.pointerCount > 1 || _dragKind == 'pinch') {
      _ctrl.cam2dScale = (_baseScale2d * d.scale).clamp(12.0, 90.0);
      _ctrl.refresh();
      return;
    }
    if (_dragStartScreen == null || _dragKind == null) return;
    final startW = screenToWorld2D(_dragStartScreen!, size, _ctrl);
    final currW = screenToWorld2D(d.localFocalPoint, size, _ctrl);

    if (_dragKind == 'pan') {
      final deltaPx = d.localFocalPoint - _dragStartScreen!;
      _ctrl.cam2dCx = _origX - deltaPx.dx / _ctrl.cam2dScale;
      _ctrl.cam2dCz = _origZ - deltaPx.dy / _ctrl.cam2dScale;
      _ctrl.refresh();
    } else if (_dragKind == 'room') {
      final r = _ctrl.project.rooms.where((x) => x.id == _dragId).firstOrNull;
      if (r != null) {
        r.x = snapGrid(_origX + (currW.x - startW.x));
        r.z = snapGrid(_origZ + (currW.z - startW.z));
        _ctrl.refresh();
      }
    } else if (_dragKind == 'resize') {
      final r = _ctrl.project.rooms.where((x) => x.id == _dragId).firstOrNull;
      if (r != null) {
        r.w = math.max(1.5, snapGrid(_origW + (currW.x - _origX)));
        r.d = math.max(1.5, snapGrid(_origD + (currW.z - _origZ)));
        _ctrl.refresh();
      }
    } else if (_dragKind == 'furn') {
      final f = _ctrl.project.furniture.where((x) => x.id == _dragId).firstOrNull;
      if (f != null) {
        f.x = ((_origX + (currW.x - startW.x)) * 10).round() / 10;
        f.z = ((_origZ + (currW.z - startW.z)) * 10).round() / 10;
        _ctrl.refresh();
      }
    }
  }

  Widget _build3DPane(BuildContext context) {
    return Stack(
      children: [
        GestureDetector(
          onScaleStart: (d) {
            _baseZoom3d = _ctrl.zoom3d;
          },
          onScaleUpdate: (d) {
            if (d.pointerCount > 1) {
              _ctrl.zoom3d = (_baseZoom3d * d.scale).clamp(0.55, 2.4);
              _ctrl.refresh();
            } else {
              _ctrl.orbit3D(d.focalPointDelta.dx, d.focalPointDelta.dy);
            }
          },
          child: SizedBox.expand(
            child: CustomPaint(
              painter: House3DPainter(ctrl: _ctrl),
            ),
          ),
        ),
        // Time of day lighting pills
        Positioned(
          top: 10,
          right: 10,
          left: 10,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FloatPill(
                  padding: const EdgeInsets.all(3),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: LightingMood.values.map((m) {
                      final active = _ctrl.lightingMood == m;
                      return GestureDetector(
                        onTap: () => _ctrl.setLightingMood(m),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: active ? kBrand : Colors.transparent,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(
                            lightingFor(m).label,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: active ? Colors.white : null,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(width: 8),
                _FloatPill(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  child: const Text(
                    'اسحب للدوران 360°',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Camera presets + cutaway wall height slider
        Positioned(
          bottom: 12,
          right: 10,
          left: 10,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _FloatPill(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('الجدران', style: TextStyle(fontSize: 11.5)),
                    SizedBox(
                      width: 96,
                      child: Slider(
                        value: _ctrl.wallHeight,
                        min: 0.0,
                        max: 3.2,
                        onChanged: _ctrl.setWallHeight,
                      ),
                    ),
                    Text(
                      '${_ctrl.wallHeight.toStringAsFixed(1)}م',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              _FloatPill(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _MiniCamBtn('جوي', () => _ctrl.setCameraPreset('iso')),
                    _MiniCamBtn('أمامي', () => _ctrl.setCameraPreset('front')),
                    _MiniCamBtn('علوي', () => _ctrl.setCameraPreset('top')),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.add, size: 17),
                      onPressed: () => _ctrl.zoom3DBy(1.16),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.remove, size: 17),
                      onPressed: () => _ctrl.zoom3DBy(0.85),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FloatPill extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const _FloatPill({
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface.withValues(alpha: 0.90),
      elevation: 2,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.7)),
        ),
        child: child,
      ),
    );
  }
}

class _MiniCamBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _MiniCamBtn(this.label, this.onTap);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool accent;
  const _DockItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = accent ? kBrand : Theme.of(context).colorScheme.onSurface;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color),
            ),
          ],
        ),
      ),
    );
  }
}
