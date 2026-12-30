import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/house_models.dart';
import '../state/project_controller.dart';

const Color kBrand = Color(0xFFB4693A);

void showAppSnack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(msg, textAlign: TextAlign.center),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 1600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
}

Widget _sheetHandle(BuildContext context) => Container(
  width: 40,
  height: 4,
  margin: const EdgeInsets.only(top: 10, bottom: 12),
  decoration: BoxDecoration(
    color: Theme.of(context).colorScheme.outlineVariant,
    borderRadius: BorderRadius.circular(99),
  ),
);

Future<void> showAddSheet(BuildContext context, ProjectController ctrl) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.68,
        minChildSize: 0.42,
        maxChildSize: 0.90,
        builder: (_, scroll) => Column(
          children: [
            _sheetHandle(ctx),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  const Text(
                    'إضافة إلى التصميم',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'غرفة جديدة',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 1.45,
                    ),
                    itemCount: kRoomTemplates.length,
                    itemBuilder: (_, i) {
                      final t = kRoomTemplates[i];
                      return _CatalogTile(
                        icon: t.icon,
                        label: t.name,
                        onTap: () {
                          ctrl.addRoom(t);
                          Navigator.pop(ctx);
                          showAppSnack(context, 'تمت إضافة "${t.name}"');
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'أبواب ونوافذ (على الغرفة المحددة)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.sensor_door_outlined, size: 18),
                          label: const Text('إضافة باب'),
                          onPressed: () {
                            ctrl.addOpeningToSelectedRoom(OpeningKind.door);
                            Navigator.pop(ctx);
                            showAppSnack(context, 'تمت إضافة باب للغرفة');
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.window_outlined, size: 18),
                          label: const Text('إضافة نافذة'),
                          onPressed: () {
                            ctrl.addOpeningToSelectedRoom(OpeningKind.window);
                            Navigator.pop(ctx);
                            showAppSnack(context, 'تمت إضافة نافذة للغرفة');
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'أثاث وديكور',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 1.45,
                    ),
                    itemCount: kFurnitureTemplates.length,
                    itemBuilder: (_, i) {
                      final t = kFurnitureTemplates[i];
                      return _CatalogTile(
                        icon: t.icon,
                        label: t.name,
                        onTap: () {
                          ctrl.addFurniture(t);
                          Navigator.pop(ctx);
                          showAppSnack(context, 'تمت إضافة "${t.name}"');
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _CatalogTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _CatalogTile({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerHighest.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.65)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: kBrand),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showEditSheet(BuildContext context, ProjectController ctrl) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: AnimatedBuilder(
        animation: ctrl,
        builder: (_, _) {
          final room = ctrl.selectedRoom;
          final furn = ctrl.selectedFurniture;
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              left: 16,
              right: 16,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: _sheetHandle(ctx)),
                  if (room == null && furn == null) ...[
                    const SizedBox(height: 16),
                    const Icon(Icons.touch_app_outlined, size: 40, color: kBrand),
                    const SizedBox(height: 10),
                    const Text(
                      'اضغط على أي غرفة أو قطعة أثاث في مخطط 2D لتحديدها وتعديل خصائصها.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () {
                        ctrl.setViewMode(ViewMode.plan2d);
                        Navigator.pop(ctx);
                      },
                      child: const Text('فتح مخطط 2D للتحديد'),
                    ),
                    const SizedBox(height: 12),
                  ] else if (room != null) ...[
                    _RoomEditorBody(room: room, ctrl: ctrl, ctx: ctx),
                  ] else if (furn != null) ...[
                    _FurnEditorBody(furn: furn, ctrl: ctrl, ctx: ctx),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _RoomEditorBody extends StatelessWidget {
  final RoomItem room;
  final ProjectController ctrl;
  final BuildContext ctx;
  const _RoomEditorBody({required this.room, required this.ctrl, required this.ctx});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Text('خصائص الغرفة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const Spacer(),
            TextButton.icon(
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('نسخ'),
              onPressed: () {
                ctrl.duplicateSelectedRoom();
                showAppSnack(ctx, 'تم نسخ الغرفة');
              },
            ),
            TextButton.icon(
              icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
              label: const Text('حذف', style: TextStyle(color: Colors.red)),
              onPressed: () {
                ctrl.deleteSelected();
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          key: ValueKey('rn_${room.id}'),
          initialValue: room.name,
          decoration: const InputDecoration(
            labelText: 'اسم الغرفة',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => ctrl.updateSelectedRoom(name: v),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('العرض: ${room.w.toStringAsFixed(1)} م', style: const TextStyle(fontSize: 12)),
                  Slider(
                    value: room.w.clamp(1.5, 12.0),
                    min: 1.5,
                    max: 12.0,
                    divisions: 21,
                    onChanged: (v) => ctrl.updateSelectedRoom(w: v),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('العمق: ${room.d.toStringAsFixed(1)} م', style: const TextStyle(fontSize: 12)),
                  Slider(
                    value: room.d.clamp(1.5, 10.0),
                    min: 1.5,
                    max: 10.0,
                    divisions: 17,
                    onChanged: (v) => ctrl.updateSelectedRoom(d: v),
                  ),
                ],
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: kBrand.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('المساحة المحسوبة', style: TextStyle(fontSize: 12.5)),
              Text(
                '${room.area.toStringAsFixed(1)} م²',
                style: const TextStyle(fontWeight: FontWeight.w800, color: kBrand),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text('نوع الأرضية', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kFloorStyles.map((fs) {
            final active = room.floorId == fs.id;
            return _ColorSwatch(
              color: fs.base,
              tooltip: fs.label,
              active: active,
              onTap: () {
                ctrl.pushHistory();
                ctrl.updateSelectedRoom(floorId: fs.id);
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        const Text('لون الجدران', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kWallColors.map((wc) {
            final active = room.wallColor.toARGB32() == wc.color.toARGB32();
            return _ColorSwatch(
              color: wc.color,
              tooltip: wc.label,
              active: active,
              onTap: () {
                ctrl.pushHistory();
                ctrl.updateSelectedRoom(wallColor: wc.color);
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const Text('الأبواب والنوافذ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            const Spacer(),
            if (room.openings.isNotEmpty)
              TextButton(
                onPressed: ctrl.clearOpenings,
                child: const Text('مسح الكل', style: TextStyle(fontSize: 12)),
              ),
          ],
        ),
        if (room.openings.isEmpty)
          Text(
            'لا توجد فتحات مضافة لهذه الغرفة.',
            style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: List.generate(room.openings.length, (i) {
              final op = room.openings[i];
              return Chip(
                avatar: Icon(
                  op.kind == OpeningKind.door ? Icons.sensor_door_outlined : Icons.window_outlined,
                  size: 16,
                ),
                label: Text('${op.kind == OpeningKind.door ? 'باب' : 'نافذة'} (${op.side.labelAr})', style: const TextStyle(fontSize: 11.5)),
                onDeleted: () => ctrl.removeOpening(i),
              );
            }),
          ),
      ],
    );
  }
}

class _FurnEditorBody extends StatelessWidget {
  final FurnitureItem furn;
  final ProjectController ctrl;
  final BuildContext ctx;
  const _FurnEditorBody({required this.furn, required this.ctrl, required this.ctx});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                furn.name,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            TextButton.icon(
              icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
              label: const Text('حذف', style: TextStyle(color: Colors.red)),
              onPressed: () {
                ctrl.deleteSelected();
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.rotate_right),
                label: const Text('تدوير 90°'),
                onPressed: ctrl.rotateSelectedFurniture,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.copy),
                label: const Text('تكرار'),
                onPressed: ctrl.duplicateSelectedFurniture,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const Text('اللون', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: kFurnitureColors.map((c) {
            return _ColorSwatch(
              color: c,
              tooltip: '',
              active: furn.color.toARGB32() == c.toARGB32(),
              onTap: () => ctrl.recolorSelectedFurniture(c),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
      ],
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  final Color color;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;
  const _ColorSwatch({
    required this.color,
    required this.tooltip,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final child = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: active ? kBrand : const Color(0x40000000),
            width: active ? 3 : 1,
          ),
        ),
        child: active ? const Icon(Icons.check, size: 16, color: kBrand) : null,
      ),
    );
    return tooltip.isEmpty ? child : Tooltip(message: tooltip, child: child);
  }
}

Future<void> showStatsSheet(BuildContext context, ProjectController ctrl) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: AnimatedBuilder(
        animation: ctrl,
        builder: (_, _) {
          final total = ctrl.project.totalArea;
          final estCost = (total * ctrl.costPerSqm).round();
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.70,
            minChildSize: 0.45,
            maxChildSize: 0.92,
            builder: (_, scroll) => Column(
              children: [
                _sheetHandle(ctx),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'المساحات والتكلفة وإعدادات العرض',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const Divider(),
                Expanded(
                  child: ListView(
                    controller: scroll,
                    padding: const EdgeInsets.all(16),
                    children: [
                      Row(
                        children: [
                          Expanded(child: _StatCard('المساحة الإجمالية', '${total.toStringAsFixed(1)} م²')),
                          const SizedBox(width: 10),
                          Expanded(child: _StatCard('الغرف / الأثاث', '${ctrl.project.rooms.length} / ${ctrl.project.furniture.length}')),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(ctx).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('تكلفة التشطيب التقديرية'),
                                Text(
                                  '\$$estCost',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: kBrand),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Text('سعر المتر (\$):', style: TextStyle(fontSize: 12)),
                                Expanded(
                                  child: Slider(
                                    value: ctrl.costPerSqm.clamp(100, 1200),
                                    min: 100,
                                    max: 1200,
                                    divisions: 22,
                                    onChanged: ctrl.setCostPerSqm,
                                  ),
                                ),
                                Text('${ctrl.costPerSqm.round()}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text('توزيع مساحات الغرف', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      for (final r in ctrl.project.rooms) ...[
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            ctrl.setSelection(SelectionRef.room(r.id));
                            Navigator.pop(ctx);
                            showEditSheet(context, ctrl);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(r.name, style: const TextStyle(fontSize: 13)),
                                    Text(
                                      '${r.area.toStringAsFixed(1)} م² (${total > 0 ? (r.area / total * 100).round() : 0}%)',
                                      style: TextStyle(fontSize: 12, color: Theme.of(ctx).colorScheme.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                LinearProgressIndicator(
                                  value: total > 0 ? r.area / total : 0,
                                  minHeight: 6,
                                  borderRadius: BorderRadius.circular(99),
                                  color: kBrand,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const Divider(height: 24),
                      SwitchListTile(
                        title: const Text('إظهار أسماء الغرف والمساحات', style: TextStyle(fontSize: 13)),
                        value: ctrl.showLabels,
                        onChanged: (_) => ctrl.toggleLabels(),
                        contentPadding: EdgeInsets.zero,
                      ),
                      SwitchListTile(
                        title: const Text('إظهار الأبعاد بالمتر (2D)', style: TextStyle(fontSize: 13)),
                        value: ctrl.showDimensions,
                        onChanged: (_) => ctrl.toggleDimensions(),
                        contentPadding: EdgeInsets.zero,
                      ),
                      SwitchListTile(
                        title: const Text('إظهار سقف شفاف (3D)', style: TextStyle(fontSize: 13)),
                        value: ctrl.showRoof,
                        onChanged: (_) => ctrl.toggleRoof(),
                        contentPadding: EdgeInsets.zero,
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.refresh, color: Colors.red),
                        label: const Text('إعادة ضبط النموذج الحالي', style: TextStyle(color: Colors.red)),
                        onPressed: () {
                          ctrl.resetCurrentPreset();
                          Navigator.pop(ctx);
                          showAppSnack(context, 'تمت إعادة ضبط النموذج');
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  const _StatCard(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

Future<void> showProjectsSheet(BuildContext context, ProjectController ctrl) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: AnimatedBuilder(
        animation: ctrl,
        builder: (_, _) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: _sheetHandle(ctx)),
              const Text('المشاريع والنماذج الجاهزة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: ctrl.savedProjects.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (_, i) {
                    final p = ctrl.savedProjects[i];
                    final active = p.id == ctrl.project.id;
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: active ? kBrand : Theme.of(ctx).colorScheme.outlineVariant,
                        ),
                      ),
                      leading: Icon(Icons.home_work_outlined, color: active ? kBrand : null),
                      title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${p.totalArea.toStringAsFixed(1)} م² • ${p.rooms.length} غرف'),
                      onTap: () {
                        ctrl.loadProject(p);
                        Navigator.pop(ctx);
                        showAppSnack(context, 'تم فتح "${p.name}"');
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.save_outlined, size: 18),
                      label: const Text('حفظ نسخة'),
                      onPressed: () {
                        ctrl.saveCurrentAsCopy('${ctrl.project.name} (نسخة)');
                        showAppSnack(ctx, 'تم حفظ نسخة من المشروع');
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.code, size: 18),
                      label: const Text('نسخ JSON'),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: ctrl.project.toJsonString()));
                        if (ctx.mounted) showAppSnack(ctx, 'تم نسخ بيانات المشروع (JSON)');
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                icon: const Icon(Icons.file_download_outlined, size: 18),
                label: const Text('استيراد مشروع من JSON'),
                onPressed: () async {
                  Navigator.pop(ctx);
                  final controller = TextEditingController();
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (dctx) => Directionality(
                      textDirection: TextDirection.rtl,
                      child: AlertDialog(
                        title: const Text('استيراد مشروع (JSON)'),
                        content: TextField(
                          controller: controller,
                          maxLines: 5,
                          decoration: const InputDecoration(
                            hintText: 'الصق كود JSON هنا...',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(dctx, false), child: const Text('إلغاء')),
                          FilledButton(onPressed: () => Navigator.pop(dctx, true), child: const Text('استيراد')),
                        ],
                      ),
                    ),
                  );
                  if (ok == true && context.mounted) {
                    final success = ctrl.importProjectJson(controller.text);
                    showAppSnack(context, success ? 'تم استيراد المشروع بنجاح' : 'صيغة JSON غير صالحة');
                  }
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
