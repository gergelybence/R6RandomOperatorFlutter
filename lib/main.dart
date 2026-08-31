import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_fortune_wheel/flutter_fortune_wheel.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const R6RandomOperatorApp());
}

class R6RandomOperatorApp extends StatelessWidget {
  const R6RandomOperatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'R6RandomOP',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF1C2026),
        useMaterial3: true,
      ),
      home: const R6HomePage(),
    );
  }
}

class R6HomePage extends StatefulWidget {
  const R6HomePage({super.key});

  @override
  State<R6HomePage> createState() => _R6HomePageState();
}

class _R6HomePageState extends State<R6HomePage> with TickerProviderStateMixin {
  static const Color backgroundColor = Color(0xFF1C2026);

  StreamController<int> _wheelController = StreamController<int>.broadcast();
  final Random _random = Random();

  final List<String> _attackers = <String>[
    'striker.png',
    'sledge.png',
    'thatcher.png',
    'ash.png',
    'thermite.png',
    'twitch.png',
    'montagne.png',
    'glaz.png',
    'fuze.png',
    'blitz.png',
    'iq.png',
    'buck.png',
    'blackbeard.png',
    'capitao.png',
    'hibana.png',
    'jackal.png',
    'ying.png',
    'zofia.png',
    'dokkaebi.png',
    'lion.png',
    'finka.png',
    'maverick.png',
    'nomad.png',
    'gridlock.png',
    'nokk.png',
    'amaru.png',
    'kali.png',
    'iana.png',
    'ace.png',
    'zero.png',
    'flores.png',
    'osa.png',
    'sens.png',
    'grim.png',
    'brava.png',
    'ram.png',
    'deimos.png',
    'rauora.png',
    'solid_snake.png',
  ];

  final List<String> _defenders = <String>[
    'sentry.png',
    'smoke.png',
    'mute.png',
    'castle.png',
    'pulse.png',
    'doc.png',
    'rook.png',
    'kapkan.png',
    'tachanka.png',
    'jager.png',
    'bandit.png',
    'frost.png',
    'valkyrie.png',
    'caveira.png',
    'echo.png',
    'mira.png',
    'lesion.png',
    'ela.png',
    'vigil.png',
    'maestro.png',
    'alibi.png',
    'clash.png',
    'kaid.png',
    'mozzie.png',
    'warden.png',
    'goyo.png',
    'wamai.png',
    'oryx.png',
    'melusi.png',
    'aruni.png',
    'thunderbird.png',
    'thorn.png',
    'azami.png',
    'solis.png',
    'fenrir.png',
    'tubarao.png',
    'skopos.png',
    'denari.png',
    'noor.png'
  ];

  late Set<String> _ownedAttackers;
  late Set<String> _ownedDefenders;

  List<String> _currentOperators = <String>[];
  String _currentFolder = 'Attackers';
  int? _selectedIndex;

  bool _showOnboarding = true;
  bool _showPlaceholder = false;
  bool _showWheel = false;
  bool _showResult = false;
  bool _showSettings = false;
  bool _settingsTabIsAttacker = true;
  bool _isSpinning = false;

  late final AnimationController _wheelFadeController;
  late final AnimationController _resultController;

  late final Animation<double> _wheelOpacity;
  late final Animation<double> _resultScale;
  late final Animation<double> _resultOpacity;

  @override
  void initState() {
    super.initState();

    _ownedAttackers = Set<String>.from(_attackers);
    _ownedDefenders = Set<String>.from(_defenders);

    _checkFirstLaunch();

    _wheelFadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _wheelOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _wheelFadeController, curve: Curves.easeInOut),
    );

    _resultController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _resultScale = Tween<double>(begin: 0.2, end: 1.0).animate(
      CurvedAnimation(parent: _resultController, curve: Curves.elasticOut),
    );

    _resultOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _resultController, curve: Curves.easeIn),
    );
  }

  Future<void> _checkFirstLaunch() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final bool seenOnboarding = prefs.getBool('seen_onboarding') ?? false;

    setState(() {
      if (seenOnboarding) {
        _showOnboarding = false;
        _showPlaceholder = true;
      } else {
        _showOnboarding = true;
        _showPlaceholder = false;
      }
    });
  }

  void _resetToHome() {
    _wheelController.close();
    _wheelController = StreamController<int>.broadcast();

    setState(() {
      _showPlaceholder = true;
      _showWheel = false;
      _showResult = false;
      _showSettings = false;
      _showOnboarding = false;
      _isSpinning = false;
      _selectedIndex = null;
    });
  }

  Future<void> _finishOnboarding() async {
    if (_ownedAttackers.isEmpty || _ownedDefenders.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one Attacker AND one Defender!'),
          backgroundColor: Colors.redAccent,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seen_onboarding', true);

    setState(() {
      _showOnboarding = false;
      _showPlaceholder = true;
    });
  }

  void _startSpin(List<String> allOperators, String folder, Set<String> ownedSet) {
    final List<String> availableOperators =
    allOperators.where((op) => ownedSet.contains(op)).toList();

    if (availableOperators.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please select at least one operator from $folder!'),
          backgroundColor: Colors.redAccent,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    if (_isSpinning) return;

    final int randomIndex = _random.nextInt(availableOperators.length);

    _wheelController.close();
    _wheelController = StreamController<int>.broadcast();

    setState(() {
      _showSettings = false;
      _showPlaceholder = false;
      _showWheel = true;
      _showResult = false;
      _isSpinning = true;
      _selectedIndex = randomIndex;
      _currentOperators = availableOperators;
      _currentFolder = folder;
    });

    _wheelFadeController.reset();
    _resultController.reset();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isSpinning) return;
      _wheelController.add(randomIndex);
    });
  }

  Future<void> _handleWheelFinished() async {
    if (!_isSpinning || _selectedIndex == null || !mounted) return;

    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;

    await _wheelFadeController.forward();
    if (!mounted) return;

    setState(() {
      _showWheel = false;
      _showResult = true;
      _isSpinning = false;
    });

    await _resultController.forward(from: 0.0);
  }

  @override
  void dispose() {
    _wheelController.close();
    _wheelFadeController.dispose();
    _resultController.dispose();
    super.dispose();
  }

  double _getIconSize(int count) {
    if (count <= 0) return 36.0;
    return (900.0 / count).clamp(22.0, 85.0);
  }

  Widget _buildPointer() {
    return IgnorePointer(
      child: ClipPath(
        clipper: _TriangleClipper(),
        child: Container(
          width: 36,
          height: 28,
          color: const Color(0xFFE53935),
        ),
      ),
    );
  }

  Widget _buildWheel() {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double wheelSize = min(
          constraints.maxWidth * 0.90,
          constraints.maxHeight * 0.80,
        );

        final double iconSize = _getIconSize(_currentOperators.length);

        return SizedBox(
          width: wheelSize,
          height: wheelSize + 28,
          child: Stack(
            alignment: Alignment.topCenter,
            children: <Widget>[
              Positioned(
                top: 0,
                child: _buildPointer(),
              ),
              Positioned(
                top: 22,
                left: 0,
                right: 0,
                bottom: 0,
                child: FortuneWheel(
                  selected: _wheelController.stream,
                  indicators: const <FortuneIndicator>[],
                  physics: CircularPanPhysics(
                    duration: const Duration(milliseconds: 4000),
                    curve: Curves.decelerate,
                  ),
                  items: <FortuneItem>[
                    for (int i = 0; i < _currentOperators.length; i++)
                      FortuneItem(
                        style: FortuneItemStyle(
                          color: i % 2 == 0
                              ? const Color(0xFF383E47)
                              : const Color(0xFF282D35),
                          borderColor: const Color(0xFF101216),
                          borderWidth: 2.5,
                        ),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: _currentOperators.length <= 4 ? 24.0 : 12.0,
                            ),
                            child: SizedBox(
                              width: iconSize,
                              height: iconSize,
                              child: Image.asset(
                                'assets/operators/$_currentFolder/${_currentOperators[i]}',
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) =>
                                    Icon(
                                      Icons.image_not_supported,
                                      color: Colors.white54,
                                      size: iconSize * 0.5,
                                    ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                  onAnimationEnd: _handleWheelFinished,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildResult() {
    final int? index = _selectedIndex;

    if (index == null || index < 0 || index >= _currentOperators.length) {
      return const SizedBox.shrink();
    }

    final String op = _currentOperators[index];
    final String cleanName = op
        .replaceAll('_', ' ')
        .replaceAll('.png', '')
        .split(' ')
        .map((word) => word.isNotEmpty
        ? '${word[0].toUpperCase()}${word.substring(1)}'
        : '')
        .join(' ');

    return ScaleTransition(
      scale: _resultScale,
      child: FadeTransition(
        opacity: _resultOpacity,
        child: Container(
          width: 260,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF15181C),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.black, width: 3),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Colors.black45,
                blurRadius: 12,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(
                width: 160,
                height: 160,
                child: Image.asset(
                  'assets/operators/$_currentFolder/$op',
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.image_not_supported,
                    size: 60,
                    color: Colors.white54,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                cleanName,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                  color: Colors.white,
                  letterSpacing: 1.1,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOperatorSelectorContent({required bool isOnboarding}) {
    final List<String> currentList =
    _settingsTabIsAttacker ? _attackers : _defenders;
    final Set<String> currentOwned =
    _settingsTabIsAttacker ? _ownedAttackers : _ownedDefenders;

    final Color confirmButtonColor = _settingsTabIsAttacker
        ? const Color(0xFF1B75D0)
        : const Color(0xFFF58020);

    return Column(
      children: <Widget>[
        if (isOnboarding) ...[
          const Padding(
            padding: EdgeInsets.only(top: 12.0, bottom: 4.0),
            child: Text(
              'WELCOME TO R6 RANDOMIZER',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
                color: Colors.white,
              ),
            ),
          ),
          const Text(
            'Which operators do you own in Rainbow Six Siege?',
            style: TextStyle(fontSize: 13, color: Colors.white60),
          ),
          const SizedBox(height: 12),
        ] else ...[
          const Text(
            'FILTER OPERATORS',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 12),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            ChoiceChip(
              label: Text('Attackers (${_ownedAttackers.length}/${_attackers.length})'),
              selected: _settingsTabIsAttacker,
              onSelected: (val) => setState(() => _settingsTabIsAttacker = true),
              selectedColor: const Color(0xFF1B75D0),
            ),
            const SizedBox(width: 12),
            ChoiceChip(
              label: Text('Defenders (${_ownedDefenders.length}/${_defenders.length})'),
              selected: !_settingsTabIsAttacker,
              onSelected: (val) => setState(() => _settingsTabIsAttacker = false),
              selectedColor: const Color(0xFFF58020),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            ElevatedButton.icon(
              icon: const Icon(Icons.select_all, size: 18),
              label: const Text('Select All'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2B313A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              ),
              onPressed: () {
                setState(() {
                  if (_settingsTabIsAttacker) {
                    _ownedAttackers.addAll(_attackers);
                  } else {
                    _ownedDefenders.addAll(_defenders);
                  }
                });
              },
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.deselect, size: 18),
              label: const Text('Deselect All'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white70,
                side: const BorderSide(color: Colors.white24),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              ),
              onPressed: () {
                setState(() {
                  if (_settingsTabIsAttacker) {
                    _ownedAttackers.clear();
                  } else {
                    _ownedDefenders.clear();
                  }
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              childAspectRatio: 0.85,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: currentList.length,
            itemBuilder: (context, index) {
              final String op = currentList[index];
              final bool isSelected = currentOwned.contains(op);
              final String folder =
              _settingsTabIsAttacker ? 'Attackers' : 'Defenders';

              final String cleanName = op
                  .replaceAll('_', ' ')
                  .replaceAll('.png', '')
                  .split(' ')
                  .map((word) => word.isNotEmpty
                  ? '${word[0].toUpperCase()}${word.substring(1)}'
                  : '')
                  .join(' ');

              return InkWell(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      currentOwned.remove(op);
                    } else {
                      currentOwned.add(op);
                    }
                  });
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF2B313A)
                        : const Color(0xFF15181C),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? (_settingsTabIsAttacker
                          ? const Color(0xFF1B75D0)
                          : const Color(0xFFF58020))
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Stack(
                    children: <Widget>[
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Opacity(
                              opacity: isSelected ? 1.0 : 0.3,
                              child: SizedBox(
                                width: 38,
                                height: 38,
                                child: Image.asset(
                                  'assets/operators/$folder/$op',
                                  fit: BoxFit.contain,
                                  errorBuilder: (ctx, err, stack) =>
                                  const Icon(Icons.person, color: Colors.white30),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              cleanName,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: isSelected ? Colors.white : Colors.white38,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Icon(
                          isSelected ? Icons.check_circle : Icons.circle_outlined,
                          size: 16,
                          color: isSelected
                              ? (_settingsTabIsAttacker
                              ? const Color(0xFF1B75D0)
                              : const Color(0xFFF58020))
                              : Colors.white24,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (isOnboarding)
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _finishOnboarding,
                style: ElevatedButton.styleFrom(
                  backgroundColor: confirmButtonColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                ),
                child: const Text(
                  'CONFIRM',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBottomButtons() {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      child: Row(
        children: <Widget>[
          Expanded(
            child: SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: () =>
                    _startSpin(_attackers, 'Attackers', _ownedAttackers),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1B75D0),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                  elevation: 2,
                ),
                child: const Text(
                  'Attackers',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: () =>
                    _startSpin(_defenders, 'Defenders', _ownedDefenders),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF58020),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                  elevation: 2,
                ),
                child: const Text(
                  'Defenders',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            if (!_showOnboarding)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    !_showPlaceholder || _showSettings
                        ? IconButton(
                      icon: const Icon(Icons.home_rounded, color: Colors.white, size: 30),
                      tooltip: 'Main Menu',
                      onPressed: _resetToHome,
                    )
                        : const SizedBox(width: 48, height: 48),
                    IconButton(
                      icon: Icon(
                        _showSettings ? Icons.check_circle_rounded : Icons.tune_rounded,
                        color: _showSettings
                            ? (_settingsTabIsAttacker
                            ? const Color(0xFF1B75D0)
                            : const Color(0xFFF58020))
                            : Colors.white,
                        size: 28,
                      ),
                      tooltip: _showSettings ? 'Save & Close' : 'Filter Operators',
                      onPressed: () {
                        setState(() {
                          _showSettings = !_showSettings;
                          if (_showSettings) {
                            _showPlaceholder = false;
                            _showWheel = false;
                            _showResult = false;
                          } else {
                            _showPlaceholder = true;
                          }
                        });
                      },
                    ),
                  ],
                ),
              ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _showOnboarding
                    ? _buildOperatorSelectorContent(isOnboarding: true)
                    : _showSettings
                    ? _buildOperatorSelectorContent(isOnboarding: false)
                    : _showPlaceholder
                    ? const Center(
                  child: R6PlaceholderWidget(key: ValueKey('placeholder')),
                )
                    : Center(
                  child: Stack(
                    key: const ValueKey('picker'),
                    alignment: Alignment.center,
                    children: <Widget>[
                      if (_showWheel && _currentOperators.isNotEmpty)
                        FadeTransition(
                          opacity: _wheelOpacity,
                          child: _buildWheel(),
                        ),
                      if (_showResult) _buildResult(),
                    ],
                  ),
                ),
              ),
            ),
            if (!_showSettings && !_showOnboarding) _buildBottomButtons(),
          ],
        ),
      ),
    );
  }
}

class R6PlaceholderWidget extends StatelessWidget {
  const R6PlaceholderWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        SizedBox(
          width: 160,
          height: 160,
          child: Image.asset(
            'assets/R6_logo.png',
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const Icon(
              Icons.error_outline,
              size: 60,
              color: Colors.white54,
            ),
          ),
        ),
        const SizedBox(height: 30),
        const Text(
          'RANDOM OPERATOR',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: Colors.white54,
            letterSpacing: 3.0,
          ),
        ),
      ],
    );
  }
}

class TacticalOperatorPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint bgPaint = Paint()
      ..color = const Color(0xFF252B33)
      ..style = PaintingStyle.fill;

    final Paint borderPaint = Paint()
      ..color = const Color(0xFF38414E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    final Paint visorPaint = Paint()
      ..color = const Color(0xFF15181C)
      ..style = PaintingStyle.fill;

    final double w = size.width;
    final double h = size.height;

    final Path path = Path();
    path.moveTo(w * 0.2, h * 0.1);
    path.lineTo(w * 0.8, h * 0.1);
    path.lineTo(w * 0.95, h * 0.4);
    path.lineTo(w * 0.75, h * 0.9);
    path.lineTo(w * 0.25, h * 0.9);
    path.lineTo(w * 0.05, h * 0.4);
    path.close();

    canvas.drawPath(path, bgPaint);
    canvas.drawPath(path, borderPaint);

    final Rect visorRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.42),
      width: w * 0.6,
      height: h * 0.22,
    );
    final RRect visorRRect = RRect.fromRectAndRadius(visorRect, const Radius.circular(8));
    canvas.drawRRect(visorRRect, visorPaint);

    final Paint accentPaint = Paint()
      ..color = const Color(0xFF1B75D0).withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawLine(Offset(w * 0.3, h * 0.2), Offset(w * 0.4, h * 0.2), accentPaint);
    canvas.drawLine(Offset(w * 0.6, h * 0.2), Offset(w * 0.7, h * 0.2), accentPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TriangleClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final Path path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width, 0);
    path.lineTo(size.width / 2, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}