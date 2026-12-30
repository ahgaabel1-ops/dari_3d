import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/house_models.dart';
import '../state/project_controller.dart';

class _Vec3 {
  final double x, y, z;
  const _Vec3(this.x, this.y, this.z);
}

class _Face3D {
  final List<Offset> pts;
  final double depth;
  final Color fill;
  final Color? stroke;
  const _Face3D(this.pts, this.depth, this.fill, this.stroke);
}

class _Cam3D {
  final double cx, cy, cz;
  final double fx, fy, fz;
  final double rx, ry, rz;
  final double ux, uy, uz;
  final double width, height, fov;

  const _Cam3D({
    required this.cx,
    required this.cy,
    required this.cz,
    required this.fx,
    required this.fy,
    required this.fz,
    required this.rx,
    required this.ry,
    required this.rz,
    required this.ux,
    required this.uy,
    required this.uz,
    required this.width,
    required this.height,
    required this.fov,
  });

  ({Offset pt, double z})? project(double x, double y, double z) {
    final dx = x - cx, dy = y - cy, dz = z - cz;
    final pz = dx * fx + dy * fy + dz * fz;
    if (pz <= 0.4) return null;
    final px = dx * rx + dy * ry + dz * rz;
    final py = dx * ux + dy * uy + dz * uz;
    final k = fov / pz;
    return (pt: Offset(width / 2 + px * k, height / 2 - py * k), z: pz);
  }
}

class House3DPainter extends CustomPainter {
  final ProjectController ctrl;

  House3DPainter({required this.ctrl}) : super(repaint: ctrl);

  @override
  void paint(Canvas canvas, Size size) {
    final tp = lightingFor(ctrl.lightingMood);

    // Sky backdrop gradient
    final skyRect = Offset.zero & size;
    canvas.drawRect(
      skyRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tp.skyTop, tp.skyBottom],
        ).createShader(skyRect),
    );

    final b = ctrl.project.bounds;
    final cam = _buildCamera(size, b);

    // Ground lawn slab & earth plinth
    const pad = 2.6;
    final groundFaces = <_Face3D>[];
    _pushBox(
      groundFaces, cam, tp,
      b.minX - pad, -0.45, b.minZ - pad,
      b.maxX + pad, 0, b.maxZ + pad,
      const Color(0xFF8F7D69),
      topColor: tp.grass,
      stroke: const Color(0x14000000),
    );
    _sortAndDraw(canvas, groundFaces);

    // Soft cast shadow from house footprint
    final shLen = (ctrl.wallHeight * 0.72) / math.max(0.35, tp.sunY);
    final ox = -tp.sunX * shLen;
    final oz = -tp.sunZ * shLen;
    final shadowPaint = Paint()
      ..color = Color.fromRGBO(15, 18, 28, tp.shadowAlpha);
    for (final r in ctrl.project.rooms) {
      if (r.isRail) continue;
      final p0 = cam.project(r.x + ox, 0.015, r.z + oz);
      final p1 = cam.project(r.x + r.w + ox, 0.015, r.z + oz);
      final p2 = cam.project(r.x + r.w + ox, 0.015, r.z + r.d + oz);
      final p3 = cam.project(r.x + ox, 0.015, r.z + r.d + oz);
      if (p0 != null && p1 != null && p2 != null && p3 != null) {
        final path = Path()
          ..moveTo(p0.pt.dx, p0.pt.dy)
          ..lineTo(p1.pt.dx, p1.pt.dy)
          ..lineTo(p2.pt.dx, p2.pt.dy)
          ..lineTo(p3.pt.dx, p3.pt.dy)
          ..close();
        canvas.drawPath(path, shadowPaint);
      }
    }

    // Room floor slabs
    final floorFaces = <_Face3D>[];
    for (final r in ctrl.project.rooms) {
      final fs = floorStyleById(r.floorId);
      final isSel = ctrl.selection == SelectionRef.room(r.id);
      _pushBox(
        floorFaces, cam, tp,
        r.x, 0, r.z,
        r.x + r.w, 0.07, r.z + r.d,
        const Color(0xFF9E9284),
        topColor: fs.base,
        stroke: isSel ? const Color(0xFFB4693A) : const Color(0x283C3228),
      );
    }
    _sortAndDraw(canvas, floorFaces);

    // Night interior warm radial glow
    if (tp.lampGlow > 0.1) {
      for (final r in ctrl.project.rooms) {
        if (r.isRail) continue;
        final pc = cam.project(r.x + r.w / 2, 0.1, r.z + r.d / 2);
        if (pc == null) continue;
        final rad = math.max(24.0, (cam.fov / pc.z) * math.min(r.w, r.d) * 0.65);
        canvas.drawCircle(
          pc.pt,
          rad,
          Paint()
            ..shader = RadialGradient(
              colors: [
                Color.fromRGBO(255, 212, 130, 0.50 * tp.lampGlow),
                const Color(0x00FFD482),
              ],
            ).createShader(Rect.fromCircle(center: pc.pt, radius: rad)),
        );
      }
    }

    // Main depth-sorted 3D geometry: furniture + subdivided walls
    final faces = <_Face3D>[];
    for (final f in ctrl.project.furniture) {
      _addFurniture(faces, cam, tp, f);
    }
    for (final r in ctrl.project.rooms) {
      for (final side in WallSide.values) {
        _addWallWithOpenings(faces, cam, tp, r, side, ctrl.wallHeight);
      }
    }

    // Optional translucent cutaway roof
    if (ctrl.showRoof && ctrl.wallHeight > 0.5) {
      for (final r in ctrl.project.rooms) {
        if (r.isRail) continue;
        _pushBox(
          faces, cam, tp,
          r.x - 0.12, ctrl.wallHeight, r.z - 0.12,
          r.x + r.w + 0.12, ctrl.wallHeight + 0.14, r.z + r.d + 0.12,
          const Color(0xFFB97B55),
          topColor: const Color(0xFFC98D66),
          alpha: 0.36,
          bias: -1.5,
          stroke: const Color(0x66643C23),
        );
      }
    }

    _sortAndDraw(canvas, faces);

    // Floating Arabic room labels
    if (ctrl.showLabels) {
      final isNight = ctrl.lightingMood == LightingMood.night;
      for (final r in ctrl.project.rooms) {
        final pc = cam.project(
          r.x + r.w / 2,
          math.max(0.25, ctrl.wallHeight * 0.45),
          r.z + r.d / 2,
        );
        if (pc == null) continue;
        final textPainter = TextPainter(
          text: TextSpan(
            text: r.name,
            style: TextStyle(
              color: isNight ? const Color(0xFFF3EFE6) : const Color(0xFF2D2620),
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.rtl,
        )..layout();
        final w = textPainter.width + 14;
        const h = 22.0;
        final pill = RRect.fromRectAndRadius(
          Rect.fromCenter(center: pc.pt, width: w, height: h),
          const Radius.circular(11),
        );
        canvas.drawRRect(
          pill,
          Paint()
            ..color = isNight
                ? const Color(0xC8141926)
                : const Color(0xD4FFFCF7),
        );
        textPainter.paint(
          canvas,
          Offset(pc.pt.dx - textPainter.width / 2, pc.pt.dy - textPainter.height / 2),
        );
      }
    }
  }

  _Cam3D _buildCamera(Size size, ProjectBounds b) {
    final pitch = ctrl.pitch.clamp(0.16, 1.48);
    final yaw = ctrl.yaw;
    final radius = math.max(12.0, math.sqrt(b.width * b.width + b.depth * b.depth) * 1.15);
    final dist = radius / ctrl.zoom3d;
    final tx = ctrl.target3dX;
    final ty = ctrl.wallHeight * 0.35;
    final tz = ctrl.target3dZ;

    final cx = tx + dist * math.cos(pitch) * math.sin(yaw);
    final cy = ty + dist * math.sin(pitch);
    final cz = tz + dist * math.cos(pitch) * math.cos(yaw);

    var fx = tx - cx, fy = ty - cy, fz = tz - cz;
    final fl = math.sqrt(fx * fx + fy * fy + fz * fz);
    fx /= fl; fy /= fl; fz /= fl;

    var rx = -fz, ry = 0.0, rz = fx;
    final rl = math.sqrt(rx * rx + rz * rz);
    final safeRl = rl == 0 ? 1.0 : rl;
    rx /= safeRl; rz /= safeRl;

    final ux = ry * fz - rz * fy;
    final uy = rz * fx - rx * fz;
    final uz = rx * fy - ry * fx;

    return _Cam3D(
      cx: cx, cy: cy, cz: cz,
      fx: fx, fy: fy, fz: fz,
      rx: rx, ry: ry, rz: rz,
      ux: ux, uy: uy, uz: uz,
      width: size.width,
      height: size.height,
      fov: math.min(size.width, size.height) * 1.08,
    );
  }

  Color _shade(Color base, double nx, double ny, double nz, LightingPreset tp, {double alpha = 1.0, bool emissive = false}) {
    if (emissive) return base.withValues(alpha: alpha);
    final sl = math.sqrt(tp.sunX * tp.sunX + tp.sunY * tp.sunY + tp.sunZ * tp.sunZ);
    final dot = math.max(0.0, (nx * tp.sunX + ny * tp.sunY + nz * tp.sunZ) / sl);
    final lum = tp.ambient + tp.diffuse * dot;
    final r = (base.r * 255.0 * lum * (0.6 + 0.4 * tp.tintR)).clamp(0, 255).round();
    final g = (base.g * 255.0 * lum * (0.6 + 0.4 * tp.tintG)).clamp(0, 255).round();
    final b = (base.b * 255.0 * lum * (0.6 + 0.4 * tp.tintB)).clamp(0, 255).round();
    return Color.fromRGBO(r, g, b, alpha);
  }

  void _pushBox(
    List<_Face3D> out,
    _Cam3D cam,
    LightingPreset tp,
    double x0,
    double y0,
    double z0,
    double x1,
    double y1,
    double z1,
    Color color, {
    Color? topColor,
    double alpha = 1.0,
    Color? stroke,
    double bias = 0.0,
    bool emissive = false,
    bool doubleSided = false,
  }) {
    void emit(List<_Vec3> pts, double nx, double ny, double nz, Color c) {
      final midX = (pts[0].x + pts[2].x) * 0.5;
      final midY = (pts[0].y + pts[2].y) * 0.5;
      final midZ = (pts[0].z + pts[2].z) * 0.5;
      if (alpha >= 0.99 && !doubleSided) {
        if ((cam.cx - midX) * nx + (cam.cy - midY) * ny + (cam.cz - midZ) * nz <= 0) {
          return;
        }
      }
      final projected = <Offset>[];
      for (final p in pts) {
        final q = cam.project(p.x, p.y, p.z);
        if (q == null) return;
        projected.add(q.pt);
      }
      final depth = (midX - cam.cx) * cam.fx + (midY - cam.cy) * cam.fy + (midZ - cam.cz) * cam.fz + bias;
      out.add(_Face3D(projected, depth, _shade(c, nx, ny, nz, tp, alpha: alpha, emissive: emissive), stroke));
    }

    emit([_Vec3(x0, y1, z0), _Vec3(x1, y1, z0), _Vec3(x1, y1, z1), _Vec3(x0, y1, z1)], 0, 1, 0, topColor ?? color);
    if (y0 > 0.05) {
      emit([_Vec3(x0, y0, z1), _Vec3(x1, y0, z1), _Vec3(x1, y0, z0), _Vec3(x0, y0, z0)], 0, -1, 0, color);
    }
    emit([_Vec3(x0, y0, z1), _Vec3(x1, y0, z1), _Vec3(x1, y1, z1), _Vec3(x0, y1, z1)], 0, 0, 1, color);
    emit([_Vec3(x1, y0, z0), _Vec3(x0, y0, z0), _Vec3(x0, y1, z0), _Vec3(x1, y1, z0)], 0, 0, -1, color);
    emit([_Vec3(x1, y0, z1), _Vec3(x1, y0, z0), _Vec3(x1, y1, z0), _Vec3(x1, y1, z1)], 1, 0, 0, color);
    emit([_Vec3(x0, y0, z0), _Vec3(x0, y0, z1), _Vec3(x0, y1, z1), _Vec3(x0, y1, z0)], -1, 0, 0, color);
  }

  void _pushRotBox(
    List<_Face3D> out,
    _Cam3D cam,
    LightingPreset tp,
    double cx,
    double y0,
    double cz,
    double w,
    double h,
    double d,
    double rotDeg,
    Color color, {
    Color? topColor,
    double bias = 0.0,
    Color stroke = const Color(0x1C000000),
  }) {
    final ang = rotDeg * math.pi / 180.0;
    final cos = math.cos(ang), sin = math.sin(ang);
    final hw = w / 2, hd = d / 2, y1 = y0 + h;
    _Vec3 tr(double lx, double ly, double lz) =>
        _Vec3(cx + lx * cos - lz * sin, ly, cz + lx * sin + lz * cos);

    void emit(List<_Vec3> lpts, double lnx, double lny, double lnz, Color c) {
      final wpts = lpts.map((p) => tr(p.x, p.y, p.z)).toList();
      final nx = lnx * cos - lnz * sin;
      final ny = lny;
      final nz = lnx * sin + lnz * cos;
      final midX = (wpts[0].x + wpts[2].x) * 0.5;
      final midY = (wpts[0].y + wpts[2].y) * 0.5;
      final midZ = (wpts[0].z + wpts[2].z) * 0.5;
      if ((cam.cx - midX) * nx + (cam.cy - midY) * ny + (cam.cz - midZ) * nz <= 0) return;
      final projected = <Offset>[];
      for (final p in wpts) {
        final q = cam.project(p.x, p.y, p.z);
        if (q == null) return;
        projected.add(q.pt);
      }
      final depth = (midX - cam.cx) * cam.fx + (midY - cam.cy) * cam.fy + (midZ - cam.cz) * cam.fz + bias;
      out.add(_Face3D(projected, depth, _shade(c, nx, ny, nz, tp), stroke));
    }

    emit([_Vec3(-hw, y1, -hd), _Vec3(hw, y1, -hd), _Vec3(hw, y1, hd), _Vec3(-hw, y1, hd)], 0, 1, 0, topColor ?? color);
    emit([_Vec3(-hw, y0, hd), _Vec3(hw, y0, hd), _Vec3(hw, y1, hd), _Vec3(-hw, y1, hd)], 0, 0, 1, color);
    emit([_Vec3(hw, y0, -hd), _Vec3(-hw, y0, -hd), _Vec3(-hw, y1, -hd), _Vec3(hw, y1, -hd)], 0, 0, -1, color);
    emit([_Vec3(hw, y0, hd), _Vec3(hw, y0, -hd), _Vec3(hw, y1, -hd), _Vec3(hw, y1, hd)], 1, 0, 0, color);
    emit([_Vec3(-hw, y0, -hd), _Vec3(-hw, y0, hd), _Vec3(-hw, y1, hd), _Vec3(-hw, y1, -hd)], -1, 0, 0, color);
  }

  void _addWallWithOpenings(
    List<_Face3D> out,
    _Cam3D cam,
    LightingPreset tp,
    RoomItem room,
    WallSide side,
    double wallH,
  ) {
    if (wallH <= 0.04) return;
    final effH = room.isRail ? math.min(wallH, 0.95) : wallH;
    final t = room.isRail ? 0.09 : kWallThick;
    final ht = t / 2;
    final len = (side == WallSide.n || side == WallSide.s) ? room.w : room.d;
    final ops = room.openings.where((o) => o.side == side).toList();
    final isSel = ctrl.selection == SelectionRef.room(room.id);
    final wallCol = room.wallColor;
    final capCol = isSel
        ? const Color(0xFFC9865B)
        : (room.isRail ? const Color(0xFF9C9286) : const Color(0xFFDDD4C7));

    final cuts = <double>{0.0, len};
    for (double s = 1.4; s < len; s += 1.4) {
      cuts.add(double.parse(s.toStringAsFixed(2)));
    }
    for (final op in ops) {
      final c = op.offset * len;
      cuts.add((c - op.width / 2).clamp(0.08, len - 0.08));
      cuts.add((c + op.width / 2).clamp(0.08, len - 0.08));
    }
    final sorted = cuts.toList()..sort();

    void emitSpan(
      double u0,
      double u1,
      double y0,
      double y1,
      Color col,
      Color topC, {
      double alpha = 1.0,
      bool emissive = false,
      bool doubleSided = false,
      Color stroke = const Color(0x143C3228),
    }) {
      if (y1 - y0 <= 0.02 || u1 - u0 <= 0.02) return;
      double x0, x1, z0, z1;
      switch (side) {
        case WallSide.n:
          x0 = room.x + u0; x1 = room.x + u1; z0 = room.z - ht; z1 = room.z + ht;
          break;
        case WallSide.s:
          x0 = room.x + u0; x1 = room.x + u1; z0 = room.z + room.d - ht; z1 = room.z + room.d + ht;
          break;
        case WallSide.w:
          x0 = room.x - ht; x1 = room.x + ht; z0 = room.z + u0; z1 = room.z + u1;
          break;
        case WallSide.e:
          x0 = room.x + room.w - ht; x1 = room.x + room.w + ht; z0 = room.z + u0; z1 = room.z + u1;
          break;
      }
      _pushBox(
        out, cam, tp, x0, y0, z0, x1, y1, z1, col,
        topColor: topC, alpha: alpha, emissive: emissive,
        doubleSided: doubleSided, stroke: stroke,
      );
    }

    for (int i = 0; i < sorted.length - 1; i++) {
      final u0 = sorted[i], u1 = sorted[i + 1];
      if (u1 - u0 < 0.03) continue;
      final mid = (u0 + u1) / 2;
      WallOpening? hit;
      for (final op in ops) {
        final c = op.offset * len;
        if (mid >= c - op.width / 2 - 0.005 && mid <= c + op.width / 2 + 0.005) {
          hit = op;
          break;
        }
      }

      if (hit == null || room.isRail) {
        emitSpan(u0, u1, 0, effH, wallCol, capCol);
      } else if (hit.kind == OpeningKind.door) {
        final doorH = math.min(2.15, effH);
        if (effH > doorH + 0.05) emitSpan(u0, u1, doorH, effH, wallCol, capCol);
        emitSpan(u0, math.min(u1, u0 + 0.06), 0, doorH, const Color(0xFF7D4F2F), const Color(0xFF7D4F2F));
        emitSpan(math.max(u0, u1 - 0.06), u1, 0, doorH, const Color(0xFF7D4F2F), const Color(0xFF7D4F2F));
      } else {
        final sill = math.min(0.88, effH * 0.4);
        final head = math.min(2.15, effH - 0.15);
        emitSpan(u0, u1, 0, sill, wallCol, const Color(0xFFCBBBA8));
        if (effH > head + 0.05) emitSpan(u0, u1, head, effH, wallCol, capCol);
        if (head > sill + 0.1) {
          final isNight = tp.lampGlow > 0.5;
          emitSpan(
            u0, u1, sill, head,
            isNight ? const Color(0xFFFFDF9E) : const Color(0xFF8ED0E6),
            isNight ? const Color(0xFFFFDF9E) : const Color(0xFF8ED0E6),
            alpha: isNight ? 0.78 : 0.45,
            emissive: isNight,
            doubleSided: true,
            stroke: const Color(0x885B6C75),
          );
        }
      }
    }
  }

  void _addFurniture(List<_Face3D> out, _Cam3D cam, LightingPreset tp, FurnitureItem f) {
    const y0 = 0.07;
    final rot = f.rot.toDouble();
    final ang = rot * math.pi / 180.0;
    final col = f.color;

    if (f.type == 'rug') {
      _pushRotBox(out, cam, tp, f.x, y0, f.z, f.w, 0.03, f.d, rot, col, bias: 1.5, stroke: const Color(0x10000000));
    } else if (f.type == 'sofa') {
      _pushRotBox(out, cam, tp, f.x, y0, f.z, f.w, 0.42, f.d, rot, col);
      final offZ = f.d * 0.36;
      _pushRotBox(out, cam, tp, f.x - offZ * math.sin(ang), y0 + 0.42, f.z + offZ * math.cos(ang), f.w, 0.44, f.d * 0.28, rot, col);
      final offX = f.w * 0.44;
      _pushRotBox(out, cam, tp, f.x + offX * math.cos(ang), y0 + 0.42, f.z + offX * math.sin(ang), f.w * 0.12, 0.22, f.d, rot, col);
      _pushRotBox(out, cam, tp, f.x - offX * math.cos(ang), y0 + 0.42, f.z - offX * math.sin(ang), f.w * 0.12, 0.22, f.d, rot, col);
    } else if (f.type == 'bed') {
      _pushRotBox(out, cam, tp, f.x, y0, f.z, f.w, 0.32, f.d, rot, const Color(0xFF7D5638));
      _pushRotBox(out, cam, tp, f.x, y0 + 0.32, f.z, f.w * 0.94, 0.26, f.d * 0.94, rot, col, topColor: const Color(0xFFF6F2EB));
      final hbZ = -f.d * 0.45;
      _pushRotBox(out, cam, tp, f.x - hbZ * math.sin(ang), y0, f.z + hbZ * math.cos(ang), f.w, 1.05, 0.12, rot, const Color(0xFF66432A));
      final pwZ = -f.d * 0.28;
      final pwX = f.w * 0.24;
      _pushRotBox(out, cam, tp, f.x + pwX * math.cos(ang) - pwZ * math.sin(ang), y0 + 0.58, f.z + pwX * math.sin(ang) + pwZ * math.cos(ang), f.w * 0.36, 0.13, 0.42, rot, Colors.white);
      _pushRotBox(out, cam, tp, f.x - pwX * math.cos(ang) - pwZ * math.sin(ang), y0 + 0.58, f.z - pwX * math.sin(ang) + pwZ * math.cos(ang), f.w * 0.36, 0.13, 0.42, rot, Colors.white);
    } else if (f.type == 'dining' || f.type == 'table' || f.type == 'desk') {
      final th = f.type == 'table' ? 0.42 : 0.76;
      _pushRotBox(out, cam, tp, f.x, y0 + th - 0.07, f.z, f.w, 0.07, f.d, rot, col);
      final lx = f.w * 0.42, lz = f.d * 0.38;
      for (final sx in [-1, 1]) {
        for (final sz in [-1, 1]) {
          final wx = f.x + (sx * lx) * math.cos(ang) - (sz * lz) * math.sin(ang);
          final wz = f.z + (sx * lx) * math.sin(ang) + (sz * lz) * math.cos(ang);
          _pushRotBox(out, cam, tp, wx, y0, wz, 0.08, th - 0.07, 0.08, rot, const Color(0xFF5C4330));
        }
      }
      if (f.type == 'dining') {
        for (final sx in [-0.5, 0.5]) {
          for (final sz in [-0.72, 0.72]) {
            final cx = f.x + (sx * f.w * 0.65) * math.cos(ang) - (sz * f.d) * math.sin(ang);
            final cz = f.z + (sx * f.w * 0.65) * math.sin(ang) + (sz * f.d) * math.cos(ang);
            _pushRotBox(out, cam, tp, cx, y0, cz, 0.42, 0.45, 0.42, rot, const Color(0xFF6B5340));
          }
        }
      }
    } else if (f.type == 'kitchen') {
      _pushRotBox(out, cam, tp, f.x, y0, f.z, f.w, 0.85, f.d, rot, col);
      _pushRotBox(out, cam, tp, f.x, y0 + 0.85, f.z, f.w + 0.04, 0.07, f.d + 0.04, rot, const Color(0xFFB5A898));
    } else if (f.type == 'tub') {
      _pushRotBox(out, cam, tp, f.x, y0, f.z, f.w, 0.56, f.d, rot, const Color(0xFFF5F8FA), topColor: const Color(0xFFB7DCE6));
    } else if (f.type == 'plant') {
      _pushRotBox(out, cam, tp, f.x, y0, f.z, f.w * 0.52, 0.46, f.d * 0.52, rot, const Color(0xFFB86E4B));
      _pushRotBox(out, cam, tp, f.x, y0 + 0.46, f.z, 0.12, f.h * 0.35, 0.12, rot, const Color(0xFF6E4C32));
      final c1 = y0 + 0.46 + f.h * 0.28;
      _pushRotBox(out, cam, tp, f.x, c1, f.z, f.w * 0.92, f.h * 0.32, f.d * 0.92, 15, col);
      _pushRotBox(out, cam, tp, f.x, c1 + f.h * 0.28, f.z, f.w * 0.62, f.h * 0.26, f.d * 0.62, 45, const Color(0xFF629C5C));
    } else {
      _pushRotBox(out, cam, tp, f.x, y0, f.z, f.w, f.h, f.d, rot, col);
    }
  }

  void _sortAndDraw(Canvas canvas, List<_Face3D> faces) {
    faces.sort((a, b) => b.depth.compareTo(a.depth));
    final fillPaint = Paint()..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;
    for (final f in faces) {
      final path = Path()..moveTo(f.pts[0].dx, f.pts[0].dy);
      for (int i = 1; i < f.pts.length; i++) {
        path.lineTo(f.pts[i].dx, f.pts[i].dy);
      }
      path.close();
      fillPaint.color = f.fill;
      canvas.drawPath(path, fillPaint);
      if (f.stroke != null) {
        strokePaint.color = f.stroke!;
        canvas.drawPath(path, strokePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant House3DPainter oldDelegate) => true;
}
