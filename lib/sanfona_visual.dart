import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Sanfona estilizada em 2D: teclados, fole vermelho e detalhes dourados.
/// [bellowsOpen] controla abertura do fole (movimento + pulso do áudio).
/// [leftAccent] / [rightAccent] 0–1 brilham nas teclas conforme o ritmo.
class SanfonaAccordion2D extends StatelessWidget {
  const SanfonaAccordion2D({
    super.key,
    required this.bellowsOpen,
    required this.leftAccent,
    required this.rightAccent,
    this.motionFill = 0,
  });

  /// 0 = fechado, 1 = bem aberto.
  final double bellowsOpen;

  /// Intensidade do brilho no teclado esquerdo (botões / baixos).
  final double leftAccent;

  /// Intensidade do teclado direito (melodia).
  final double rightAccent;

  /// Nível de movimento 0–1 para a barra “respiração” sob o fole.
  final double motionFill;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          size: const Size(320, 188),
          painter: _SanfonaPainter(
            bellowsOpen: bellowsOpen.clamp(0.0, 1.0),
            leftAccent: leftAccent.clamp(0.0, 1.0),
            rightAccent: rightAccent.clamp(0.0, 1.0),
          ),
        ),
        const SizedBox(height: 10),
        _BreathBar(fill: motionFill.clamp(0.0, 1.0)),
      ],
    );
  }
}

class _BreathBar extends StatelessWidget {
  const _BreathBar({required this.fill});

  final double fill;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        height: 8,
        width: 200,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(color: const Color(0xFF3E2723).withValues(alpha: 0.35)),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: fill <= 0 ? 0.02 : fill,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFFFB74D), Color(0xFFFF6F00)],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SanfonaPainter extends CustomPainter {
  _SanfonaPainter({
    required this.bellowsOpen,
    required this.leftAccent,
    required this.rightAccent,
  });

  final double bellowsOpen;
  final double leftAccent;
  final double rightAccent;

  static const _woodLight = Color(0xFF6D4C41);
  static const _woodDark = Color(0xFF3E2723);
  static const _bellows = Color(0xFFD32F2F);
  static const _bellowsDeep = Color(0xFF8B1A1A);
  static const _gold = Color(0xFFFFC107);
  static const _ivory = Color(0xFFFFFDE7);
  static const _ebony = Color(0xFF1B1B1B);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    final spread = 10 + 22 * bellowsOpen;
    final leftX = cx - 108 - spread * 0.5;
    final rightX = cx + 108 + spread * 0.5;
    final bellowsLeft = leftX + 38;
    final bellowsRight = rightX - 38;

    // Sombra geral
    final shadowPath = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(14, 28, w - 28, h - 36),
          const Radius.circular(14),
        ),
      );
    canvas.drawShadow(shadowPath, Colors.black, 10, false);

    _drawKeyboard(
      canvas,
      Rect.fromLTWH(leftX, 36, 36, h - 52),
      isLeft: true,
      accent: leftAccent,
    );
    _drawKeyboard(
      canvas,
      Rect.fromLTWH(rightX - 36, 36, 36, h - 52),
      isLeft: false,
      accent: rightAccent,
    );

    _drawBellows(canvas, Rect.fromLTRB(bellowsLeft, 44, bellowsRight, h - 44));

    // Fileiras de botões (lado esquerdo, estilo diatônico simplificado)
    _drawButtons(canvas, Offset(leftX + 8, 52), accent: leftAccent);
    // Fileira direita (teclas mais estreitas)
    _drawMelodyStrip(canvas, Offset(rightX - 28, 50), accent: rightAccent);

    // Grades douradas nos blocos de madeira
    _goldTrim(canvas, Rect.fromLTWH(leftX, 32, 36, 8));
    _goldTrim(canvas, Rect.fromLTWH(rightX - 36, 32, 36, 8));
  }

  void _goldTrim(Canvas canvas, Rect r) {
    final p = Paint()
      ..shader = ui.Gradient.linear(
        r.topLeft,
        r.bottomRight,
        [_gold, const Color(0xFFFFE082)],
      )
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(3)),
      p,
    );
  }

  void _drawButtons(Canvas canvas, Offset origin, {required double accent}) {
    final glow = Paint()
      ..color = Color.lerp(Colors.transparent, const Color(0xFFFFECB3), accent)!
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    for (var row = 0; row < 4; row++) {
      for (var col = 0; col < 3; col++) {
        final ox = origin.dx + col * 7.0;
        final oy = origin.dy + row * 10.0;
        final rr = RRect.fromRectAndRadius(
          Rect.fromLTWH(ox, oy, 5.5, 7),
          const Radius.circular(1.5),
        );
        if (accent > 0.05) {
          canvas.drawRRect(rr.inflate(2), glow);
        }
        canvas.drawRRect(
          rr,
          Paint()..color = const Color(0xFF263238),
        );
        canvas.drawRRect(
          rr,
          Paint()
            ..color = Color.lerp(_ebony, const Color(0xFFFFA000), accent * 0.7)!
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8,
        );
      }
    }
  }

  void _drawMelodyStrip(Canvas canvas, Offset origin, {required double accent}) {
    final glow = Paint()
      ..color = Color.lerp(Colors.transparent, const Color(0xFFFFECB3), accent)!
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    for (var i = 0; i < 6; i++) {
      final white = i % 2 == 0;
      final h = white ? 72.0 : 44.0;
      final y = white ? origin.dy : origin.dy + 18;
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(origin.dx, y, 10, h),
        const Radius.circular(1.5),
      );
      if (accent > 0.08 && white) {
        canvas.drawRRect(r.inflate(1.5), glow);
      }
      canvas.drawRRect(
        r,
        Paint()
          ..color = white
              ? Color.lerp(_ivory, const Color(0xFFFFF59D), accent * 0.5)!
              : _ebony,
      );
      canvas.drawRRect(
        r,
        Paint()
          ..color = _woodDark.withValues(alpha: 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6,
      );
    }
  }

  void _drawKeyboard(
    Canvas canvas,
    Rect r, {
    required bool isLeft,
    required double accent,
  }) {
    final base = RRect.fromRectAndRadius(r, const Radius.circular(6));
    canvas.drawRRect(
      base.shift(const Offset(2, 3)),
      Paint()..color = Colors.black.withValues(alpha: 0.22),
    );

    final woodPaint = Paint()
      ..shader = ui.Gradient.linear(
        r.topLeft,
        r.bottomRight,
        [_woodLight, _woodDark],
      );
    canvas.drawRRect(base, woodPaint);

    canvas.drawRRect(
      base,
      Paint()
        ..color = Color.lerp(Colors.transparent, _gold.withValues(alpha: 0.55), accent)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    // Textura madeira (linhas finas)
    final line = Paint()
      ..color = Colors.black.withValues(alpha: 0.08)
      ..strokeWidth = 1;
    for (var y = r.top + 8.0; y < r.bottom - 6; y += 7) {
      canvas.drawLine(Offset(r.left + 4, y), Offset(r.right - 4, y), line);
    }

    if (isLeft) {
      canvas.drawCircle(
        r.center.translate(-4, -28),
        5 + accent * 2,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFD54F).withValues(alpha: 0.2 + accent * 0.5),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: r.center.translate(-4, -28), radius: 14)),
      );
    }
  }

  void _drawBellows(Canvas canvas, Rect r) {
    if (r.width < 8) return;

    const folds = 10;
    final top = r.top;
    final bottom = r.bottom;

    // Silhueta em “W” contínuo (fole visto de frente).
    final path = Path()..moveTo(r.left, top);
    for (var i = 0; i <= folds; i++) {
      final t = i / folds;
      final x = r.left + t * r.width;
      final y = i.isEven ? top : bottom;
      path.lineTo(x, y);
    }
    path
      ..lineTo(r.right, bottom)
      ..lineTo(r.left, bottom)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(r.left, top),
          Offset(r.right, bottom),
          [_bellows, _bellowsDeep, _bellows],
          const [0.0, 0.5, 1.0],
        ),
    );

    // Dobra clara / sombra alternadas
    final foldPaint = Paint()..strokeWidth = 1.2;
    for (var i = 0; i <= folds; i++) {
      final t = i / folds;
      final x = r.left + t * r.width;
      final deep = i % 2 == 0;
      foldPaint.color = deep
          ? Colors.black.withValues(alpha: 0.28)
          : Colors.white.withValues(alpha: 0.12);
      canvas.drawLine(Offset(x, top), Offset(x, bottom), foldPaint);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = _woodDark.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Rebordo dourado superior/inferior
    final trim = Paint()
      ..color = _gold.withValues(alpha: 0.85)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(r.left + 2, top + 2), Offset(r.right - 2, top + 2), trim);
    canvas.drawLine(
      Offset(r.left + 2, bottom - 2),
      Offset(r.right - 2, bottom - 2),
      trim,
    );
  }

  @override
  bool shouldRepaint(covariant _SanfonaPainter oldDelegate) {
    return oldDelegate.bellowsOpen != bellowsOpen ||
        oldDelegate.leftAccent != leftAccent ||
        oldDelegate.rightAccent != rightAccent;
  }
}
