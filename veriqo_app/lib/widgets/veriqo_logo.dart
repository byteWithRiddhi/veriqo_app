import 'package:material_ui/material_ui.dart';

/// Original Veriqo geometric V brand mark displaying the generated asset
/// with a vector fallback if the image cannot be loaded in constrained test environments.
class VeriqoLogo extends StatelessWidget {
  const VeriqoLogo({
    super.key,
    this.size = 56,
    this.darkBackground = true,
    this.assetPath = 'assets/images/veriqo_logo.png',
  });

  final double size;
  final bool darkBackground;
  final String assetPath;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(size * 0.24);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: darkBackground ? 0.28 : 0.14),
            blurRadius: size * 0.25,
            offset: Offset(0, size * 0.08),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Image.asset(
          assetPath,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _GeometricVFallback(size: size),
        ),
      ),
    );
  }
}

class _GeometricVFallback extends StatelessWidget {
  const _GeometricVFallback({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(size * 0.24),
        border: Border.all(
          color: const Color(0xFF0D9488).withValues(alpha: 0.7),
          width: 1.5,
        ),
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.62, size * 0.62),
          painter: _GeometricVPainter(),
        ),
      ),
    );
  }
}

class _GeometricVPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final leftPaint = Paint()..color = const Color(0xFF0D9488);
    final rightPaint = Paint()..color = const Color(0xFF2DD4BF);
    final diamondPaint = Paint()..color = const Color(0xFFEDE9FE);

    final leftPath = Path()
      ..moveTo(w * 0.12, h * 0.22)
      ..lineTo(w * 0.30, h * 0.22)
      ..lineTo(w * 0.50, h * 0.72)
      ..lineTo(w * 0.41, h * 0.88)
      ..close();
    canvas.drawPath(leftPath, leftPaint);

    final rightPath = Path()
      ..moveTo(w * 0.41, h * 0.88)
      ..lineTo(w * 0.50, h * 0.72)
      ..lineTo(w * 0.78, h * 0.14)
      ..lineTo(w * 0.92, h * 0.22)
      ..lineTo(w * 0.56, h * 0.88)
      ..close();
    canvas.drawPath(rightPath, rightPaint);

    final diamondPath = Path()
      ..moveTo(w * 0.50, h * 0.10)
      ..lineTo(w * 0.58, h * 0.20)
      ..lineTo(w * 0.50, h * 0.30)
      ..lineTo(w * 0.42, h * 0.20)
      ..close();
    canvas.drawPath(diamondPath, diamondPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
