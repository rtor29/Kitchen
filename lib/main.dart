import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:camera/camera.dart';

import 'ai_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final cameras = await availableCameras();
  runApp(IraqiKitchenApp(cameras: cameras));
}

class IraqiKitchenApp extends StatelessWidget {
  final List<CameraDescription> cameras;
  const IraqiKitchenApp({super.key, required this.cameras});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مطبخي الذكي',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD4A54B),
          primary: const Color(0xFFD4A54B),
          secondary: const Color(0xFF50B464),
          surface: const Color(0xFF1E160E),
          background: const Color(0xFF120E0A),
        ),
        textTheme: GoogleFonts.cairoTextTheme(),
      ),
      home: SplashScreen(cameras: cameras),
    );
  }
}

class SplashScreen extends StatefulWidget {
  final List<CameraDescription> cameras;
  const SplashScreen({super.key, required this.cameras});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  double _progress = 0.0;

  @override
  void initState() {
    super.initState();
    _startLoading();
  }

  void _startLoading() async {
    for (int i = 0; i <= 100; i++) {
      await Future.delayed(const Duration(milliseconds: 30));
      if (mounted) {
        setState(() {
          _progress = i / 100;
        });
      }
    }
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OnboardingScreen(cameras: widget.cameras),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF120E0A),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'المهندس موسى الموسوي',
              style: GoogleFonts.cairo(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: const Color(0xFFD4A54B),
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: 200,
              child: LinearProgressIndicator(
                value: _progress,
                backgroundColor: const Color(0xFF3C2D19),
                color: const Color(0xFFD4A54B),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'جاري التحميل...',
              style: GoogleFonts.cairo(color: const Color(0xFFB4A078)),
            ),
          ],
        ),
      ),
    );
  }
}

class OnboardingScreen extends StatelessWidget {
  final List<CameraDescription> cameras;
  const OnboardingScreen({super.key, required this.cameras});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF120E0A),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(30),
            child: Column(
              children: [
                const Spacer(),
                const Text('🍽️', style: TextStyle(fontSize: 80)),
                const SizedBox(height: 20),
                Text(
                  'تعليمات الاستخدام',
                  style: GoogleFonts.cairo(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFD4A54B),
                  ),
                ),
                const SizedBox(height: 40),
                _buildInstructionItem(
                  '📸',
                  'وجه الكاميرا نحو المكونات المتوفرة عندك.',
                ),
                _buildInstructionItem('🤳', 'اضغط على زر الالتقاط والتحليل.'),
                _buildInstructionItem(
                  '🤖',
                  'سيقوم الذكاء الاصطناعي بتحديد المكونات.',
                ),
                _buildInstructionItem(
                  '🥘',
                  'ستحصل على وصفة عراقية أصلية بناءً عليها.',
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => HomeScreen(cameras: cameras),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD4A54B),
                    foregroundColor: Colors.black,
                    minimumSize: const Size(double.infinity, 55),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: Text(
                    'ابدأ الآن',
                    style: GoogleFonts.cairo(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInstructionItem(String icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.cairo(
                fontSize: 16,
                color: const Color(0xFFF5EBD7),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  final List<CameraDescription> cameras;
  const HomeScreen({super.key, required this.cameras});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late CameraController _controller;
  late Future<void> _initializeControllerFuture;
  final AIService _aiService = AIService();

  bool _isDietMode = false;
  bool _isLoading = false;
  String? _ingredients;
  String? _recipe;

  @override
  void initState() {
    super.initState();
    _controller = CameraController(
      widget.cameras.first,
      ResolutionPreset.medium,
    );
    _initializeControllerFuture = _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _captureAndAnalyze() async {
    setState(() {
      _isLoading = true;
      _ingredients = null;
      _recipe = null;
    });

    try {
      await _initializeControllerFuture;
      final image = await _controller.takePicture();

      final ingredients = await _aiService.detectIngredients(image.path);
      setState(() => _ingredients = ingredients);

      final recipe = await _aiService.getIraqiRecipe(ingredients, _isDietMode);
      setState(() => _recipe = recipe);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF120E0A),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildCameraPreview(),
                      _buildControls(),
                      if (_isLoading) _buildLoading(),
                      if (_ingredients != null || _recipe != null)
                        _buildResult(),
                    ],
                  ),
                ),
              ),
              _buildCredits(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCredits() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15),
      child: Text(
        'تم تصميم البرنامج بواسطة المهندس موسى الموسوي',
        style: GoogleFonts.cairo(
          fontSize: 14,
          color: const Color(0xFFB4A078),
          fontWeight: FontWeight.w500,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFD4A54B), width: 2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Text('🍽️', style: TextStyle(fontSize: 32)),
              const SizedBox(width: 10),
              Text(
                'مطبخي الذكي',
                style: GoogleFonts.cairo(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFFFD264),
                ),
              ),
            ],
          ),
          _buildDietToggle(),
        ],
      ),
    );
  }

  Widget _buildDietToggle() {
    return GestureDetector(
      onTap: () => setState(() => _isDietMode = !_isDietMode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: _isDietMode
              ? const Color(0xFF50B464)
              : const Color(0xFF3C2D19),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isDietMode
                ? const Color(0xFF288C3C)
                : const Color(0xFF503C23),
          ),
        ),
        child: Row(
          children: [
            Text(
              _isDietMode ? 'دايت 🥗' : 'عادي 🍖',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraPreview() {
    return Container(
      margin: const EdgeInsets.all(20),
      height: 300,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF503C23), width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          FutureBuilder<void>(
            future: _initializeControllerFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.done) {
                return CameraPreview(_controller);
              }
              return const Center(child: CircularProgressIndicator());
            },
          ),
          _buildCameraOverlay(),
        ],
      ),
    );
  }

  Widget _buildCameraOverlay() {
    return CustomPaint(painter: CameraOverlayPainter());
  }

  Widget _buildControls() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: ElevatedButton.icon(
        onPressed: _isLoading ? null : _captureAndAnalyze,
        icon: const Icon(Icons.camera_alt),
        label: const Text('التقاط الصورة والتحليل'),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFD4A54B),
          foregroundColor: Colors.black,
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return const Padding(
      padding: EdgeInsets.all(40),
      child: Column(
        children: [
          CircularProgressIndicator(color: Color(0xFFD4A54B)),
          SizedBox(height: 20),
          Text(
            'جاري تحليل المكونات وإعداد أشهى الوصفات...',
            style: TextStyle(color: Color(0xFFB4A078)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildResult() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E160E),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF503C23)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_ingredients != null) ...[
            const Text(
              '🧺 المكونات المكتشفة:',
              style: TextStyle(
                color: Color(0xFFD4A54B),
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _ingredients!,
              style: const TextStyle(color: Color(0xFFF5EBD7)),
            ),
            const Divider(color: Color(0xFF503C23), height: 30),
          ],
          if (_recipe != null) ...[
            const Text(
              '👨‍🍳 الوصفة المقترحة:',
              style: TextStyle(
                color: Color(0xFFD4A54B),
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(_recipe!, style: const TextStyle(color: Color(0xFFF5EBD7))),
          ],
        ],
      ),
    );
  }
}

class CameraOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFD4A54B)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    const double l = 30; // length of corner
    // Top Left
    canvas.drawLine(const Offset(10, 10), const Offset(10 + l, 10), paint);
    canvas.drawLine(const Offset(10, 10), const Offset(10, 10 + l), paint);
    // Top Right
    canvas.drawLine(
      Offset(size.width - 10, 10),
      Offset(size.width - 10 - l, 10),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - 10, 10),
      Offset(size.width - 10, 10 + l),
      paint,
    );
    // Bottom Left
    canvas.drawLine(
      Offset(10, size.height - 10),
      Offset(10 + l, size.height - 10),
      paint,
    );
    canvas.drawLine(
      Offset(10, size.height - 10),
      Offset(10, size.height - 10 - l),
      paint,
    );
    // Bottom Right
    canvas.drawLine(
      Offset(size.width - 10, size.height - 10),
      Offset(size.width - 10 - l, size.height - 10),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - 10, size.height - 10),
      Offset(size.width - 10, size.height - 10 - l),
      paint,
    );

    // Crosshair
    final cp = paint
      ..strokeWidth = 1
      ..color = Colors.white24;
    canvas.drawLine(
      Offset(size.width / 2 - 20, size.height / 2),
      Offset(size.width / 2 + 20, size.height / 2),
      cp,
    );
    canvas.drawLine(
      Offset(size.width / 2, size.height / 2 - 20),
      Offset(size.width / 2, size.height / 2 + 20),
      cp,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
