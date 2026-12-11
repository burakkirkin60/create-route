
import 'dart:async';
import 'package:material_ui/material_ui.dart';

class SplashScreen extends StatefulWidget {
  final Widget nextPage;

  const SplashScreen({super.key, required this.nextPage});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late final Timer timer;

  @override
  void initState() {
    super.initState();

    timer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => widget.nextPage,
        ),
      );
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F2E9),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    color: const Color(0xFF234638),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: CustomPaint(
                    painter: RouteLogoPainter(),
                  ),
                ),
                const SizedBox(height: 26),
                const Text(
                  'Create Route',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -1,
                    color: Color(0xFF234638),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Yolun kendisi de bir keşif.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    color: Color(0xFF656E65),
                  ),
                ),
                const SizedBox(height: 30),
                const SizedBox(
                  width: 80,
                  child: LinearProgressIndicator(
                    minHeight: 3,
                    backgroundColor: Color(0xFFD9DCD1),
                    color: Color(0xFF234638),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RouteLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 86, size.height / 86);

    final linePaint = Paint()
      ..color = const Color(0xFFF6F2E9)
      ..strokeWidth = 4.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final route = Path()
      ..moveTo(23, 63)
      ..lineTo(23, 45)
      ..quadraticBezierTo(23, 34, 34, 34)
      ..lineTo(49, 34)
      ..quadraticBezierTo(62, 34, 62, 21);

    canvas.drawPath(route, linePaint);

    canvas.drawCircle(
      const Offset(23, 63),
      6,
      Paint()..color = const Color(0xFFE7A76C),
    );

    canvas.drawCircle(
      const Offset(62, 21),
      6,
      Paint()..color = const Color(0xFF234638),
    );

    canvas.drawCircle(
      const Offset(62, 21),
      6,
      Paint()
        ..color = const Color(0xFFF6F2E9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
