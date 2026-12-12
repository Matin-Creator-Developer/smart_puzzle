import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'store_billing.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  final prefs = await SharedPreferences.getInstance();
  int coins = prefs.getInt('puzzle_coins') ?? 10;
  runApp(SmartPuzzleApp(initialCoins: coins));
}

class SmartPuzzleApp extends StatelessWidget {
  final int initialCoins;
  const SmartPuzzleApp({super.key, required this.initialCoins});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Puzzle',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00F5D4), brightness: Brightness.dark)),
      home: PuzzleHomeScreen(initialCoins: initialCoins),
    );
  }
}

class PuzzleHomeScreen extends StatefulWidget {
  final int initialCoins;
  const PuzzleHomeScreen({super.key, required this.initialCoins});
  @override
  State<PuzzleHomeScreen> createState() => _PuzzleHomeScreenState();
}

class _PuzzleHomeScreenState extends State<PuzzleHomeScreen> {
  final ImagePicker _picker = ImagePicker();
  late int _coins;
  File? _imageFile;
  bool _isPlaying = false;
  String _difficulty = 'آسان';
  int _layoutType = 0;

  @override
  void initState() {
    super.initState();
    _coins = widget.initialCoins;
  }

  void _updateCoins(int amount) async {
    setState(() => _coins += amount);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('puzzle_coins', _coins);
  }

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() { _imageFile = File(pickedFile.path); _isPlaying = true; });
    }
  }

  void _showCheaterPopup() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: const Color(0xFF1A0A0A),
          title: const Text('🚨 تشخیص تقلب', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 22)),
          content: const Text(
            'رفیق من زرنگ‌تر از تو هستم 😂\nنمی‌تونی سر من کلاه بزاری 😂\n\nزود تند سریع برنامه رو پاک کن و از دکمه‌های زیر، از فروشگاه رسمی دانلود کن:',
            style: TextStyle(color: Colors.white, fontSize: 16, height: 1.5),
          ),
          actions: [
            ElevatedButton.icon(
              onPressed: () {}, 
              icon: const Icon(Icons.download),
              label: const Text('دانلود از بازار'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            ),
            ElevatedButton.icon(
              onPressed: () {}, 
              icon: const Icon(Icons.download),
              label: const Text('دانلود از مایکت'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
            ),
          ],
        ),
      ),
    );
  }


  void _rateApp() async {
    final url = Uri.parse('bazaar://details?id=ir.matinmohammadi.puzzle');
    try {
      final launched = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!launched) {
        await launchUrl(Uri.parse('https://cafebazaar.ir/app/ir.matinmohammadi.puzzle'), mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  void _openCoinStore() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0F1626),
        title: const Text('🪙 فروشگاه سکه', style: TextStyle(color: Color(0xFF00F5D4))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildStoreItem('۵۰ سکه', 'puzzle_50_coins', 50),
            _buildStoreItem('۱۰۰ سکه', 'puzzle_100_coins', 100),
            _buildStoreItem('۵۰۰ سکه', 'puzzle_500_coins', 500),
            _buildStoreItem('۱۰۰۰ سکه', 'puzzle_1000_coins', 1000),
          ],
        ),
      ),
    );
  }

  Widget _buildStoreItem(String title, String sku, int coinAmount) {
    return ListTile(
      title: Text(title, style: const TextStyle(color: Colors.white)),
      trailing: const Icon(Icons.shopping_cart, color: Color(0xFF00F5D4)),
      onTap: () async {
        final result = await BmStoreBilling.purchase(sku: sku);
        if (result != null) {
          if (result['status'] == 'cheater') {
            if (mounted) Navigator.pop(context);
            _showCheaterPopup();
            return;
          } else if (result['status'] == 'success') {
            _updateCoins(result['coins']);
            if (mounted) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${result['coins']} سکه اضافه شد! 🎉'), backgroundColor: Colors.green));
            }
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(BmStoreBilling.lastError), backgroundColor: Colors.red));
          }
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070A12),
      body: _isPlaying && _imageFile != null
          ? PuzzleBoard(
              imageFile: _imageFile!, difficulty: _difficulty, layoutType: _layoutType,
              coins: _coins, onCoinUpdate: _updateCoins, onExit: () => setState(() => _isPlaying = false),
            )
          : _buildHomeScreen(),
    );
  }

  Widget _buildHomeScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.extension, size: 60, color: Color(0xFF00F5D4)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.monetization_on, color: Colors.amber),
              const SizedBox(width: 5),
              Text('$_coins سکه', style: const TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)),
              IconButton(onPressed: _openCoinStore, icon: const Icon(Icons.add_circle, color: Color(0xFF00F5D4))),
              IconButton(
                onPressed: () => _rateApp(), 
                icon: const Icon(Icons.star, color: Colors.amber, size: 28)
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: ['آسان', 'متوسط', 'سخت'].map((level) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: ChoiceChip(
                  label: Text(level),
                  selected: _difficulty == level,
                  onSelected: (val) => setState(() => _difficulty = level),
                  selectedColor: const Color(0xFF00F5D4),
                  labelStyle: TextStyle(color: _difficulty == level ? Colors.black : Colors.white),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: ['چیدمان ۱', 'چیدمان ۲', 'چیدمان ۳'].map((layout) {
              int idx = ['چیدمان ۱', 'چیدمان ۲', 'چیدمان ۳'].indexOf(layout);
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: ChoiceChip(
                  label: Text(layout),
                  selected: _layoutType == idx,
                  onSelected: (val) => setState(() => _layoutType = idx),
                  selectedColor: const Color(0xFF9B5DE5),
                  labelStyle: TextStyle(color: _layoutType == idx ? Colors.white : Colors.white70),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _pickImage,
            icon: const Icon(Icons.photo_library),
            label: const Text('انتخاب عکس از گالری', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00F5D4), foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)),
          ),
        ],
      ),
    );
  }
}

class PuzzleBoard extends StatefulWidget {
  final File imageFile;
  final String difficulty;
  final int layoutType;
  final int coins;
  final Function(int) onCoinUpdate;
  final VoidCallback onExit;

  const PuzzleBoard({super.key, required this.imageFile, required this.difficulty, required this.layoutType, required this.coins, required this.onCoinUpdate, required this.onExit});

  @override
  State<PuzzleBoard> createState() => _PuzzleBoardState();
}

class _PuzzleBoardState extends State<PuzzleBoard> {
  late int rows, cols;
  late List<int> _boardSlots;
  late List<Map<String, dynamic>> _trayPieces;
  bool _isSolved = false;
  int _wrongAttempts = 0;
  int? _selectedPieceId;
  int _solvedCount = 0;

  @override
  void initState() {
    super.initState();
    if (widget.difficulty == 'آسان') { rows = 4; cols = 6; }
    else if (widget.difficulty == 'متوسط') { rows = 5; cols = 8; }
    else { rows = 6; cols = 10; }
    _loadSolvedCount();
    _loadGameState();
  }


  Future<void> _loadSolvedCount() async {
    final prefs = await SharedPreferences.getInstance();
    _solvedCount = prefs.getInt('puzzle_solved_count') ?? 0;
  }

  Future<void> _loadGameState() async {
    final prefs = await SharedPreferences.getInstance();
    String? saved = prefs.getString('puzzle_state_${widget.difficulty}');
    
    if (saved != null) {
      try {
        final data = jsonDecode(saved);
        setState(() {
          _boardSlots = List<int>.from(data['board']);
          _trayPieces = List<Map<String, dynamic>>.from(data['tray'].map((x) => Map<String, dynamic>.from(x)));
          _wrongAttempts = data['wrong'];
          _isSolved = data['solved'];
        });
        return;
      } catch (e) {
        debugPrint('Error loading state: $e');
      }
    }
    _initPuzzle();
  }

  Future<void> _saveGameState() async {
    final prefs = await SharedPreferences.getInstance();
    final data = {
      'board': _boardSlots,
      'tray': _trayPieces,
      'wrong': _wrongAttempts,
      'solved': _isSolved,
    };
    await prefs.setString('puzzle_state_${widget.difficulty}', jsonEncode(data));
  }

  void _initPuzzle() {
    int total = rows * cols;
    _boardSlots = List.filled(total, -1);
    _trayPieces = List.generate(total, (index) {
      return {
        'id': index,
        'offset': {'dx': Random().nextDouble() * 40, 'dy': Random().nextDouble() * 40},
        'angle': (Random().nextDouble() - 0.5) * 0.5,
        'z': index,
      };
    });
    _trayPieces.shuffle(Random());
    _isSolved = false;
    _wrongAttempts = 0;
    _selectedPieceId = null;
    _saveGameState();
  }

  void _handleDrop(int pieceId, int slotIndex) {
    if (_boardSlots[slotIndex] != -1) return;
    if (pieceId == slotIndex) {
      setState(() {
        _boardSlots[slotIndex] = pieceId;
        _trayPieces.removeWhere((p) => p['id'] == pieceId);
        _checkWin();
      });
      _saveGameState();
      HapticFeedback.lightImpact();
    } else {
      setState(() => _wrongAttempts++);
      _saveGameState();
      SystemSound.play(SystemSoundType.alert);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('قطعه درست نیست!', textAlign: TextAlign.center), backgroundColor: Colors.redAccent, duration: Duration(milliseconds: 600)));
    }
  }

  void _checkWin() {
    if (_trayPieces.isEmpty) {
      setState(() => _isSolved = true);
      widget.onCoinUpdate(2);
      HapticFeedback.vibrate();
      SharedPreferences.getInstance().then((p) => p.remove('puzzle_state_${widget.difficulty}'));
      

      _solvedCount++;
      SharedPreferences.getInstance().then((p) => p.setInt('puzzle_solved_count', _solvedCount));

      if (_solvedCount == 3) {
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (!mounted) return;
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: const Color(0xFF0F1626),
              title: const Text('⭐ از بازی راضی هستی؟', style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
              content: const Text('تا الان ۳ تا پازل رو حل کردی! اگه از بازی لذت می‌بری، یه ۵ ستاره توی بازار به ما بده تا انگیزه بگیریم.', style: TextStyle(color: Colors.white)),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    final url = Uri.parse('bazaar://details?id=ir.matinmohammadi.puzzle');
                    launchUrl(url, mode: LaunchMode.externalApplication).catchError((_) => launchUrl(Uri.parse('https://cafebazaar.ir/app/ir.matinmohammadi.puzzle'), mode: LaunchMode.externalApplication));
                  },
                  child: const Text('باشه، ۵ ستاره می‌دم 🌟', style: TextStyle(color: Color(0xFF00F5D4), fontWeight: FontWeight.bold)),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('بعداً', style: TextStyle(color: Colors.white54)),
                )
              ],
            ),
          );
        });
      }

      showDialog(
        context: context, barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF0F1626),
          title: const Text('🎉 تبریک!', style: TextStyle(color: Color(0xFF00F5D4), fontWeight: FontWeight.bold)),
          content: Text('پازل رو حل کردی! ۲ سکه جایزه گرفتی 🪙\nاشتباهات: $_wrongAttempts', style: const TextStyle(color: Colors.white)),
          actions: [
            TextButton(onPressed: () { Navigator.pop(ctx); setState(() => _initPuzzle()); }, child: const Text('بازی مجدد', style: TextStyle(color: Color(0xFF00F5D4)))),
            TextButton(onPressed: () { Navigator.pop(ctx); widget.onExit(); }, child: const Text('خروج', style: TextStyle(color: Colors.white54))),
          ],
        ),
      );
    }
  }

  void _useNormalHint() {
    if (widget.coins < 1) return;
    if (_trayPieces.isEmpty) return;
    final randomPiece = _trayPieces[Random().nextInt(_trayPieces.length)];
    int pieceId = randomPiece['id'];
    setState(() {
      _boardSlots[pieceId] = pieceId;
      _trayPieces.removeWhere((p) => p['id'] == pieceId);
      widget.onCoinUpdate(-1);
      _checkWin();
    });
    _saveGameState();
  }

  void _usePlusHint() {
    if (widget.coins < 10) return;
    if (_selectedPieceId == null) return;
    int targetSlot = _selectedPieceId!;
    setState(() {
      _boardSlots[targetSlot] = targetSlot;
      _trayPieces.removeWhere((p) => p['id'] == targetSlot);
      widget.onCoinUpdate(-10);
      _selectedPieceId = null;
      _checkWin();
    });
    _saveGameState();
  }

  Widget _buildPieceImage(int pieceId, double width, double height) {
    int row = pieceId ~/ cols;
    int col = pieceId % cols;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Image.file(widget.imageFile, fit: BoxFit.cover, width: width, height: height,
        alignment: Alignment((col / (cols - 1)) * 2 - 1, (row / (rows - 1)) * 2 - 1),
      ),
    );
  }

  Widget _buildBoard(double w, double h) {
    return Container(
      width: w, height: h,
      decoration: BoxDecoration(border: Border.all(color: const Color(0xFF00F5D4), width: 2), borderRadius: BorderRadius.circular(8)),
      child: LayoutBuilder(
        builder: (context, constraints) {
          double tileW = constraints.maxWidth / cols;
          double tileH = constraints.maxHeight / rows;
          return Stack(
            children: List.generate(rows * cols, (index) {
              int placed = _boardSlots[index];
              return Positioned(
                left: (index % cols) * tileW, top: (index ~/ cols) * tileH, width: tileW, height: tileH,
                child: DragTarget<int>(
                  onAcceptWithDetails: (details) => _handleDrop(details.data, index),
                  builder: (context, candidate, rejected) {
                    bool hover = candidate.isNotEmpty;
                    return Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: hover ? Colors.white54 : Colors.white12, width: 1),
                        color: hover ? Colors.white.withOpacity(0.1) : Colors.transparent,
                      ),
                      child: placed != -1 ? _buildPieceImage(placed, tileW, tileH) : null,
                    );
                  },
                ),
              );
            }),
          );
        },
      ),
    );
  }

  Widget _buildTray(double w, double h) {
    return Container(
      width: w, height: h,
      decoration: BoxDecoration(color: const Color(0xFF0F1626), borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.white24)),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: _trayPieces.map((p) {
              int id = p['id'];
              double offsetX = p['offset']['dx'];
              double offsetY = p['offset']['dy'];
              double angle = p['angle'];
              int z = p['z'];
              
              return Positioned(
                left: 10 + (z % 3) * 20 + offsetX, top: 10 + (z ~/ 3) * 20 + offsetY,
                child: Draggable<int>(
                  data: id,
                  onDragStarted: () {
                    setState(() { p['z'] = _trayPieces.map((e) => e['z'] as int).reduce(max) + 1; });
                  },
                  feedback: Material(color: Colors.transparent, child: Transform.rotate(angle: angle, child: SizedBox(width: 60, height: 60, child: _buildPieceImage(id, 60, 60)))),
                  childWhenDragging: const SizedBox(),
                  child: GestureDetector(
                    onTap: () { setState(() => _selectedPieceId = id); },
                    child: Transform.rotate(
                      angle: angle,
                      child: Container(
                        decoration: BoxDecoration(
                          border: _selectedPieceId == id ? Border.all(color: const Color(0xFF00F5D4), width: 3) : null,
                        ),
                        child: _buildPieceImage(id, 50, 50),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        double h = constraints.maxHeight * 0.8;
        double boardW = constraints.maxWidth * 0.65;
        double trayW = constraints.maxWidth * 0.3;

        Widget board = _buildBoard(boardW, h);
        Widget tray = _buildTray(trayW, h);

        Widget mainContent;
        if (widget.layoutType == 0) {
          mainContent = Row(mainAxisAlignment: MainAxisAlignment.center, children: [board, const SizedBox(width: 10), tray]);
        } else if (widget.layoutType == 1) {
          mainContent = Row(mainAxisAlignment: MainAxisAlignment.center, children: [tray, const SizedBox(width: 10), board]);
        } else {
          mainContent = Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _buildTray(constraints.maxWidth * 0.15, h), const SizedBox(width: 5), board, const SizedBox(width: 5), _buildTray(constraints.maxWidth * 0.15, h)
          ]);
        }

        return Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(onPressed: widget.onExit, icon: const Icon(Icons.arrow_back, color: Colors.redAccent)),
                  Text('اشتباه: $_wrongAttempts', style: const TextStyle(color: Colors.white)),
                  Row(children: [const Icon(Icons.monetization_on, color: Colors.amber, size: 20), Text(' ${widget.coins}', style: const TextStyle(color: Colors.amber, fontSize: 16, fontWeight: FontWeight.bold))]),
                  Row(
                    children: [
                      ElevatedButton.icon(onPressed: _useNormalHint, icon: const Icon(Icons.lightbulb), label: const Text('۱ 🪙'), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00F5D4), foregroundColor: Colors.black)),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(onPressed: _usePlusHint, icon: const Icon(Icons.auto_awesome), label: const Text('۱۰ 🪙'), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF9B5DE5), foregroundColor: Colors.white)),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(child: Center(child: mainContent)),
          ],
        );
      },
    );
  }
}
