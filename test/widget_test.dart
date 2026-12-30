import 'package:dari_3d/main.dart';
import 'package:dari_3d/models/house_models.dart';
import 'package:dari_3d/state/project_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('HouseProject models & presets', () {
    test('Modern villa preset calculates exact total area', () {
      final villa = HouseProject.modernVilla();
      // 30 + 31.5 + 22.5 + 22.5 + 18 + 7.5 + 6 = 138.0 m²
      expect(villa.totalArea, closeTo(138.0, 0.01));
      expect(villa.rooms.length, 7);
      expect(villa.furniture.isNotEmpty, true);
    });

    test('JSON serialization roundtrip preserves rooms and furniture', () {
      final villa = HouseProject.modernVilla();
      final jsonStr = villa.toJsonString();
      final restored = HouseProject.fromJsonString(jsonStr);
      expect(restored.name, villa.name);
      expect(restored.rooms.length, villa.rooms.length);
      expect(restored.furniture.length, villa.furniture.length);
      expect(restored.totalArea, closeTo(villa.totalArea, 0.01));
    });

    test('Controller supports adding rooms, furniture, and undo', () {
      final ctrl = ProjectController();
      final initialRooms = ctrl.project.rooms.length;
      ctrl.addRoom(kRoomTemplates.first);
      expect(ctrl.project.rooms.length, initialRooms + 1);
      expect(ctrl.canUndo, true);
      ctrl.undo();
      expect(ctrl.project.rooms.length, initialRooms);
    });
  });

  testWidgets('Dari3DApp renders 3D view and switches to 2D cleanly', (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const Dari3DApp());
    await tester.pumpAndSettle();

    expect(find.textContaining('داري 3D'), findsOneWidget);
    expect(find.text('مخطط 2D'), findsOneWidget);
    expect(find.text('عرض 3D'), findsOneWidget);

    await tester.tap(find.text('مخطط 2D'));
    await tester.pumpAndSettle();
    expect(find.textContaining('اسحب الغرفة للتحريك'), findsOneWidget);

    await tester.tap(find.text('إضافة'));
    await tester.pumpAndSettle();
    expect(find.text('إضافة إلى التصميم'), findsOneWidget);
  });
}
