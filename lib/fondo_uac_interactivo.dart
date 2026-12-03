import 'dart:math';
import 'package:flutter/material.dart';
import 'app_theme.dart';

class FondoUacInteractivo extends StatefulWidget {
  final Widget child;
  final bool esOscuro;

  const FondoUacInteractivo({
    super.key,
    required this.child,
    this.esOscuro = false,
  });

  @override
  State<FondoUacInteractivo> createState() => _FondoUacInteractivoState();
}

class _FondoUacInteractivoState extends State<FondoUacInteractivo>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  Offset? _toqueActual;
  double _radioOnda = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _registrarToque(Offset posicion) {
    setState(() {
      _toqueActual = posicion;
      _radioOnda = 10;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: (details) => _registrarToque(details.localPosition),
      onPanUpdate: (details) => _registrarToque(details.localPosition),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                if (_toqueActual != null && _radioOnda < 220) {
                  _radioOnda += 4.5;
                }
                return CustomPaint(
                  painter: _UacCanvasPainter(
                    progreso: _controller.value,
                    esOscuro: widget.esOscuro,
                    toque: _toqueActual,
                    radioOnda: _radioOnda,
                  ),
                );
              },
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _UacCanvasPainter extends CustomPainter {
  final double progreso;
  final bool esOscuro;
  final Offset? toque;
  final double radioOnda;

  _UacCanvasPainter({
    required this.progreso,
    required this.esOscuro,
    required this.toque,
    required this.radioOnda,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Degradado base institucional UAC
    final bgGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: esOscuro
          ? [const Color(0xFF07162B), const Color(0xFF0D2B52)]
          : [const Color(0xFFF4F8FC), const Color(0xFFE3EEF9)],
    );
    canvas.drawRect(rect, Paint()..shader = bgGradient.createShader(rect));

    // Franja superior curva estilo portal UAC
    final headerPath = Path()
      ..lineTo(0, size.height * 0.24)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.30 + sin(progreso * 2 * pi) * 12,
        size.width,
        size.height * 0.21,
      )
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(
      headerPath,
      Paint()
        ..shader = const LinearGradient(
          colors: [AppTheme.navyUac, AppTheme.azulUac],
        ).createShader(rect),
    );

    // Partículas geométricas flotantes (red neuronal / bienestar)
    final puntos = <Offset>[];
    final paintNodo = Paint()
      ..color = AppTheme.celesteUac.withValues(alpha: esOscuro ? 0.22 : 0.16);

    for (int i = 0; i < 10; i++) {
      final fase = progreso * 2 * pi + (i * 0.7);
      final x = (size.width * ((i * 0.19) % 1.0)) + cos(fase) * 22;
      final y = (size.height * (0.28 + (i * 0.07))) + sin(fase) * 26;
      final p = Offset(x, y);
      puntos.add(p);
      canvas.drawCircle(p, 4.5 + (i % 3) * 2, paintNodo);
    }

    // Líneas conectoras sutiles entre nodos cercanos
    final paintLinea = Paint()
      ..color = AppTheme.azulUac.withValues(alpha: esOscuro ? 0.18 : 0.08)
      ..strokeWidth = 1.2;

    for (int i = 0; i < puntos.length; i++) {
      for (int j = i + 1; j < puntos.length; j++) {
        if ((puntos[i] - puntos[j]).distance < 150) {
          canvas.drawLine(puntos[i], puntos[j], paintLinea);
        }
      }
    }

    // Onda interactiva al tocar la pantalla
    if (toque != null && radioOnda < 220) {
      final opacidad = (1 - (radioOnda / 220)).clamp(0.0, 1.0);
      canvas.drawCircle(
        toque!,
        radioOnda,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = AppTheme.celesteUac.withValues(alpha: opacidad * 0.55),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _UacCanvasPainter oldDelegate) => true;
}