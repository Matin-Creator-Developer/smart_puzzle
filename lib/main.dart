import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SmartPuzzleApp());
}

class SmartPuzzleApp extends StatelessWidget {
  const SmartPuzzleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'پازل هوشمند',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF38BDF8),
          secondary: Color(0xFFF59E0B),
        ),
      ),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child!,
      ),
      home: const HomeScreen(),
    );
  }
}

// ==================== صفحه اصلی ====================
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int coins = 500;
  int puzzleGrid = 3; // 3, 4, 5
  int colorGrid = 14; // 10, 14, 20
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadCoins();
  }

  Future<void> _loadCoins() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => coins = prefs.getInt('sp_coins') ?? 500);
  }

  Future<void> _updateCoins(int delta) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => coins = max(0, coins + delta));
    await prefs.setInt('sp_coins', coins);
  }

  // ساخت یک عکس نمونه رنگی برای تست سریع بدون گالری
  Uint8List _generateSampleImage() {
    final sample = img.Image(width: 240, height: 240);
    for (int y = 0; y < 240; y++) {
      for (int x = 0; x < 240; x++) {
        if (y < 140) {
          // آسمان و خورشید
          final distSun = sqrt(pow(x - 180, 2) + pow(y - 55, 2));
          if (distSun < 32) {
            sample.setPixelRgb(x, y, 250, 204, 21);
          } else {
            sample.setPixelRgb(x, y, 56, 189, 248);
          }
        } else {
          // چمن و خانه ساده
          if (x > 55 && x < 145 && y > 115 && y < 205) {
            sample.setPixelRgb(x, y, 239, 68, 68);
          } else {
            sample.setPixelRgb(x, y, 34, 197, 94);
          }
        }
      }
    }
    return Uint8List.fromList(img.encodePng(sample));
  }

  Future<void> _startGame({required bool isColoring, required bool fromGallery}) async {
    Uint8List? bytes;
    if (fromGallery) {
      final XFile? file = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1024);
      if (file == null) return;
      bytes = await file.readAsBytes();
    } else {
      bytes = _generateSampleImage();
    }

    if (!mounted) return;
    if (isColoring) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ColorByNumberScreen(
            imageBytes: bytes!,
            gridSize: colorGrid,
            coins: coins,
            onCoinsChange: _updateCoins,
          ),
        ),
      );
    } else {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SmartPuzzleScreen(
            imageBytes: bytes!,
            gridSize: puzzleGrid,
            coins: coins,
            onCoinsChange: _updateCoins,
          ),
        ),
      );
    }
    _loadCoins();
  }

  void _openShop() {
    final packs = [
      {'coins': 1000, 'price': '۱۰,۰۰۰ تومان'},
      {'coins': 6000, 'price': '۵۰,۰۰۰ تومان'},
      {'coins': 15000, 'price': '۱۰۰,۰۰۰ تومان'},
      {'coins': 90000, 'price': '۵۰۰,۰۰۰ تومان'},
      {'coins': 250000, 'price': '۱,۰۰۰,۰۰۰ تومان'},
    ];
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('💎 فروشگاه سکه پازل هوشمند', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            const Text('آماده اتصال به پرداخت بازار/مایکت و Cloudflare Workers 🛡️',
                style: TextStyle(fontSize: 12, color: Colors.white60)),
            const SizedBox(height: 12),
            ...packs.map((p) => Card(
                  color: const Color(0xFF0F172A),
                  child: ListTile(
                    leading: const Text('🪙', style: TextStyle(fontSize: 24)),
                    title: Text('${p['coins']} سکه', style: const TextStyle(fontWeight: FontWeight.bold)),
                    trailing: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFF59E0B), foregroundColor: Colors.black),
                      onPressed: () {
                        _updateCoins(p['coins'] as int);
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('${p['coins']} سکه اضافه شد! (حالت تست) 💎')),
                        );
                      },
                      child: Text(p['price'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                )),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text('🧩 پازل هوشمند', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          TextButton.icon(
            onPressed: _openShop,
            icon: const Text('🪙', style: TextStyle(fontSize: 18)),
            label: Text('$coins', style: const TextStyle(color: Color(0xFFFACC15), fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          IconButton(onPressed: _openShop, icon: const Icon(Icons.storefront, color: Color(0xFF38BDF8))),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // کارت پازل هوشمند
          _buildModeCard(
            title: '🧩 پازل هوشمند (عکس به پازل)',
            subtitle: 'هر عکسی از گالری انتخاب کن و تبدیلش کن به پازل!',
            color: const Color(0xFF2563EB),
            difficultyWidget: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 3, label: Text('آسان 3×3')),
                ButtonSegment(value: 4, label: Text('متوسط 4×4')),
                ButtonSegment(value: 5, label: Text('سخت 5×5')),
              ],
              selected: {puzzleGrid},
              onSelectionChanged: (s) => setState(() => puzzleGrid = s.first),
            ),
            onGallery: () => _startGame(isColoring: false, fromGallery: true),
            onSample: () => _startGame(isColoring: false, fromGallery: false),
          ),
          const SizedBox(height: 16),
          // کارت رنگ‌آمیزی با اعداد
          _buildModeCard(
            title: '🎨 رنگ‌آمیزی با اعداد (Color by Number)',
            subtitle: 'عکست رو خودکار شماره‌گذاری می‌کنیم تا با آرامش رنگش کنی!',
            color: const Color(0xFF7C3AED),
            difficultyWidget: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 10, label: Text('ساده')),
                ButtonSegment(value: 14, label: Text('متوسط')),
                ButtonSegment(value: 20, label: Text('حرفه‌ای')),
              ],
              selected: {colorGrid},
              onSelectionChanged: (s) => setState(() => colorGrid = s.first),
            ),
            onGallery: () => _startGame(isColoring: true, fromGallery: true),
            onSample: () => _startGame(isColoring: true, fromGallery: false),
          ),
        ],
      ),
    );
  }

  Widget _buildModeCard({
    required String title,
    required String subtitle,
    required Color color,
    required Widget difficultyWidget,
    required VoidCallback onGallery,
    required VoidCallback onSample,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(subtitle, style: const TextStyle(fontSize: 13, color: Colors.white70)),
          const SizedBox(height: 14),
          difficultyWidget,
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: onGallery,
                  icon: const Icon(Icons.photo_library),
                  label: const Text('انتخاب از گالری', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)),
                  onPressed: onSample,
                  child: const Text('تست آماده'),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }
}

// ==================== صفحه بازی پازل ====================
class SmartPuzzleScreen extends StatefulWidget {
  final Uint8List imageBytes;
  final int gridSize;
  final int coins;
  final Future<void> Function(int delta) onCoinsChange;

  const SmartPuzzleScreen({
    super.key,
    required this.imageBytes,
    required this.gridSize,
    required this.coins,
    required this.onCoinsChange,
  });

  @override
  State<SmartPuzzleScreen> createState() => _SmartPuzzleScreenState();
}

class _SmartPuzzleScreenState extends State<SmartPuzzleScreen> {
  ui.Image? _uiImage;
  late List<int> tiles;
  int? selectedIndex;
  int moves = 0;
  late int currentCoins;
  bool showPreview = false;

  @override
  void initState() {
    super.initState();
    currentCoins = widget.coins;
    final total = widget.gridSize * widget.gridSize;
    tiles = List.generate(total, (i) => i)..shuffle(Random());
    _decodeImage();
  }

  Future<void> _decodeImage() async {
    final decoded = await decodeImageFromList(widget.imageBytes);
    setState(() => _uiImage = decoded);
  }

  void _onTileTap(int index) {
    HapticFeedback.lightImpact();
    if (selectedIndex == null) {
      setState(() => selectedIndex = index);
    } else if (selectedIndex == index) {
      setState(() => selectedIndex = null);
    } else {
      setState(() {
        final tmp = tiles[selectedIndex!];
        tiles[selectedIndex!] = tiles[index];
        tiles[index] = tmp;
        selectedIndex = null;
        moves++;
      });
      _checkWin();
    }
  }

  Future<void> _useHint() async {
    if (currentCoins < 50) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('سکه کافی نداری! (۵۰ سکه لازمه) 🪙')));
      return;
    }
    final wrongIdx = tiles.indexWhere((val) => tiles.indexOf(val) != val);
    if (wrongIdx == -1) return;

    final correctVal = wrongIdx;
    final currentPosOfCorrectVal = tiles.indexOf(correctVal);

    await widget.onCoinsChange(-50);
    HapticFeedback.mediumImpact();
    setState(() {
      currentCoins -= 50;
      final tmp = tiles[wrongIdx];
      tiles[wrongIdx] = tiles[currentPosOfCorrectVal];
      tiles[currentPosOfCorrectVal] = tmp;
    });
    _checkWin();
  }

  void _checkWin() {
    for (int i = 0; i < tiles.length; i++) {
      if (tiles[i] != i) return;
    }
    HapticFeedback.heavyImpact();
    widget.onCoinsChange(100);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text('🎉 آفرین! پازل کامل شد!'),
        content: Text('تعداد حرکت: $moves\nجایزه: +100 سکه 🪙'),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('عالی! بازگشت'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        title: Text('پازل ${widget.gridSize}×${widget.gridSize} | حرکت: $moves'),
        actions: [
          IconButton(
            icon: Icon(showPreview ? Icons.visibility_off : Icons.visibility),
            onPressed: () => setState(() => showPreview = !showPreview),
            tooltip: 'نمایش عکس اصلی',
          ),
          TextButton.icon(
            onPressed: _useHint,
            icon: const Icon(Icons.lightbulb, color: Color(0xFFFACC15)),
            label: const Text('راهنما (50)', style: TextStyle(color: Color(0xFFFACC15))),
          ),
        ],
      ),
      body: _uiImage == null
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: showPreview
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: RawImage(image: _uiImage, fit: BoxFit.cover),
                        )
                      : GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: widget.gridSize,
                            crossAxisSpacing: 3,
                            mainAxisSpacing: 3,
                          ),
                          itemCount: tiles.length,
                          itemBuilder: (context, index) {
                            final tileId = tiles[index];
                            final isSelected = selectedIndex == index;
                            final isCorrect = tileId == index;
                            return GestureDetector(
                              onTap: () => _onTileTap(index),
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: isSelected
                                        ? const Color(0xFFFACC15)
                                        : (isCorrect ? const Color(0xFF22C55E) : Colors.white24),
                                    width: isSelected ? 3 : 1,
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(5),
                                  child: CustomPaint(
                                    painter: _TilePainter(
                                      image: _uiImage!,
                                      gridSize: widget.gridSize,
                                      tileId: tileId,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ),
            ),
    );
  }
}

class _TilePainter extends CustomPainter {
  final ui.Image image;
  final int gridSize;
  final int tileId;

  _TilePainter({required this.image, required this.gridSize, required this.tileId});

  @override
  void paint(Canvas canvas, Size size) {
    final row = tileId ~/ gridSize;
    final col = tileId % gridSize;
    final srcSize = min(image.width, image.height).toDouble();
    final offsetX = (image.width - srcSize) / 2;
    final offsetY = (image.height - srcSize) / 2;
    final cellSrc = srcSize / gridSize;

    final srcRect = Rect.fromLTWH(offsetX + col * cellSrc, offsetY + row * cellSrc, cellSrc, cellSrc);
    final dstRect = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawImageRect(image, srcRect, dstRect, Paint());
  }

  @override
  bool shouldRepaint(covariant _TilePainter old) => old.tileId != tileId;
}

// ==================== صفحه رنگ‌آمیزی با اعداد ====================
class ColorByNumberScreen extends StatefulWidget {
  final Uint8List imageBytes;
  final int gridSize;
  final int coins;
  final Future<void> Function(int delta) onCoinsChange;

  const ColorByNumberScreen({
    super.key,
    required this.imageBytes,
    required this.gridSize,
    required this.coins,
    required this.onCoinsChange,
  });

  @override
  State<ColorByNumberScreen> createState() => _ColorByNumberScreenState();
}

class _ColorByNumberScreenState extends State<ColorByNumberScreen> {
  List<Color> palette = [];
  List<int> targetColorIndex = [];
  List<bool> painted = [];
  int selectedPaletteIdx = 0;
  late int currentCoins;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    currentCoins = widget.coins;
    _processImage();
  }

  Future<void> _processImage() async {
    final decoded = img.decodeImage(widget.imageBytes);
    if (decoded == null) return;

    final resized = img.copyResize(decoded, width: widget.gridSize, height: widget.gridSize);
    final rawColors = <Color>[];
    for (int y = 0; y < widget.gridSize; y++) {
      for (int x = 0; x < widget.gridSize; x++) {
        final p = resized.getPixel(x, y);
        // گرد کردن رنگ‌ها برای کاهش تنوع به پالت تمیز
        final r = ((p.r.toInt() ~/ 51) * 51).clamp(0, 255);
        final g = ((p.g.toInt() ~/ 51) * 51).clamp(0, 255);
        final b = ((p.b.toInt() ~/ 51) * 51).clamp(0, 255);
        rawColors.add(Color.fromARGB(255, r, g, b));
      }
    }

    // انتخاب حداکثر ۸ رنگ پرکاربرد
    final freq = <int, int>{};
    for (final c in rawColors) {
      freq[c.value] = (freq[c.value] ?? 0) + 1;
    }
    final sortedVals = freq.keys.toList()..sort((a, b) => freq[b]!.compareTo(freq[a]!));
    final topPalette = sortedVals.take(8).map((v) => Color(v)).toList();

    // نسبت دادن هر پیکسل به نزدیک‌ترین رنگ پالت
    final mapped = <int>[];
    for (final c in rawColors) {
      int bestIdx = 0;
      int bestDist = 999999;
      for (int i = 0; i < topPalette.length; i++) {
        final pc = topPalette[i];
        final d = (c.red - pc.red).abs() + (c.green - pc.green).abs() + (c.blue - pc.blue).abs();
        if (d < bestDist) {
          bestDist = d;
          bestIdx = i;
        }
      }
      mapped.add(bestIdx);
    }

    setState(() {
      palette = topPalette;
      targetColorIndex = mapped;
      painted = List.filled(mapped.length, false);
      loading = false;
    });
  }

  void _paintCell(int idx) {
    if (painted[idx]) return;
    if (targetColorIndex[idx] == selectedPaletteIdx) {
      HapticFeedback.selectionClick();
      setState(() => painted[idx] = true);
      if (painted.every((e) => e)) {
        HapticFeedback.heavyImpact();
        widget.onCoinsChange(120);
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            backgroundColor: const Color(0xFF1E293B),
            title: const Text('🎨 شاهکار شد!'),
            content: const Text('رنگ‌آمیزی کامل شد!\nجایزه: +120 سکه 🪙'),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                child: const Text('بازگشت'),
              ),
            ],
          ),
        );
      }
    }
  }

  Future<void> _useHint() async {
    if (currentCoins < 30) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('سکه کافی نداری! (۳۰ سکه لازمه) 🪙')));
      return;
    }
    int count = 0;
    for (int i = 0; i < painted.length && count < 6; i++) {
      if (!painted[i] && targetColorIndex[i] == selectedPaletteIdx) {
        painted[i] = true;
        count++;
      }
    }
    if (count > 0) {
      await widget.onCoinsChange(-30);
      setState(() => currentCoins -= 30);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text('🎨 رنگ‌آمیزی با اعداد'),
        actions: [
          TextButton.icon(
            onPressed: _useHint,
            icon: const Icon(Icons.auto_fix_high, color: Color(0xFFFACC15)),
            label: const Text('راهنما (30)', style: TextStyle(color: Color(0xFFFACC15))),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 5.0,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: GridView.builder(
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: widget.gridSize,
                            ),
                            itemCount: targetColorIndex.length,
                            itemBuilder: (context, idx) {
                              final pIdx = targetColorIndex[idx];
                              final isDone = painted[idx];
                              final isHighlighted = !isDone && pIdx == selectedPaletteIdx;
                              return GestureDetector(
                                onTap: () => _paintCell(idx),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isDone
                                        ? palette[pIdx]
                                        : (isHighlighted ? const Color(0xFFCBD5E1) : const Color(0xFFF8FAFC)),
                                    border: Border.all(
                                      color: isDone ? Colors.transparent : Colors.black26,
                                      width: 0.4,
                                    ),
                                  ),
                                  child: isDone
                                      ? null
                                      : Center(
                                          child: FittedBox(
                                            child: Text(
                                              '${pIdx + 1}',
                                              style: TextStyle(
                                                color: isHighlighted ? Colors.black : Colors.black54,
                                                fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
                                              ),
                                            ),
                                          ),
                                        ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // پالت رنگ‌ها در پایین
                Container(
                  height: 78,
                  color: const Color(0xFF1E293B),
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: palette.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, i) {
                      final selected = i == selectedPaletteIdx;
                      final col = palette[i];
                      final textCol = col.computeLuminance() > 0.5 ? Colors.black : Colors.white;
                      return GestureDetector(
                        onTap: () => setState(() => selectedPaletteIdx = i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: selected ? 58 : 48,
                          height: selected ? 58 : 48,
                          decoration: BoxDecoration(
                            color: col,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected ? const Color(0xFFFACC15) : Colors.white54,
                              width: selected ? 3.5 : 1.5,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(color: textCol, fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
