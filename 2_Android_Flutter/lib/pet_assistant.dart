import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

// ============================================================================
// MADDE 3: HER PERSONEL İÇİN SABİT, DETERMINISTIK BENZERSİZ RENK
// ============================================================================
({Color bg, Color bar, Color fg}) deterministicStaffColor(String name, bool isDark) {
  final clean = name.trim().toUpperCase();
  int hash = 5381;
  for (int i = 0; i < clean.length; i++) {
    hash = ((hash << 5) + hash + clean.codeUnitAt(i)) & 0x7FFFFFFF;
  }
  final hue = ((hash * 137) % 360).toDouble();
  final bg = isDark
      ? HSLColor.fromAHSL(1.0, hue, 0.44, 0.19).toColor()
      : HSLColor.fromAHSL(1.0, hue, 0.58, 0.94).toColor();
  final bar = HSLColor.fromAHSL(1.0, hue, 0.78, isDark ? 0.62 : 0.44).toColor();
  final fg = isDark
      ? HSLColor.fromAHSL(1.0, hue, 0.35, 0.92).toColor()
      : HSLColor.fromAHSL(1.0, hue, 0.75, 0.26).toColor();
  return (bg: bg, bar: bar, fg: fg);
}

// ============================================================================
// MADDE 5 & 6: 12 AY İÇİN AYRI RETRO TAKVİM YAPRAĞI RENK PALETLERİ
// ============================================================================
class RetroMonthPalette {
  final int month;
  final Color headerBg;
  final Color headerFg;
  final Color paperBg;
  final Color border;
  final Color accent;
  final Color badgeBg;

  const RetroMonthPalette({
    required this.month,
    required this.headerBg,
    required this.headerFg,
    required this.paperBg,
    required this.border,
    required this.accent,
    required this.badgeBg,
  });

  static RetroMonthPalette forMonth(int m) {
    switch (m) {
      case 1:
        return const RetroMonthPalette(month: 1, headerBg: Color(0xFF1D3557), headerFg: Colors.white, paperBg: Color(0xFFF7FAFC), border: Color(0xFF457B9D), accent: Color(0xFF1D3557), badgeBg: Color(0xFFE2ECF5));
      case 2:
        return const RetroMonthPalette(month: 2, headerBg: Color(0xFF6D28D9), headerFg: Colors.white, paperBg: Color(0xFFFAF7FF), border: Color(0xFF8B5CF6), accent: Color(0xFF5B21B6), badgeBg: Color(0xFFEDE9FE));
      case 3:
        return const RetroMonthPalette(month: 3, headerBg: Color(0xFF15803D), headerFg: Colors.white, paperBg: Color(0xFFF4FBF6), border: Color(0xFF22C55E), accent: Color(0xFF166534), badgeBg: Color(0xFFDCFCE7));
      case 4:
        return const RetroMonthPalette(month: 4, headerBg: Color(0xFFBE185D), headerFg: Colors.white, paperBg: Color(0xFFFFF5F9), border: Color(0xFFEC4899), accent: Color(0xFF9D174D), badgeBg: Color(0xFFFCE7F3));
      case 5:
        return const RetroMonthPalette(month: 5, headerBg: Color(0xFF0F766E), headerFg: Colors.white, paperBg: Color(0xFFF2FBF9), border: Color(0xFF14B8A6), accent: Color(0xFF115E59), badgeBg: Color(0xFFCCFBF1));
      case 6:
        return const RetroMonthPalette(month: 6, headerBg: Color(0xFFB45309), headerFg: Colors.white, paperBg: Color(0xFFFFFBF2), border: Color(0xFFF59E0B), accent: Color(0xFF92400E), badgeBg: Color(0xFFFEF3C7));
      case 7:
        return const RetroMonthPalette(month: 7, headerBg: Color(0xFFC2410C), headerFg: Colors.white, paperBg: Color(0xFFFFF7F2), border: Color(0xFFF97316), accent: Color(0xFF9A3412), badgeBg: Color(0xFFFFEDD5));
      case 8:
        return const RetroMonthPalette(month: 8, headerBg: Color(0xFF0369A1), headerFg: Colors.white, paperBg: Color(0xFFF2F9FE), border: Color(0xFF0EA5E9), accent: Color(0xFF075985), badgeBg: Color(0xFFE0F2FE));
      case 9:
        return const RetroMonthPalette(month: 9, headerBg: Color(0xFF854D0E), headerFg: Colors.white, paperBg: Color(0xFFFDFBF4), border: Color(0xFFCA8A04), accent: Color(0xFF713F12), badgeBg: Color(0xFFFEF9C3));
      case 10:
        return const RetroMonthPalette(month: 10, headerBg: Color(0xFF9A3412), headerFg: Colors.white, paperBg: Color(0xFFFDF6F3), border: Color(0xFFEA580C), accent: Color(0xFF7C2D12), badgeBg: Color(0xFFFFEDD5));
      case 11:
        return const RetroMonthPalette(month: 11, headerBg: Color(0xFF3730A3), headerFg: Colors.white, paperBg: Color(0xFFF5F6FF), border: Color(0xFF6366F1), accent: Color(0xFF312E81), badgeBg: Color(0xFFE0E7FF));
      default:
        return const RetroMonthPalette(month: 12, headerBg: Color(0xFFB91C1C), headerFg: Colors.white, paperBg: Color(0xFFFFF7F5), border: Color(0xFFDC2626), accent: Color(0xFF991B1B), badgeBg: Color(0xFFFEE2E2));
    }
  }

  static RetroMonthPalette forIsoDate(String iso) {
    final p = iso.split('-');
    if (p.length >= 2) {
      final m = int.tryParse(p[1]);
      if (m != null && m >= 1 && m <= 12) return forMonth(m);
    }
    return forMonth(12);
  }
}

// ============================================================================
// MADDE 12 & 13: 4 EVCİL HAYVAN ASİSTANI (2 KÖPEK + 2 KEDİ)
// ============================================================================
enum PetAssistantId { korsan, rio, tekir, yavru }

extension PetAssistantMeta on PetAssistantId {
  String get displayName => switch (this) {
        PetAssistantId.korsan => 'Korsan',
        PetAssistantId.rio => 'Rio',
        PetAssistantId.tekir => 'Büyük Tekir',
        PetAssistantId.yavru => 'Beyazlı Yavru',
      };

  String get subtitle => switch (this) {
        PetAssistantId.korsan => 'Av Köpeği Pointer • Erkek • Maskot',
        PetAssistantId.rio => 'Dogo Arjantino • Dişi • Çok Sevecen',
        PetAssistantId.tekir => 'İri Uzun Tüylü Tekir • Ağırbaşlı',
        PetAssistantId.yavru => 'Beyazlı Calico Yavru • Yaramaz',
      };

  bool get isDog => this == PetAssistantId.korsan || this == PetAssistantId.rio;

  String get assetPath => 'assets/pets/pet_$name.png';

  List<String> get tapLines => switch (this) {
        PetAssistantId.korsan => ['Hav! Ben Korsan, vardiya hazır!', 'Pati verdim! Çift tıkla sor.', 'Koku aldım, nöbet zamanı!', 'Sev beni, kuyruk sallıyorum!'],
        PetAssistantId.rio => ['Hav hav! Kuyruğum durmuyor!', 'Rio seni çok seviyor!', 'Biraz daha sev, çift tıkla konuşalım!', 'Vardiyanı hemen hesaplayayım!'],
        PetAssistantId.tekir => ['Mırrr... Keyfim yerinde.', 'Pati yalıyorum, çift tıkla sor.', 'Sakin ol, çalışma günlerin bende.', 'Gıdımı sev ama fazla değil!'],
        PetAssistantId.yavru => ['Miyav! Yakala beni!', 'Hop zıpladım! Çift tıkla sor!', 'Çok yaramazım, oyun oynayalım!', 'Mır mır! Vardiyanı söyleyeyim!'],
      };
}

// ============================================================================
// MADDE 11: EVCİL HAYVAN TEMALI ARKA PLAN DUVAR DESENİ (PATİ, KULÜBE, MAMA/SU KABI, KEDİ, KEMİK)
// ============================================================================
class PetWallpaperLayer extends StatelessWidget {
  final Color accent;
  final Color heading;
  final bool isDark;

  const PetWallpaperLayer({
    super.key,
    required this.accent,
    required this.heading,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _PetWallpaperPainter(accent: accent, heading: heading, isDark: isDark),
        size: Size.infinite,
      ),
    );
  }
}

class _PetWallpaperPainter extends CustomPainter {
  final Color accent;
  final Color heading;
  final bool isDark;

  _PetWallpaperPainter({required this.accent, required this.heading, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final cols = math.max(4, (size.width / 86).floor());
    final rows = math.max(8, (size.height / 94).floor());
    final cellW = size.width / cols;
    final cellH = size.height / rows;
    final alpha = isDark ? 0.065 : 0.055;

    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final kind = (r * 7 + c * 3) % 5;
        final cx = c * cellW + (r.isEven ? cellW * 0.35 : cellW * 0.65);
        final cy = r * cellH + cellH * 0.45;
        final color = (r + c).isEven ? accent.withValues(alpha: alpha) : heading.withValues(alpha: alpha);
        final paint = Paint()..color = color..style = PaintingStyle.fill;
        final stroke = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 2;

        if (kind == 0) {
          // Pati
          canvas.drawOval(Rect.fromCenter(center: Offset(cx, cy + 2), width: 16, height: 12), paint);
          for (final off in const [Offset(-9, -8), Offset(-3, -11), Offset(3, -11), Offset(9, -8)]) {
            canvas.drawOval(Rect.fromCenter(center: Offset(cx + off.dx, cy + off.dy), width: 6, height: 7), paint);
          }
        } else if (kind == 1) {
          // Kulübe
          final roof = Path()
            ..moveTo(cx - 13, cy - 1)
            ..lineTo(cx, cy - 13)
            ..lineTo(cx + 13, cy - 1)
            ..close();
          canvas.drawPath(roof, paint);
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 10, cy - 1, 20, 14), const Radius.circular(2)), stroke);
        } else if (kind == 2) {
          // Mama / Su Kabı
          final bowl = Path()
            ..moveTo(cx - 11, cy)
            ..lineTo(cx + 11, cy)
            ..lineTo(cx + 14, cy + 9)
            ..lineTo(cx - 14, cy + 9)
            ..close();
          canvas.drawPath(bowl, paint);
          canvas.drawOval(Rect.fromCenter(center: Offset(cx, cy - 1), width: 16, height: 6), paint);
        } else if (kind == 3) {
          // Kedi başı
          canvas.drawOval(Rect.fromCenter(center: Offset(cx, cy + 1), width: 18, height: 15), paint);
          final e1 = Path()..moveTo(cx - 8, cy - 3)..lineTo(cx - 9, cy - 13)..lineTo(cx - 2, cy - 6)..close();
          final e2 = Path()..moveTo(cx + 8, cy - 3)..lineTo(cx + 9, cy - 13)..lineTo(cx + 2, cy - 6)..close();
          canvas.drawPath(e1, paint);
          canvas.drawPath(e2, paint);
        } else {
          // Kemik
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, cy), width: 20, height: 6), const Radius.circular(3)), paint);
          for (final off in const [Offset(-9, -3), Offset(-9, 3), Offset(9, -3), Offset(9, 3)]) {
            canvas.drawCircle(Offset(cx + off.dx, cy + off.dy), 3.2, paint);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PetWallpaperPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.heading != heading || oldDelegate.isDark != isDark;
}

// ============================================================================
// MADDE 13: 2D GERÇEKÇİ FİZİKLİ CANLI EVCİL HAYVAN ASİSTANI + MİNİ YUVA (50 FPS)
// ============================================================================
enum _PetBehavior { walk, idle, sniff, stalk, stretch, pounce, groom, eat, drink, poop, sleep, play, flee }
enum _PetStation { none, food, water, bed, toilet }

class _PawPrint {
  final double x;
  final double y;
  final double angle;
  double life;
  _PawPrint(this.x, this.y, this.angle, this.life);
}

class _PetParticle {
  final String emoji;
  double x;
  double y;
  final double vx;
  final double vy;
  double life;
  final double size;
  _PetParticle(this.emoji, this.x, this.y, this.vx, this.vy, this.life, this.size);
}

class PetAssistantOverlay extends StatefulWidget {
  final PetAssistantId pet;
  final bool enabled;
  final Color cardColor;
  final Color textColor;
  final Color accentColor;
  final String? incomingNotification;
  final VoidCallback onNotificationConsumed;
  final VoidCallback onOpenChat;

  const PetAssistantOverlay({
    super.key,
    required this.pet,
    required this.enabled,
    required this.cardColor,
    required this.textColor,
    required this.accentColor,
    required this.incomingNotification,
    required this.onNotificationConsumed,
    required this.onOpenChat,
  });

  @override
  State<PetAssistantOverlay> createState() => _PetAssistantOverlayState();
}

class _PetAssistantOverlayState extends State<PetAssistantOverlay> {
  final _rng = math.Random();
  Timer? _timer;
  static const double _dt = 0.02;

  double _x = 140;
  double _y = 480;
  double _vx = 0;
  double _vy = 0;
  double _targetX = 220;
  double _targetY = 440;
  bool _facingRight = true;
  _PetBehavior _state = _PetBehavior.walk;
  _PetStation _pendingStation = _PetStation.none;
  double _stateTimer = 2.6;
  double _simTime = 0;
  double _stridePhase = 0;
  double _jumpH = 0;
  double _jumpV = 0;
  double _particleAccum = 0;

  // Mini Yuva & İhtiyaçlar
  bool _cornerExpanded = true;
  double _foodBowl = 75;
  double _waterBowl = 80;
  double _hunger = 76;
  double _thirst = 80;
  double _energy = 86;
  double _bladder = 24;
  double _hygiene = 88;
  bool _padHasPoop = false;

  String? _bubble;
  double _bubbleTimer = 0;
  bool _showHeart = false;
  final List<_PawPrint> _paws = [];
  final List<_PetParticle> _particles = [];
  double _pawAccum = 0;
  bool _positioned = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 20), (_) => _tick());
  }

  @override
  void didUpdateWidget(covariant PetAssistantOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.incomingNotification != null && widget.incomingNotification!.isNotEmpty) {
      _bubble = '🔔 ${widget.incomingNotification!}';
      _bubbleTimer = 4.2;
      _state = _PetBehavior.play;
      _jumpV = 240;
      _stateTimer = 2.4;
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onNotificationConsumed());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Offset _stationPoint(_PetStation st, Size sz) {
    final baseY = math.max(180.0, sz.height - 170.0);
    switch (st) {
      case _PetStation.food:
        return Offset(42, baseY);
      case _PetStation.water:
        return Offset(94, baseY);
      case _PetStation.bed:
        return Offset(146, baseY);
      case _PetStation.toilet:
        return Offset(198, baseY);
      case _PetStation.none:
        return Offset(_x, _y);
    }
  }

  bool get _needsAttention => _foodBowl < 20 || _waterBowl < 20 || _padHasPoop || _hunger < 35 || _thirst < 35;

  void _spawnBurst(List<String> emojis, Offset pt, {int count = 3}) {
    for (int i = 0; i < count; i++) {
      _particles.add(_PetParticle(
        emojis[i % emojis.length],
        pt.dx + (_rng.nextDouble() * 26 - 13),
        pt.dy + (_rng.nextDouble() * 14 - 7),
        _rng.nextDouble() * 34 - 17,
        -(22 + _rng.nextDouble() * 22),
        1.0,
        12 + _rng.nextDouble() * 4,
      ));
    }
    if (_particles.length > 18) {
      _particles.removeRange(0, _particles.length - 18);
    }
  }

  void _sendToStation(_PetStation st, Size sz) {
    final dest = _stationPoint(st, sz);
    _pendingStation = st;
    _targetX = dest.dx;
    _targetY = dest.dy;
    _state = _PetBehavior.walk;
    _stateTimer = 8.0;
  }

  void _refillFood(Size sz) {
    setState(() {
      _foodBowl = 100;
      final pt = _stationPoint(_PetStation.food, sz);
      _spawnBurst(['🍖', '✨', '🥣'], Offset(pt.dx, pt.dy + 16), count: 4);
      _bubble = widget.pet.isDog ? 'Yaşasın taze mama! Geliyorum! 🍖' : 'Mama sesi duydum, geliyorum! 🥣';
      _bubbleTimer = 3.2;
      _sendToStation(_PetStation.food, sz);
    });
  }

  void _refillWater(Size sz) {
    setState(() {
      _waterBowl = 100;
      final pt = _stationPoint(_PetStation.water, sz);
      _spawnBurst(['💧', '💦', '✨'], Offset(pt.dx, pt.dy + 16), count: 4);
      _bubble = 'Taze su konuldu, hemen içeyim! 💧';
      _bubbleTimer = 3.0;
      _sendToStation(_PetStation.water, sz);
    });
  }

  void _callToBed(Size sz) {
    setState(() {
      final pt = _stationPoint(_PetStation.bed, sz);
      _spawnBurst(['💤', '✨'], Offset(pt.dx, pt.dy + 14), count: 3);
      _bubble = 'Minderime geçip biraz kestireyim... 🛏️';
      _bubbleTimer = 3.0;
      _sendToStation(_PetStation.bed, sz);
    });
  }

  void _handlePadTap(Size sz) {
    setState(() {
      final pt = _stationPoint(_PetStation.toilet, sz);
      if (_padHasPoop) {
        _padHasPoop = false;
        _hygiene = math.min(100, _hygiene + 25);
        _spawnBurst(['🧹', '✨', '💚'], Offset(pt.dx, pt.dy + 14), count: 5);
        _bubble = 'Alanım tertemiz oldu, teşekkürler! ✨';
        _bubbleTimer = 3.0;
        _state = _PetBehavior.play;
        _jumpV = 240;
        _stateTimer = 2.0;
      } else {
        _hygiene = 100;
        _spawnBurst(['✨', '👅', '❤️'], Offset(_x, _y - 12), count: 4);
        _bubble = widget.pet.isDog ? 'Tüylerim parladı! ✨' : 'Mırrr... Tımar vakti! ✨';
        _bubbleTimer = 2.8;
        _state = _PetBehavior.groom;
        _pendingStation = _PetStation.none;
        _stateTimer = 3.2;
      }
    });
  }

  void _pickTarget(Size sz, {bool farFromCurrent = false}) {
    const minX = 46.0;
    final maxX = math.max(96.0, sz.width - 46.0);
    const minY = 110.0;
    final maxY = math.max(190.0, sz.height - 185.0);
    if (farFromCurrent) {
      _targetX = _x < sz.width * 0.5
          ? sz.width * 0.6 + _rng.nextDouble() * math.max(10.0, maxX - sz.width * 0.6)
          : minX + _rng.nextDouble() * math.max(10.0, sz.width * 0.4 - minX);
    } else {
      _targetX = minX + _rng.nextDouble() * (maxX - minX);
    }
    _targetY = minY + _rng.nextDouble() * (maxY - minY);
  }

  void _arriveAtStation(_PetStation st) {
    final pet = widget.pet;
    _pendingStation = _PetStation.none;
    _particleAccum = 0;
    switch (st) {
      case _PetStation.food:
        if (_foodBowl > 5) {
          _state = _PetBehavior.eat;
          _stateTimer = 3.8;
          _bubble = pet.isDog ? 'Ham hum! Mama nefis! 🥣' : 'Kıtır kıtır mama keyfi! 🥣';
          _bubbleTimer = 3.4;
        } else {
          _state = _PetBehavior.idle;
          _stateTimer = 2.6;
          _bubble = 'Mama kabım boşalmış, doldurur musun? 🥣';
          _bubbleTimer = 3.6;
        }
        break;
      case _PetStation.water:
        if (_waterBowl > 5) {
          _state = _PetBehavior.drink;
          _stateTimer = 3.2;
          _bubble = 'Lıkır lıkır serin su! 💧';
          _bubbleTimer = 3.0;
        } else {
          _state = _PetBehavior.idle;
          _stateTimer = 2.6;
          _bubble = 'Su kabım boş, su koyar mısın? 💧';
          _bubbleTimer = 3.6;
        }
        break;
      case _PetStation.bed:
        _state = _PetBehavior.sleep;
        _stateTimer = pet == PetAssistantId.tekir ? 6.5 : 5.0;
        _bubble = 'Minderim çok rahat... İyi uykular 💤';
        _bubbleTimer = 2.8;
        break;
      case _PetStation.toilet:
        _state = _PetBehavior.poop;
        _stateTimer = 2.6;
        _bubble = pet.isDog ? 'Çim alanıma uğradım 🌿' : 'Kum kabına girdim 🪣';
        _bubbleTimer = 2.5;
        break;
      case _PetStation.none:
        _state = _PetBehavior.idle;
        _stateTimer = 2.0;
        break;
    }
  }

  void _tick() {
    if (!mounted || !widget.enabled) return;
    final sz = MediaQuery.of(context).size;
    if (!_positioned && sz.width > 100) {
      _x = (sz.width * 0.72).clamp(48.0, sz.width - 56.0);
      _y = (sz.height - 220.0).clamp(120.0, sz.height - 150.0);
      _pickTarget(sz);
      _positioned = true;
    }

    setState(() {
      _simTime += _dt;

      // Yavaş doğal ihtiyaç değişimi
      _hunger = math.max(0, _hunger - _dt * 0.35);
      _thirst = math.max(0, _thirst - _dt * 0.42);
      _energy = math.max(0, _energy - _dt * (_state == _PetBehavior.walk || _state == _PetBehavior.play ? 0.38 : 0.14));
      _hygiene = math.max(0, _hygiene - _dt * 0.12);
      _bladder = math.min(100, _bladder + _dt * 0.28);

      // İhtiyaç animasyonu sırasında partikül & dolum
      _particleAccum += _dt;
      if (_state == _PetBehavior.eat) {
        _hunger = math.min(100, _hunger + _dt * 16.0);
        _foodBowl = math.max(0, _foodBowl - _dt * 7.5);
        _bladder = math.min(100, _bladder + _dt * 4.5);
        if (_particleAccum >= 0.55) {
          _particleAccum = 0;
          _spawnBurst(['🍖', '✨'], Offset(_x + (_facingRight ? 18 : -18), _y + 4), count: 1);
        }
      } else if (_state == _PetBehavior.drink) {
        _thirst = math.min(100, _thirst + _dt * 18.0);
        _waterBowl = math.max(0, _waterBowl - _dt * 8.5);
        _bladder = math.min(100, _bladder + _dt * 6.0);
        if (_particleAccum >= 0.48) {
          _particleAccum = 0;
          _spawnBurst(['💧', '💦'], Offset(_x + (_facingRight ? 18 : -18), _y + 4), count: 1);
        }
      } else if (_state == _PetBehavior.sleep) {
        _energy = math.min(100, _energy + _dt * 14.0);
        if (_particleAccum >= 1.1) {
          _particleAccum = 0;
          _spawnBurst(['💤'], Offset(_x + 10, _y - 18), count: 1);
        }
      } else if (_state == _PetBehavior.groom) {
        _hygiene = math.min(100, _hygiene + _dt * 15.0);
        if (_particleAccum >= 0.65) {
          _particleAccum = 0;
          _spawnBurst(['✨', '👅'], Offset(_x, _y - 10), count: 1);
        }
      } else if (_state == _PetBehavior.poop) {
        if (_particleAccum >= 0.7) {
          _particleAccum = 0;
          _spawnBurst(['💨'], Offset(_x + (_facingRight ? -16 : 16), _y + 12), count: 1);
        }
      }

      if (_bubbleTimer > 0) {
        _bubbleTimer -= _dt;
        if (_bubbleTimer <= 0) {
          _bubble = null;
          _showHeart = false;
        }
      }

      for (final p in _paws) {
        p.life -= _dt * 0.55;
      }
      _paws.removeWhere((p) => p.life <= 0);

      for (final pt in _particles) {
        pt.x += pt.vx * _dt;
        pt.y += pt.vy * _dt;
        pt.life -= _dt * 0.9;
      }
      _particles.removeWhere((pt) => pt.life <= 0);

      if (_jumpH > 0 || _jumpV != 0) {
        _jumpH += _jumpV * _dt;
        _jumpV -= 920.0 * _dt;
        if (_jumpH <= 0) {
          _jumpH = 0;
          _jumpV = 0;
        }
      }

      const minX = 34.0;
      final maxX = math.max(90.0, sz.width - 42.0);
      const minY = 96.0;
      final maxY = math.max(180.0, sz.height - 165.0);

      final pet = widget.pet;
      final isMoving = _state == _PetBehavior.walk ||
          _state == _PetBehavior.flee ||
          _state == _PetBehavior.stalk ||
          _state == _PetBehavior.pounce;

      if (isMoving) {
        final dx = _targetX - _x;
        final dy = _targetY - _y;
        final dist = math.sqrt(dx * dx + dy * dy);

        double maxSpd;
        if (_state == _PetBehavior.flee) {
          maxSpd = pet == PetAssistantId.yavru ? 245.0 : 190.0;
        } else if (_state == _PetBehavior.pounce) {
          maxSpd = 230.0;
        } else if (_state == _PetBehavior.stalk) {
          maxSpd = 46.0;
        } else if (_pendingStation != _PetStation.none) {
          maxSpd = 128.0;
        } else {
          maxSpd = pet == PetAssistantId.yavru
              ? 118.0
              : (pet == PetAssistantId.tekir ? 62.0 : (pet == PetAssistantId.rio ? 96.0 : 90.0));
        }

        const arriveR = 56.0;
        final desiredSpd = dist < arriveR ? maxSpd * math.max(0.18, dist / arriveR) : maxSpd;
        final wander = math.sin(_simTime * 2.4) * (_state == _PetBehavior.walk && _pendingStation == _PetStation.none ? 14.0 : 3.0);
        final dvx = dist > 2 ? (dx / dist) * desiredSpd : 0.0;
        final dvy = dist > 2 ? (dy / dist) * desiredSpd + wander : 0.0;
        final accel = (_state == _PetBehavior.flee || _state == _PetBehavior.pounce) ? 8.5 : 4.8;

        _vx += (dvx - _vx) * math.min(1.0, accel * _dt);
        _vy += (dvy - _vy) * math.min(1.0, accel * _dt);

        _x = (_x + _vx * _dt).clamp(minX, maxX);
        _y = (_y + _vy * _dt).clamp(minY, maxY);

        if (_vx.abs() > 6.0) _facingRight = _vx >= 0;

        final spd = math.sqrt(_vx * _vx + _vy * _vy);
        _stridePhase += spd * _dt * 0.14;

        if (_jumpH < 2.0 && spd > 28.0) {
          _pawAccum += spd * _dt;
          if (_pawAccum >= 32.0) {
            _pawAccum = 0;
            final ang = math.atan2(_vy, _vx) + math.pi / 2;
            _paws.add(_PawPrint(_x, _y + 20, ang, 1.0));
            if (_paws.length > 6) _paws.removeAt(0);
          }
        }
        if (dist < 16.0) {
          if (_pendingStation != _PetStation.none) {
            _arriveAtStation(_pendingStation);
            return;
          } else {
            _stateTimer = math.min(_stateTimer, 0.05);
          }
        }
      } else {
        _vx *= 0.84;
        _vy *= 0.84;
        if (_state == _PetBehavior.play && _jumpH == 0 && _rng.nextInt(15) == 0) {
          _jumpV = pet.isDog ? 195.0 : 230.0;
        }
      }

      _stateTimer -= _dt;
      if (_stateTimer <= 0) {
        if (_state == _PetBehavior.poop) {
          _bladder = 0;
          _padHasPoop = true;
          _spawnBurst(['💨', '✨'], Offset(_x, _y + 12), count: 3);
        }
        _pickNext(sz);
      }
    });
  }

  void _pickNext(Size sz) {
    final pet = widget.pet;
    if (_bladder >= 78 && !_padHasPoop) {
      _sendToStation(_PetStation.toilet, sz);
      return;
    }
    if (_hunger < 42) {
      _sendToStation(_PetStation.food, sz);
      return;
    }
    if (_thirst < 42) {
      _sendToStation(_PetStation.water, sz);
      return;
    }
    if (_energy < 34) {
      _sendToStation(_PetStation.bed, sz);
      return;
    }
    if (_hygiene < 52) {
      _state = _PetBehavior.groom;
      _stateTimer = 3.2;
      _bubble = 'Tüylerimi temizliyorum... ✨';
      _bubbleTimer = 2.8;
      return;
    }

    final r = _rng.nextInt(100);
    if (r < 40) {
      _state = _PetBehavior.walk;
      _pendingStation = _PetStation.none;
      _pickTarget(sz);
      _stateTimer = 3.0 + _rng.nextDouble() * 2.8;
    } else if (r < 54) {
      if (pet.isDog) {
        _state = _PetBehavior.sniff;
        _stateTimer = 2.2 + _rng.nextDouble() * 1.3;
        if (_rng.nextInt(3) == 0) {
          _bubble = pet == PetAssistantId.korsan ? 'İz sürüyorum... 👃' : 'Burada güzel koku var! 👃';
          _bubbleTimer = 2.6;
        }
      } else {
        _state = pet == PetAssistantId.yavru ? _PetBehavior.pounce : _PetBehavior.stalk;
        _pickTarget(sz);
        if (_state == _PetBehavior.pounce) _jumpV = 245.0;
        _stateTimer = 1.8 + _rng.nextDouble() * 1.2;
      }
    } else if (r < 66) {
      _state = pet.isDog ? _PetBehavior.play : _PetBehavior.groom;
      _stateTimer = 2.6;
      if (_state == _PetBehavior.play) _jumpV = 220.0;
    } else if (r < 76) {
      _state = _PetBehavior.stretch;
      _stateTimer = 2.4;
      if (_rng.nextInt(3) == 0) {
        _bubble = pet.isDog ? 'Esneyip açıldım! ✨' : 'Mırrr... Güzel gerindim ✨';
        _bubbleTimer = 2.4;
      }
    } else if (r < 84) {
      _sendToStation(_PetStation.food, sz);
    } else if (r < 92) {
      _sendToStation(_PetStation.water, sz);
    } else {
      _sendToStation(_PetStation.bed, sz);
    }
  }

  void _handleSingleTap() {
    final lines = widget.pet.tapLines;
    final sz = MediaQuery.of(context).size;
    setState(() {
      _bubble = lines[_rng.nextInt(lines.length)];
      _bubbleTimer = 3.6;
      _showHeart = true;
      _pendingStation = _PetStation.none;
      _spawnBurst(widget.pet.isDog ? ['❤️', '✨'] : ['💕', '🐾'], Offset(_x, _y - 14), count: 3);
      if (!widget.pet.isDog && _rng.nextInt(3) == 0) {
        _state = _PetBehavior.flee;
        _stateTimer = widget.pet == PetAssistantId.yavru ? 1.8 : 1.5;
        _pickTarget(sz, farFromCurrent: true);
        _jumpV = widget.pet == PetAssistantId.yavru ? 270.0 : 190.0;
      } else if (widget.pet == PetAssistantId.tekir && _rng.nextBool()) {
        _state = _PetBehavior.stretch;
        _stateTimer = 2.4;
      } else {
        _state = _PetBehavior.play;
        _stateTimer = 2.0;
        _jumpV = widget.pet.isDog ? 250.0 : 285.0;
      }
    });
  }

  Widget _buildStationTile({
    required String icon,
    required String label,
    required double fill,
    required Color barColor,
    String? badge,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 44,
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
            decoration: BoxDecoration(
              color: widget.accentColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(icon, style: const TextStyle(fontSize: 15)),
                const SizedBox(height: 2),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: SizedBox(
                    width: 34,
                    height: 4,
                    child: LinearProgressIndicator(
                      value: fill.clamp(0.0, 1.0),
                      backgroundColor: Colors.grey.withValues(alpha: 0.25),
                      valueColor: AlwaysStoppedAnimation<Color>(barColor),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: widget.textColor.withValues(alpha: 0.75)),
                ),
              ],
            ),
          ),
          if (badge != null)
            Positioned(
              right: -3,
              top: -3,
              child: Container(
                width: 13,
                height: 13,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: badge == 'z' ? Colors.purple : Colors.red,
                  shape: BoxShape.circle,
                ),
                child: Text(badge, style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w900)),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return const SizedBox.shrink();
    final sz = MediaQuery.of(context).size;

    final spd = math.sqrt(_vx * _vx + _vy * _vy);
    final breath = math.sin(_simTime * (_state == _PetBehavior.sleep ? 1.8 : 3.2));
    final dirSign = _facingRight ? 1.0 : -1.0;

    double scaleX = 1.0 - breath * 0.015;
    double scaleY = 1.0 + breath * 0.025;
    double bob = 0;
    double angle = 0;

    switch (_state) {
      case _PetBehavior.walk:
        scaleX = 1.0 + math.cos(_stridePhase * 2.0) * 0.035;
        scaleY = 1.0 - math.cos(_stridePhase * 2.0) * 0.04;
        bob = -math.sin(_stridePhase).abs() * math.min(6.0, spd * 0.045);
        final lean = math.min(0.12, spd * 0.0007) * dirSign;
        final rioWag = widget.pet == PetAssistantId.rio ? math.sin(_simTime * 14.0) * 0.08 : 0.0;
        angle = lean + math.sin(_stridePhase * 2.0) * 0.06 + rioWag;
        break;
      case _PetBehavior.stalk:
        scaleX = 1.10;
        scaleY = 0.86;
        bob = -math.sin(_stridePhase * 0.7).abs() * 1.8;
        angle = 0.10 * dirSign + math.sin(_simTime * 12.0) * 0.03;
        break;
      case _PetBehavior.stretch:
        scaleX = 1.20 + math.sin(_simTime * 2.2) * 0.05;
        scaleY = 0.82 - math.sin(_simTime * 2.2) * 0.04;
        angle = -0.13 * dirSign * math.sin(_simTime * 2.2);
        break;
      case _PetBehavior.flee:
      case _PetBehavior.pounce:
        scaleX = _jumpH > 4 ? 0.90 : 1.08;
        scaleY = _jumpH > 4 ? 1.13 : 0.92;
        angle = 0.18 * dirSign + math.sin(_simTime * 18.0) * 0.08;
        break;
      case _PetBehavior.play:
        scaleX = _jumpH > 4 ? 0.90 : 1.08;
        scaleY = _jumpH > 4 ? 1.13 : 0.92;
        angle = math.sin(_simTime * 15.0) * 0.16;
        break;
      case _PetBehavior.sniff:
        angle = 0.24 * dirSign + math.sin(_simTime * 10.5) * 0.05;
        break;
      case _PetBehavior.eat:
        scaleX = 1.04 + math.sin(_simTime * 8.5).abs() * 0.04;
        scaleY = 0.92 + math.sin(_simTime * 8.5) * 0.05;
        bob = math.sin(_simTime * 8.5) * 3.2 + 3.0;
        angle = 0.24 * dirSign + math.sin(_simTime * 8.5) * 0.09;
        break;
      case _PetBehavior.drink:
        scaleX = 1.03 + math.sin(_simTime * 11.5).abs() * 0.03;
        scaleY = 0.93 + math.sin(_simTime * 11.5) * 0.04;
        bob = math.sin(_simTime * 11.5) * 2.4 + 3.5;
        angle = 0.26 * dirSign + math.sin(_simTime * 11.5) * 0.07;
        break;
      case _PetBehavior.groom:
        scaleX = 0.96 + math.sin(_simTime * 6.5) * 0.04;
        scaleY = 0.95 + math.cos(_simTime * 6.5) * 0.035;
        bob = math.sin(_simTime * 6.5) * 1.5 + 1.5;
        angle = math.sin(_simTime * 6.5) * 0.18;
        break;
      case _PetBehavior.sleep:
        scaleX = 1.12 + breath * 0.035;
        scaleY = 0.80 - breath * 0.04;
        bob = 6.0;
        break;
      case _PetBehavior.poop:
        scaleX = 1.08 + math.sin(_simTime * 16.0) * 0.025;
        scaleY = 0.86 - math.sin(_simTime * 16.0).abs() * 0.025;
        bob = 5.5;
        angle = -0.10 * dirSign + math.sin(_simTime * 20.0) * 0.04;
        break;
      case _PetBehavior.idle:
        angle = widget.pet == PetAssistantId.rio ? math.sin(_simTime * 11.0) * 0.07 : math.sin(_simTime * 2.5) * 0.02;
        break;
    }

    final shadowW = (_state == _PetBehavior.sleep || _state == _PetBehavior.stretch)
        ? 54.0
        : (_state == _PetBehavior.poop ? 48.0 : 44.0 * math.max(0.45, 1.0 - _jumpH / 75.0));
    final shadowAlpha = math.max(0.08, 0.24 - _jumpH * 0.003);

    return Stack(
      children: [
        // 1) Pati izleri
        for (final p in _paws)
          Positioned(
            left: p.x - 6,
            top: p.y - 6,
            child: IgnorePointer(
              child: Opacity(
                opacity: (p.life * 0.42).clamp(0.0, 1.0),
                child: Transform.rotate(
                  angle: p.angle,
                  child: const Text('🐾', style: TextStyle(fontSize: 10)),
                ),
              ),
            ),
          ),

        // 2) Mini Yuva (Pati Köşesi) — Mevcut uygulama tasarımına dokunmaz
        Positioned(
          left: 10,
          bottom: 84,
          child: !_cornerExpanded
              ? GestureDetector(
                  onTap: () => setState(() => _cornerExpanded = true),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: widget.cardColor.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: widget.accentColor.withValues(alpha: 0.55), width: 1.2),
                          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 5, offset: Offset(0, 2))],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('🏠', style: TextStyle(fontSize: 13)),
                            const SizedBox(width: 4),
                            Text('Yuva', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: widget.textColor)),
                          ],
                        ),
                      ),
                      if (_needsAttention)
                        Positioned(
                          right: -2,
                          top: -2,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(color: Colors.orange, shape: BoxShape.circle),
                          ),
                        ),
                    ],
                  ),
                )
              : Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                  decoration: BoxDecoration(
                    color: widget.cardColor.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: widget.accentColor.withValues(alpha: 0.45), width: 1.2),
                    boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 7, offset: Offset(0, 3))],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildStationTile(
                        icon: '🥣',
                        label: 'Mama',
                        fill: _foodBowl / 100.0,
                        barColor: _foodBowl > 35 ? const Color(0xFFD98429) : Colors.red,
                        badge: _foodBowl < 20 ? '!' : null,
                        onTap: () => _refillFood(sz),
                      ),
                      const SizedBox(width: 6),
                      _buildStationTile(
                        icon: '💧',
                        label: 'Su',
                        fill: _waterBowl / 100.0,
                        barColor: _waterBowl > 35 ? const Color(0xFF2994EB) : Colors.red,
                        badge: _waterBowl < 20 ? '!' : null,
                        onTap: () => _refillWater(sz),
                      ),
                      const SizedBox(width: 6),
                      _buildStationTile(
                        icon: '🛏️',
                        label: 'Uyku',
                        fill: _energy / 100.0,
                        barColor: Colors.purple,
                        badge: _state == _PetBehavior.sleep ? 'z' : null,
                        onTap: () => _callToBed(sz),
                      ),
                      const SizedBox(width: 6),
                      _buildStationTile(
                        icon: _padHasPoop ? '💩' : (widget.pet.isDog ? '🌿' : '🪣'),
                        label: _padHasPoop ? 'Temizle' : 'Bakım',
                        fill: _hygiene / 100.0,
                        barColor: _padHasPoop ? Colors.orange : Colors.green,
                        badge: _padHasPoop ? '!' : null,
                        onTap: () => _handlePadTap(sz),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: () => setState(() => _cornerExpanded = false),
                        child: SizedBox(
                          width: 18,
                          height: 44,
                          child: Icon(Icons.chevron_left, size: 16, color: widget.textColor.withValues(alpha: 0.55)),
                        ),
                      ),
                    ],
                  ),
                ),
        ),

        // 3) Hayvan Asistanı
        Positioned(
          left: _x - 44,
          top: _y - 54,
          child: GestureDetector(
            onTap: _handleSingleTap,
            onDoubleTap: widget.onOpenChat,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_bubble != null)
                  Container(
                    constraints: const BoxConstraints(maxWidth: 192),
                    margin: const EdgeInsets.only(bottom: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: widget.cardColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: widget.accentColor, width: 1.4),
                      boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))],
                    ),
                    child: Text(
                      _bubble!,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: widget.textColor),
                    ),
                  ),
                Stack(
                  alignment: Alignment.bottomCenter,
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: shadowW,
                      height: 10,
                      margin: const EdgeInsets.only(bottom: 1),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: shadowAlpha),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_state == _PetBehavior.eat && !_cornerExpanded)
                          const Padding(padding: EdgeInsets.only(top: 14), child: Text('🥣', style: TextStyle(fontSize: 17))),
                        if (_state == _PetBehavior.drink && !_cornerExpanded)
                          const Padding(padding: EdgeInsets.only(top: 14), child: Text('💧', style: TextStyle(fontSize: 17))),
                        Transform.translate(
                          offset: Offset(0, -_jumpH + bob),
                          child: Transform.rotate(
                            alignment: Alignment.bottomCenter,
                            angle: angle,
                            child: Transform(
                              alignment: Alignment.bottomCenter,
                              transform: Matrix4.identity()..scale((_facingRight ? 1.0 : -1.0) * scaleX, scaleY, 1.0),
                              child: Image.asset(
                                widget.pet.assetPath,
                                width: 66,
                                height: 66,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Text(widget.pet.isDog ? '🐕' : '🐱', style: const TextStyle(fontSize: 44)),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_showHeart)
                      Positioned(
                        right: -4,
                        top: -12 - _jumpH * 0.4,
                        child: Text(widget.pet.isDog ? '❤️' : '💕', style: const TextStyle(fontSize: 15)),
                      )
                    else if (_state == _PetBehavior.sleep)
                      Positioned(right: -4, top: -8 + math.sin(_simTime * 2.0) * 3.0, child: const Text('💤', style: TextStyle(fontSize: 13)))
                    else if (_state == _PetBehavior.groom)
                      const Positioned(right: -2, top: -6, child: Text('👅', style: TextStyle(fontSize: 12)))
                    else if (_state == _PetBehavior.sniff)
                      const Positioned(right: -4, top: 6, child: Text('👃', style: TextStyle(fontSize: 11))),
                  ],
                ),
              ],
            ),
          ),
        ),

        // 4) Canlı İhtiyaç Partikülleri
        for (final pt in _particles)
          Positioned(
            left: pt.x - 8,
            top: pt.y - 8,
            child: IgnorePointer(
              child: Opacity(
                opacity: (pt.life * 1.3).clamp(0.0, 1.0),
                child: Text(pt.emoji, style: TextStyle(fontSize: pt.size)),
              ),
            ),
          ),
      ],
    );
  }
}

// ============================================================================
// MADDE 12 & 13: ASİSTAN SORU-CEVAP MODAL EKRANI
// ============================================================================
class PetAssistantChatSheet extends StatefulWidget {
  final PetAssistantId pet;
  final String userName;
  final Color bgColor;
  final Color cardColor;
  final Color softColor;
  final Color textColor;
  final Color headingColor;
  final Color accentColor;
  final String Function(String query) onAsk;

  const PetAssistantChatSheet({
    super.key,
    required this.pet,
    required this.userName,
    required this.bgColor,
    required this.cardColor,
    required this.softColor,
    required this.textColor,
    required this.headingColor,
    required this.accentColor,
    required this.onAsk,
  });

  @override
  State<PetAssistantChatSheet> createState() => _PetAssistantChatSheetState();
}

class _PetAssistantChatSheetState extends State<PetAssistantChatSheet> {
  final _ctrl = TextEditingController();
  final List<({bool isUser, String text})> _msgs = [];

  @override
  void initState() {
    super.initState();
    _msgs.add((
      isUser: false,
      text: 'Merhaba ${widget.userName}! Ben ${widget.pet.displayName}. Günlük, haftalık veya aylık çalışma günlerini hemen çıkarabilirim. Aşağıdaki tuşlara bas veya sor!',
    ));
  }

  void _send(String q) {
    final clean = q.trim();
    if (clean.isEmpty) return;
    setState(() {
      _msgs.add((isUser: true, text: clean));
      _msgs.add((isUser: false, text: widget.onAsk(clean)));
    });
    _ctrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        height: MediaQuery.of(context).size.height * 0.78,
        color: widget.bgColor,
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 8, 6),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: widget.softColor,
                    child: Image.asset(widget.pet.assetPath, width: 38, height: 38, fit: BoxFit.contain),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${widget.pet.displayName} — Vardiya Asistanı',
                            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: widget.headingColor)),
                        Text(widget.pet.subtitle, style: TextStyle(fontSize: 11.5, color: widget.textColor.withValues(alpha: 0.7))),
                      ],
                    ),
                  ),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
            ),
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _chip('Günlük', 'Bugün vardiyam ne?'),
                  _chip('Haftalık', 'Bu hafta çalışma günlerim'),
                  _chip('Aylık', 'Bu ay kaç gün çalışıyorum?'),
                  _chip('Yarın', 'Yarın vardiyam ne?'),
                  _chip('İzinler', 'Bu ay kaç izin günüm var?'),
                  _chip('İcapçı', 'İcapçı hekim kim?'),
                  _chip('Güncelle', 'E-tabloyu güncelle'),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _msgs.length,
                itemBuilder: (_, i) {
                  final m = _msgs[i];
                  return Align(
                    alignment: m.isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(11),
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                      decoration: BoxDecoration(
                        color: m.isUser ? widget.accentColor : widget.cardColor,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        m.text,
                        style: TextStyle(fontSize: 13.5, color: m.isUser ? Colors.white : widget.textColor),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      onSubmitted: _send,
                      decoration: InputDecoration(
                        hintText: 'Asistana soru sor...',
                        filled: true,
                        fillColor: widget.cardColor,
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => _send(_ctrl.text),
                    style: FilledButton.styleFrom(backgroundColor: widget.accentColor, foregroundColor: Colors.white),
                    child: const Icon(Icons.send, size: 18),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, String q) => Padding(
        padding: const EdgeInsets.only(right: 6),
        child: ActionChip(
          label: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: widget.headingColor)),
          backgroundColor: widget.accentColor.withValues(alpha: 0.16),
          onPressed: () => _send(q),
        ),
      );
}
