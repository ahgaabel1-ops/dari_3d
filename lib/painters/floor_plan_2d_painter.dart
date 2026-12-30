import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/house_models.dart';
import '../state/project_controller.dart';

Offset worldToScreen2D(
  double wx,
  double wz,
  Size size,
  ProjectController ctrl,
) {
  return Offset(
    size.width / 2 + (wx - ctrl.cam2dCx) * ctrl.cam2dScale,
    size.height / 2 + (wz - ctrl.cam2dCz) * ctrl.cam2dScale,
  );
}

({double x, double z}) screenToWorld2D(
  Offset sp,
  Size size,
  ProjectController ctrl,
) {
  return (
    x: ctrl.cam2dCx + (sp.dx - size.width / 2) / ctrl.cam2dScale,
    z: ctrl.cam2dCz + (sp.dy - size.height / 2) / ctrl.cam2dScale,
  );
}

class FloorPlan2DPainter extends CustomPainter {
  final ProjectController ctrl;
  final bool isDark;

  FloorPlan2DPainter({required this.ctrl, required this.isDark})
      : super(repaint: ctrl);

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..color = isDark ? const Color(0xFF1A1C21) : const Color(0xFFF4F0E8);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final s = ctrl.cam2dScale;

    // Metric grid
    if (ctrl.showGrid) {
      final tl = screenToWorld2D(Offset.zero, size, ctrl);
      final br = screenToWorld2D(Offset(size.width, size.height), size, ctrl);
      final majorPaint = Paint()
        ..color = isDark
            ? const Color(0x18FFFFFF)
            : const Color(0x245A4E3E)
        ..strokeWidth = 1.0;
      final minorPaint = Paint()
        ..color = isDark
            ? const Color(0x0AFFFFFF)
            : const Color(0x105A4E3E)
        ..strokeWidth = 0.8;

      final startX = (tl.x / 0.5).floor() * 0.5;
      for (double gx = startX; gx <= br.x + 0.5; gx += 0.5) {
        final px = worldToScreen2D(gx, 0, size, ctrl).dx;
        final major = (gx - gx.round()).abs() < 0.01;
        canvas.drawLine(
          Offset(px, 0),
          Offset(px, size.height),
          major ? majorPaint : minorPaint,
        );
      }
      final startZ = (tl.z / 0.5).floor() * 0.5;
      for (double gz = startZ; gz <= br.z + 0.5; gz += 0.5) {
        final py = worldToScreen2D(0, gz, size, ctrl).dy;
        final major = (gz - gz.round()).abs() < 0.01;
        canvas.drawLine(
          Offset(0, py),
          Offset(size.width, py),
          major ? majorPaint : minorPaint,
        );
      }
    }

    // Room floor fills + subtle architectural hatching
    for (final r in ctrl.project.rooms) {
      final p = worldToScreen2D(r.x, r.z, size, ctrl);
      final rect = Rect.fromLTWH(p.dx, p.dy, r.w * s, r.d * s);
      final fs = floorStyleById(r.floorId);

      // Drop shadow
      canvas.drawRect(
        rect.shift(const Offset(3, 4)),
        Paint()..color = isDark ? const Color(0x4D000000) : const Color(0x1632281C),
      );

      // Base floor
      canvas.drawRect(rect, Paint()..color = fs.base);

      // Floor pattern
      canvas.save();
      canvas.clipRect(rect);
      final patPaint = Paint()
        ..color = fs.alt.withValues(alpha: 0.48)
        ..strokeWidth = 0.9;
      if (fs.pattern == FloorPattern.wood) {
        final step = math.max(6.0, s * 0.28);
        for (double y = rect.top; y < rect.bottom; y += step) {
          canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), patPaint);
        }
      } else if (fs.pattern == FloorPattern.tile ||
          fs.pattern == FloorPattern.stone) {
        final step = math.max(9.0, s * 0.62);
        for (double x = rect.left; x < rect.right; x += step) {
          canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), patPaint);
        }
        for (double y = rect.top; y < rect.bottom; y += step) {
          canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), patPaint);
        }
      }
      canvas.restore();
    }

    // Furniture top-down architectural symbols
    for (final f in ctrl.project.furniture) {
      final p = worldToScreen2D(f.x, f.z, size, ctrl);
      final isSel = ctrl.selection == SelectionRef.furniture(f.id);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(f.rot * math.pi / 180.0);
      final fw = f.w * s;
      final fd = f.d * s;
      final rrect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: fw, height: fd),
        Radius.circular(math.min(6.0, math.min(fw, fd) * 0.14)),
      );

      if (f.type == 'plant') {
        canvas.drawCircle(
          const Offset(2, 3),
          fw * 0.46,
          Paint()..color = const Color(0x28000000),
        );
        canvas.drawCircle(Offset.zero, fw * 0.45, Paint()..color = f.color);
        canvas.drawCircle(
          Offset(-fw * 0.1, -fw * 0.1),
          fw * 0.24,
          Paint()..color = const Color(0xFF6AA164),
        );
      } else {
        canvas.drawRRect(
          rrect,
          Paint()..color = f.type == 'rug' ? f.color.withValues(alpha: 0.68) : f.color,
        );
        if (f.type != 'rug') {
          canvas.drawRRect(
            rrect,
            Paint()
              ..color = const Color(0x70231E19)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.1,
          );
        }
        if (f.type == 'bed') {
          final white = Paint()..color = Colors.white;
          canvas.drawRect(Rect.fromLTWH(-fw * 0.4, -fd * 0.42, fw * 0.34, fd * 0.22), white);
          canvas.drawRect(Rect.fromLTWH(fw * 0.06, -fd * 0.42, fw * 0.34, fd * 0.22), white);
          canvas.drawRect(
            Rect.fromLTWH(-fw * 0.46, -fd * 0.1, fw * 0.92, fd * 0.54),
            Paint()..color = Colors.white.withValues(alpha: 0.38),
          );
        } else if (f.type == 'sofa') {
          canvas.drawRect(
            Rect.fromLTWH(-fw * 0.48, fd * 0.22, fw * 0.96, fd * 0.25),
            Paint()..color = const Color(0x28000000),
          );
        } else if (f.type == 'kitchen') {
          canvas.drawCircle(
            Offset(-fw * 0.26, 0),
            math.min(fw, fd) * 0.2,
            Paint()..color = const Color(0xFF4F4A45),
          );
          canvas.drawRect(
            Rect.fromLTWH(fw * 0.12, -fd * 0.3, fw * 0.26, fd * 0.6),
            Paint()..color = const Color(0xFFB9C9CF),
          );
        } else if (f.type == 'tub') {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset.zero, width: fw * 0.8, height: fd * 0.66),
              const Radius.circular(8),
            ),
            Paint()..color = const Color(0xFFC8E4EC),
          );
        }
      }

      if (isSel) {
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: fw + 8, height: fd + 8),
          Paint()
            ..color = const Color(0xFFB4693A)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4,
        );
      }
      canvas.restore();
    }

    // Walls, openings, labels, dimensions, resize handle
    for (final r in ctrl.project.rooms) {
      final p = worldToScreen2D(r.x, r.z, size, ctrl);
      final rect = Rect.fromLTWH(p.dx, p.dy, r.w * s, r.d * s);
      final isSel = ctrl.selection == SelectionRef.room(r.id);

      canvas.drawRect(
        rect,
        Paint()
          ..color = isSel
              ? const Color(0xFFB4693A)
              : (r.isRail ? const Color(0xFF7A7065) : const Color(0xFF352E27))
          ..style = PaintingStyle.stroke
          ..strokeWidth = r.isRail
              ? math.max(2.0, s * 0.08)
              : math.max(4.0, s * kWallThick),
      );

      // Openings (doors & windows)
      for (final op in r.openings) {
        final lenPx = op.width * s;
        Offset p1, p2;
        double dx = 0, dy = 0;
        switch (op.side) {
          case WallSide.n:
            final cx = rect.left + rect.width * op.offset;
            p1 = Offset(cx - lenPx / 2, rect.top);
            p2 = Offset(cx + lenPx / 2, rect.top);
            dy = 1;
            break;
          case WallSide.s:
            final cx = rect.left + rect.width * op.offset;
            p1 = Offset(cx - lenPx / 2, rect.bottom);
            p2 = Offset(cx + lenPx / 2, rect.bottom);
            dy = -1;
            break;
          case WallSide.w:
            final cy = rect.top + rect.height * op.offset;
            p1 = Offset(rect.left, cy - lenPx / 2);
            p2 = Offset(rect.left, cy + lenPx / 2);
            dx = 1;
            break;
          case WallSide.e:
            final cy = rect.top + rect.height * op.offset;
            p1 = Offset(rect.right, cy - lenPx / 2);
            p2 = Offset(rect.right, cy + lenPx / 2);
            dx = -1;
            break;
        }

        // Gap cutout
        canvas.drawLine(
          p1,
          p2,
          Paint()
            ..color = floorStyleById(r.floorId).base
            ..strokeWidth = math.max(6.0, s * kWallThick + 3.0),
        );

        if (op.kind == OpeningKind.window) {
          canvas.drawLine(
            p1,
            p2,
            Paint()
              ..color = const Color(0xFF4DA0BE)
              ..strokeWidth = math.max(3.0, s * 0.09),
          );
          canvas.drawLine(
            p1,
            p2,
            Paint()
              ..color = const Color(0xFFDFF5FC)
              ..strokeWidth = 1.0,
          );
        } else {
          final doorEnd = (op.side == WallSide.n || op.side == WallSide.s)
              ? Offset(p1.dx, p1.dy + dy * lenPx * 0.72)
              : Offset(p1.dx + dx * lenPx * 0.72, p1.dy);
          canvas.drawLine(
            p1,
            doorEnd,
            Paint()
              ..color = const Color(0xFF8B5733)
              ..strokeWidth = 2.4,
          );
          final radius = lenPx * 0.72;
          final startAngle = switch (op.side) {
            WallSide.n => 0.0,
            WallSide.s => -math.pi / 2,
            WallSide.w => 0.0,
            WallSide.e => math.pi / 2,
          };
          canvas.drawArc(
            Rect.fromCircle(center: p1, radius: radius),
            startAngle,
            math.pi / 2,
            false,
            Paint()
              ..color = const Color(0x738B5733)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.1,
          );
        }
      }

      // Labels + area
      if (ctrl.showLabels && rect.width > 54 && rect.height > 40) {
        final nameTp = TextPainter(
          text: TextSpan(
            text: r.name,
            style: const TextStyle(
              color: Color(0xFF2D2620),
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.rtl,
          maxLines: 1,
          ellipsis: '…',
        )..layout(maxWidth: rect.width - 14);

        final areaTp = TextPainter(
          text: TextSpan(
            text: '${r.area.toStringAsFixed(1)} م²',
            style: const TextStyle(
              color: Color(0xFF6B5B4A),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          textDirection: TextDirection.rtl,
        )..layout();

        final pillW = math.min(rect.width - 8, math.max(nameTp.width, areaTp.width) + 16);
        final pillH = nameTp.height + areaTp.height + 8;
        final pill = RRect.fromRectAndRadius(
          Rect.fromCenter(center: rect.center, width: pillW, height: pillH),
          const Radius.circular(8),
        );
        canvas.drawRRect(pill, Paint()..color = const Color(0xDCFFFCF7));
        nameTp.paint(
          canvas,
          Offset(rect.center.dx - nameTp.width / 2, rect.center.dy - pillH / 2 + 4),
        );
        areaTp.paint(
          canvas,
          Offset(rect.center.dx - areaTp.width / 2, rect.center.dy - pillH / 2 + 4 + nameTp.height),
        );
      }

      // Metric dimensions
      if (ctrl.showDimensions && rect.width > 62 && rect.height > 52) {
        _drawMiniText(
          canvas,
          '${r.w.toStringAsFixed(1)} م',
          Offset(rect.center.dx, rect.bottom - 10),
          isDark ? const Color(0xFF3E342A) : const Color(0xFF5E4E3E),
        );
        canvas.save();
        canvas.translate(rect.left + 11, rect.center.dy);
        canvas.rotate(-math.pi / 2);
        _drawMiniText(
          canvas,
          '${r.d.toStringAsFixed(1)} م',
          Offset.zero,
          isDark ? const Color(0xFF3E342A) : const Color(0xFF5E4E3E),
        );
        canvas.restore();
      }

      // Resize corner handle
      if (isSel) {
        final h = rect.bottomRight;
        canvas.drawCircle(h, 9, Paint()..color = const Color(0xFFB4693A));
        canvas.drawCircle(
          h,
          9,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
      }
    }
  }

  void _drawMiniText(Canvas canvas, String text, Offset center, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant FloorPlan2DPainter oldDelegate) => true;
}
