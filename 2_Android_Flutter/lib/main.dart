import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'pet_assistant.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  runApp(const BakimeviVardiyaApp());
}

// ============================================================================
// DATA MODELS
// ============================================================================
class DateEntry {
  final String date;
  final String dayName;
  const DateEntry({required this.date, required this.dayName});
  Map<String, dynamic> toJson() => {'date': date, 'dayName': dayName};
  factory DateEntry.fromJson(Map<String, dynamic> j) =>
      DateEntry(date: j['date'] ?? '', dayName: j['dayName'] ?? '');
}

class StaffMember {
  final String name;
  final String role;
  final Map<String, String> shifts;
  const StaffMember({required this.name, required this.role, required this.shifts});
  Map<String, dynamic> toJson() => {'name': name, 'role': role, 'shifts': shifts};
  factory StaffMember.fromJson(Map<String, dynamic> j) {
    final raw = (j['shifts'] as Map<String, dynamic>? ?? {});
    return StaffMember(
      name: j['name'] ?? '',
      role: j['role'] ?? '',
      shifts: raw.map((k, v) => MapEntry(k, v.toString())),
    );
  }
}

class SheetData {
  final String title;
  final List<DateEntry> dates;
  final List<StaffMember> staff;
  final Map<String, String> icapci;
  const SheetData({required this.title, required this.dates, required this.staff, required this.icapci});
  Map<String, dynamic> toJson() => {
        'title': title,
        'dates': dates.map((e) => e.toJson()).toList(),
        'staff': staff.map((e) => e.toJson()).toList(),
        'icapci': icapci,
      };
  factory SheetData.fromJson(Map<String, dynamic> j) => SheetData(
        title: j['title'] ?? '',
        dates: (j['dates'] as List<dynamic>? ?? []).map((e) => DateEntry.fromJson(e)).toList(),
        staff: (j['staff'] as List<dynamic>? ?? []).map((e) => StaffMember.fromJson(e)).toList(),
        icapci: (j['icapci'] as Map<String, dynamic>? ?? {}).map((k, v) => MapEntry(k, v.toString())),
      );
}

enum ShiftCategory { day, night, leave, report, field, empty }

class ShiftInfo {
  final ShiftCategory category;
  final String label;
  final String short;
  final String line1;
  final String line2;
  final double hours;
  final int? startMinutes;
  final int? endMinutes;
  final bool crossesMidnight;
  const ShiftInfo({
    required this.category,
    required this.label,
    required this.short,
    required this.line1,
    required this.line2,
    required this.hours,
    this.startMinutes,
    this.endMinutes,
    this.crossesMidnight = false,
  });
}

class LiveShiftStatus {
  final String badge;
  final String headline;
  final String detail;
  final bool isActiveNow;
  final ShiftCategory category;
  const LiveShiftStatus({
    required this.badge,
    required this.headline,
    required this.detail,
    required this.isActiveNow,
    required this.category,
  });
}

enum SyncHealthState { upToDate, updateAvailable, failed }

enum ExcelDayShiftFilter { all, working, day, night, off }

enum ShareRangePreset { week, month, custom }

class CustomAlarm {
  final String id;
  int hour;
  int minute;
  String label;
  bool enabled;
  final bool isAppManaged;

  CustomAlarm({
    required this.id,
    required this.hour,
    required this.minute,
    required this.label,
    required this.enabled,
    this.isAppManaged = true,
  });

  String get formatted => '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {
        'id': id,
        'hour': hour,
        'minute': minute,
        'label': label,
        'enabled': enabled,
        'isAppManaged': isAppManaged,
      };

  factory CustomAlarm.fromJson(Map<String, dynamic> j) => CustomAlarm(
        id: j['id'] ?? '',
        hour: j['hour'] ?? 7,
        minute: j['minute'] ?? 0,
        label: j['label'] ?? 'Vardiya Alarmı',
        enabled: j['enabled'] ?? true,
        isAppManaged: j['isAppManaged'] ?? true,
      );
}

class ShareDayItem {
  final String date;
  final String dayName;
  final ShiftInfo info;
  final String? holidayName;
  final bool isWeekend;
  const ShareDayItem({
    required this.date,
    required this.dayName,
    required this.info,
    this.holidayName,
    required this.isWeekend,
  });
}

// ============================================================================
// 7 TEMA × 2 MOD (AYDINLIK / KOYU) = 14 GÖRÜNÜM (Eskişehirspor dahil)
// ============================================================================
enum AppThemeMode { light, dark }

enum AppThemeCategory { contrast, calm, vibrant }

enum AppThemePalette { pastel, neon, orman, deniz, gunbatimi, tropikal, eskisehirspor }

class ResolvedTheme {
  final AppThemePalette palette;
  final AppThemeMode mode;
  final Color bg;
  final Color card;
  final Color soft;
  final Color text;
  final Color muted;
  final Color accent;
  final Color secondaryAccent;
  final Color heading;

  const ResolvedTheme({
    required this.palette,
    required this.mode,
    required this.bg,
    required this.card,
    required this.soft,
    required this.text,
    required this.muted,
    required this.accent,
    required this.secondaryAccent,
    required this.heading,
  });

  bool get isDark => mode == AppThemeMode.dark;
  bool get isNeon => palette == AppThemePalette.neon;

  Color get cardBorder => isNeon
      ? accent.withValues(alpha: isDark ? 0.65 : 0.45)
      : muted.withValues(alpha: isDark ? 0.22 : 0.14);

  // Aktif Hafta belirgin renk ayrımları (Çalışma ≠ İzin/Tatil ≠ Bugün)
  Color get workDayBg => isDark ? const Color(0xFF1C3B57) : const Color(0xFFDBEAFE);
  Color get workDayFg => isDark ? const Color(0xFF93C5FD) : const Color(0xFF1E40AF);
  Color get nightWorkBg => isDark ? const Color(0xFF2E235C) : const Color(0xFFE0E7FF);
  Color get nightWorkFg => isDark ? const Color(0xFFC7D2FE) : const Color(0xFF3730A3);
  Color get leaveDayBg => isDark ? const Color(0xFF163D2E) : const Color(0xFFD1FAE5);
  Color get leaveDayFg => isDark ? const Color(0xFF6EE7B7) : const Color(0xFF065F46);
  Color get holidayDayBg => isDark ? const Color(0xFF4C1D24) : const Color(0xFFFFE4E6);
  Color get holidayDayFg => isDark ? const Color(0xFFFDA4AF) : const Color(0xFFBE123C);

  Color get todayBg => isNeon
      ? (isDark ? const Color(0xFF4A1152) : const Color(0xFFFCE7F3))
      : (isDark ? const Color(0xFF59380C) : const Color(0xFFFEF08A));
  Color get todayFg => isNeon
      ? (isDark ? const Color(0xFFFF6BF8) : const Color(0xFF9D174D))
      : (isDark ? const Color(0xFFFDE047) : const Color(0xFF854D0E));
  Color get todayBorder => isNeon
      ? secondaryAccent
      : (isDark ? const Color(0xFFFACC15) : const Color(0xFFCA8A04));

  (Color bg, Color fg) pillColors(ShiftCategory cat) {
    if (isDark) {
      switch (cat) {
        case ShiftCategory.day:
          return (const Color(0xFF78350F).withValues(alpha: 0.72), const Color(0xFFFDE68A));
        case ShiftCategory.night:
          return (const Color(0xFF312E81).withValues(alpha: 0.80), const Color(0xFFE0E7FF));
        case ShiftCategory.leave:
          return (const Color(0xFF065F46).withValues(alpha: 0.70), const Color(0xFF6EE7B7));
        case ShiftCategory.report:
          return (const Color(0xFF881337).withValues(alpha: 0.75), const Color(0xFFFDA4AF));
        case ShiftCategory.field:
          return (const Color(0xFF155E75).withValues(alpha: 0.75), const Color(0xFF67E8F9));
        case ShiftCategory.empty:
          return (Colors.grey.withValues(alpha: 0.22), muted);
      }
    } else {
      switch (cat) {
        case ShiftCategory.day:
          return (const Color(0xFFFEF3C7), const Color(0xFF92400E));
        case ShiftCategory.night:
          return (const Color(0xFFE0E7FF), const Color(0xFF3730A3));
        case ShiftCategory.leave:
          return (const Color(0xFFD1FAE5), const Color(0xFF065F46));
        case ShiftCategory.report:
          return (const Color(0xFFFFE4E6), const Color(0xFFBE123C));
        case ShiftCategory.field:
          return (const Color(0xFFCFFAFE), const Color(0xFF155E75));
        case ShiftCategory.empty:
          return (const Color(0xFFE2E8F0), const Color(0xFF64748B));
      }
    }
  }

  static String paletteName(AppThemePalette p) {
    switch (p) {
      case AppThemePalette.pastel:
        return 'Pastel';
      case AppThemePalette.neon:
        return 'Neon';
      case AppThemePalette.orman:
        return 'Orman';
      case AppThemePalette.deniz:
        return 'Deniz';
      case AppThemePalette.gunbatimi:
        return 'Gün Batımı';
      case AppThemePalette.tropikal:
        return 'Tropikal';
      case AppThemePalette.eskisehirspor:
        return 'Eskişehirspor';
    }
  }

  static String paletteSubtitle(AppThemePalette p) {
    switch (p) {
      case AppThemePalette.pastel:
        return 'Lavanta & şeftali';
      case AppThemePalette.neon:
        return 'Elektrik neon';
      case AppThemePalette.orman:
        return 'Adaçayı & okaliptüs';
      case AppThemePalette.deniz:
        return 'Sahil mavisi';
      case AppThemePalette.gunbatimi:
        return 'Mercan & turuncu';
      case AppThemePalette.tropikal:
        return 'Turkuaz & fuşya';
      case AppThemePalette.eskisehirspor:
        return 'Kırmızı & Siyah Es-Es';
    }
  }

  static AppThemeCategory paletteCategory(AppThemePalette p) {
    switch (p) {
      case AppThemePalette.pastel:
      case AppThemePalette.neon:
        return AppThemeCategory.contrast;
      case AppThemePalette.orman:
      case AppThemePalette.deniz:
        return AppThemeCategory.calm;
      case AppThemePalette.gunbatimi:
      case AppThemePalette.tropikal:
      case AppThemePalette.eskisehirspor:
        return AppThemeCategory.vibrant;
    }
  }

  static String categoryTitle(AppThemeCategory c) {
    switch (c) {
      case AppThemeCategory.contrast:
        return 'Zıt Temalar (Pastel & Neon)';
      case AppThemeCategory.calm:
        return 'Sakin & Huzurlu Temalar';
      case AppThemeCategory.vibrant:
        return 'Canlı & Enerjik Temalar';
    }
  }

  static ResolvedTheme resolve(AppThemePalette p, AppThemeMode m) {
    final d = m == AppThemeMode.dark;
    final txt = d ? const Color(0xFFF5F7FA) : const Color(0xFF18202C);
    switch (p) {
      case AppThemePalette.pastel:
        return ResolvedTheme(
          palette: p, mode: m, text: txt,
          bg: d ? const Color(0xFF1E1929) : const Color(0xFFFBF6FA),
          card: d ? const Color(0xFF2A2338) : const Color(0xFFFFFFFF),
          soft: d ? const Color(0xFF362D47) : const Color(0xFFF3EBF6),
          muted: d ? const Color(0xFFBFAFD0) : const Color(0xFF6E5D7A),
          accent: d ? const Color(0xFFD5A6F5) : const Color(0xFFB37BD6),
          secondaryAccent: d ? const Color(0xFFFFB5A7) : const Color(0xFFF29E8E),
          heading: d ? const Color(0xFFE3C0FA) : const Color(0xFF8A4FB3),
        );
      case AppThemePalette.neon:
        return ResolvedTheme(
          palette: p, mode: m, text: txt,
          bg: d ? const Color(0xFF070812) : const Color(0xFFF2F7FF),
          card: d ? const Color(0xFF101326) : const Color(0xFFFFFFFF),
          soft: d ? const Color(0xFF181D38) : const Color(0xFFE6F0FF),
          muted: d ? const Color(0xFF8FA4D6) : const Color(0xFF3F5175),
          accent: d ? const Color(0xFF00F5FF) : const Color(0xFF00A8E8),
          secondaryAccent: d ? const Color(0xFFFF2CF7) : const Color(0xFFD900FF),
          heading: d ? const Color(0xFF3BF7FF) : const Color(0xFF0077CC),
        );
      case AppThemePalette.orman:
        return ResolvedTheme(
          palette: p, mode: m, text: txt,
          bg: d ? const Color(0xFF0E1A16) : const Color(0xFFF2F7F4),
          card: d ? const Color(0xFF162620) : const Color(0xFFFFFFFF),
          soft: d ? const Color(0xFF1F342C) : const Color(0xFFE7F1EB),
          muted: d ? const Color(0xFF9AB8A8) : const Color(0xFF4F665B),
          accent: d ? const Color(0xFF52C28F) : const Color(0xFF2E7D5B),
          secondaryAccent: d ? const Color(0xFF87CBB9) : const Color(0xFF639A88),
          heading: d ? const Color(0xFF74DBA9) : const Color(0xFF216346),
        );
      case AppThemePalette.deniz:
        return ResolvedTheme(
          palette: p, mode: m, text: txt,
          bg: d ? const Color(0xFF0A1724) : const Color(0xFFF0F6FA),
          card: d ? const Color(0xFF122436) : const Color(0xFFFFFFFF),
          soft: d ? const Color(0xFF1A3147) : const Color(0xFFE4EFF7),
          muted: d ? const Color(0xFF93B3CC) : const Color(0xFF4A6278),
          accent: d ? const Color(0xFF58B4E8) : const Color(0xFF256D9B),
          secondaryAccent: d ? const Color(0xFF7AC7E8) : const Color(0xFF4E93B8),
          heading: d ? const Color(0xFF7BC8F5) : const Color(0xFF1B547A),
        );
      case AppThemePalette.gunbatimi:
        return ResolvedTheme(
          palette: p, mode: m, text: txt,
          bg: d ? const Color(0xFF1F120E) : const Color(0xFFFFF6F0),
          card: d ? const Color(0xFF2C1A14) : const Color(0xFFFFFFFF),
          soft: d ? const Color(0xFF3B241C) : const Color(0xFFFDECE2),
          muted: d ? const Color(0xFFD4AB98) : const Color(0xFF7A5545),
          accent: d ? const Color(0xFFFF7F50) : const Color(0xFFE85D2A),
          secondaryAccent: d ? const Color(0xFFFBBF24) : const Color(0xFFF59E0B),
          heading: d ? const Color(0xFFFF9B73) : const Color(0xFFC84418),
        );
      case AppThemePalette.tropikal:
        return ResolvedTheme(
          palette: p, mode: m, text: txt,
          bg: d ? const Color(0xFF091C1F) : const Color(0xFFF0FDFC),
          card: d ? const Color(0xFF112A2E) : const Color(0xFFFFFFFF),
          soft: d ? const Color(0xFF193B40) : const Color(0xFFE1F9F7),
          muted: d ? const Color(0xFF8EC8CC) : const Color(0xFF3E686B),
          accent: d ? const Color(0xFF2EC4B6) : const Color(0xFF00A896),
          secondaryAccent: d ? const Color(0xFFFF4D97) : const Color(0xFFE11D74),
          heading: d ? const Color(0xFF5CEAD8) : const Color(0xFF008274),
        );
      case AppThemePalette.eskisehirspor:
        return ResolvedTheme(
          palette: p, mode: m, text: txt,
          bg: d ? const Color(0xFF0B0B0D) : const Color(0xFFFFF5F5),
          card: d ? const Color(0xFF17171B) : const Color(0xFFFFFFFF),
          soft: d ? const Color(0xFF251417) : const Color(0xFFFDE8E8),
          muted: d ? const Color(0xFFB8B8C2) : const Color(0xFF52525B),
          accent: d ? const Color(0xFFEF233C) : const Color(0xFFD90429),
          secondaryAccent: d ? const Color(0xFFFF4D6D) : const Color(0xFF111111),
          heading: d ? const Color(0xFFFF5C77) : const Color(0xFFB80422),
        );
    }
  }
}

// ============================================================================
// SHIFT CLASSIFIER & TURKISH HOLIDAYS
// ============================================================================
class ShiftClassifier {
  static const Map<String, String> fixedHolidays = {
    '01-01': 'Yılbaşı (Resmi Tatil)',
    '04-23': '23 Nisan Ulusal Egemenlik ve Çocuk Bayramı',
    '05-01': '1 Mayıs Emek ve Dayanışma Günü',
    '05-19': '19 Mayıs Atatürk\'ü Anma, Gençlik ve Spor Bayramı',
    '07-15': '15 Temmuz Demokrasi ve Millî Birlik Günü',
    '08-30': '30 Ağustos Zafer Bayramı',
    '10-28': 'Cumhuriyet Bayramı Arifesi (Yarım Gün)',
    '10-29': '29 Ekim Cumhuriyet Bayramı',
  };

  static const Map<String, String> datedHolidays = {
    '2026-03-19': 'Ramazan Bayramı Arifesi (Yarım Gün)',
    '2026-03-20': 'Ramazan Bayramı 1. Gün',
    '2026-03-21': 'Ramazan Bayramı 2. Gün',
    '2026-03-22': 'Ramazan Bayramı 3. Gün',
    '2026-05-26': 'Kurban Bayramı Arifesi (Yarım Gün)',
    '2026-05-27': 'Kurban Bayramı 1. Gün',
    '2026-05-28': 'Kurban Bayramı 2. Gün',
    '2026-05-29': 'Kurban Bayramı 3. Gün',
    '2026-05-30': 'Kurban Bayramı 4. Gün',
    '2027-03-08': 'Ramazan Bayramı Arifesi (Yarım Gün)',
    '2027-03-09': 'Ramazan Bayramı 1. Gün',
    '2027-03-10': 'Ramazan Bayramı 2. Gün',
    '2027-03-11': 'Ramazan Bayramı 3. Gün',
    '2027-05-15': 'Kurban Bayramı Arifesi (Yarım Gün)',
    '2027-05-16': 'Kurban Bayramı 1. Gün',
    '2027-05-17': 'Kurban Bayramı 2. Gün',
    '2027-05-18': 'Kurban Bayramı 3. Gün',
    '2027-05-19': '19 Mayıs & Kurban Bayramı 4. Gün',
  };

  static ShiftInfo classify(String? raw) {
    final trimmed = (raw ?? '').trim();
    final code = trimmed.toUpperCase();
    if (code.isEmpty) {
      return const ShiftInfo(category: ShiftCategory.empty, label: 'Kayıt Yok', short: '—', line1: '—', line2: '', hours: 0);
    }
    if (code == 'H.İ' || code == 'H.I') {
      return const ShiftInfo(category: ShiftCategory.leave, label: 'Haftalık İzin', short: 'H.İ', line1: 'H.İ', line2: 'İzin', hours: 0);
    }
    if (code == 'Y.İ' || code == 'Y.I') {
      return const ShiftInfo(category: ShiftCategory.leave, label: 'Yıllık İzin', short: 'Y.İ', line1: 'Y.İ', line2: 'İzin', hours: 0);
    }
    if (code == 'R' || code == 'R.') {
      return const ShiftInfo(category: ShiftCategory.report, label: 'İzinli / Yok', short: 'İzinli', line1: 'İzinli', line2: 'Yok', hours: 0);
    }
    if (code == 'R.T') {
      return const ShiftInfo(category: ShiftCategory.leave, label: 'Resmi Tatil', short: 'R.T', line1: 'R.T', line2: 'Tatil', hours: 0);
    }
    if (code == 'İ.İ' || code == 'I.I') {
      return const ShiftInfo(category: ShiftCategory.leave, label: 'İdari İzin', short: 'İ.İ', line1: 'İ.İ', line2: 'İzin', hours: 0);
    }
    if (code == 'M.İ' || code == 'M.I') {
      return const ShiftInfo(category: ShiftCategory.leave, label: 'Mazeret İzni', short: 'M.İ', line1: 'M.İ', line2: 'İzin', hours: 0);
    }

    final parts = code.replaceAll('-', '/').split('/');
    if (parts.length == 2) {
      final s = parts[0].split(':').map((e) => int.tryParse(e)).toList();
      final e = parts[1].split(':').map((x) => int.tryParse(x)).toList();
      if (s.length == 2 && e.length == 2 && s[0] != null && s[1] != null && e[0] != null && e[1] != null) {
        final sh = s[0]!, sm = s[1]!, eh = e[0]!, em = e[1]!;
        final sMin = sh * 60 + sm;
        final eMin = eh * 60 + em;
        final crosses = eMin <= sMin;
        var diff = (eh + em / 60.0) - (sh + sm / 60.0);
        if (diff <= 0) diff += 24.0;
        final l1 = '${sh.toString().padLeft(2, '0')}:${sm.toString().padLeft(2, '0')}';
        final l2 = '${eh.toString().padLeft(2, '0')}:${em.toString().padLeft(2, '0')}';
        final compact = '${sh.toString().padLeft(2, '0')}-${eh.toString().padLeft(2, '0')}';
        final isNight = sh >= 17 || sh < 6;
        return ShiftInfo(
          category: isNight ? ShiftCategory.night : ShiftCategory.day,
          label: '${isNight ? 'Gece ' : 'Gündüz '}$l1–$l2',
          short: compact,
          line1: l1,
          line2: l2,
          hours: diff,
          startMinutes: sMin,
          endMinutes: eMin,
          crossesMidnight: crosses,
        );
      }
    }
    final shortTxt = trimmed.length > 7 ? trimmed.substring(0, 7) : trimmed;
    return ShiftInfo(
      category: ShiftCategory.field,
      label: 'Saha: $trimmed',
      short: shortTxt,
      line1: shortTxt,
      line2: 'Saha',
      hours: 9,
      startMinutes: 480,
      endMinutes: 1020,
    );
  }

  static String formatDiff(int mins) {
    final safe = mins < 0 ? 0 : mins;
    final h = safe ~/ 60;
    final m = safe % 60;
    if (h > 0 && m > 0) return '$h sa $m dk';
    if (h > 0) return '$h saat';
    return '$m dk';
  }

  static LiveShiftStatus computeLiveStatus(DateTime now, Map<String, SheetData> sheets, String userName) {
    final todayIso = dateToIso(now);
    final yestIso = dateToIso(now.subtract(const Duration(days: 1)));
    final tomIso = dateToIso(now.add(const Duration(days: 1)));

    String? rawShift(String iso) {
      for (final sh in sheets.values) {
        if (sh.dates.any((d) => d.date == iso)) {
          for (final p in sh.staff) {
            if (p.name == userName) return p.shifts[iso];
          }
        }
      }
      return null;
    }

    final nowMin = now.hour * 60 + now.minute;
    final nowStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final yest = classify(rawShift(yestIso));
    final today = classify(rawShift(todayIso));
    final tom = classify(rawShift(tomIso));

    if (yest.crossesMidnight && yest.endMinutes != null && nowMin < yest.endMinutes!) {
      return LiveShiftStatus(
        badge: 'CANLI • $nowStr • AKTİF NÖBET',
        headline: '${yest.label} (Devam Ediyor)',
        detail: 'Bitişe ${formatDiff(yest.endMinutes! - nowMin)} kaldı • 08:00 sonrası: ${today.label}',
        isActiveNow: true,
        category: ShiftCategory.night,
      );
    }

    if (today.category == ShiftCategory.leave || today.category == ShiftCategory.report) {
      if (nowMin < 480) {
        return LiveShiftStatus(
          badge: 'CANLI • $nowStr • 08:00 DEVİR',
          headline: '${today.label} (08:00 sonrası)',
          detail: '08:00 geçişine ${formatDiff(480 - nowMin)} kaldı • Yarın: ${tom.label}',
          isActiveNow: false,
          category: today.category,
        );
      }
      return LiveShiftStatus(
        badge: 'CANLI • $nowStr • GÜNCEL DURUM',
        headline: '${today.label} (08:00 itibarıyla)',
        detail: 'Bugün aktif mesai yok • Yarın: ${tom.label}',
        isActiveNow: false,
        category: today.category,
      );
    }

    if (today.startMinutes != null && today.endMinutes != null) {
      final s = today.startMinutes!;
      final e = today.crossesMidnight ? today.endMinutes! + 1440 : today.endMinutes!;
      if (nowMin >= s && nowMin < e) {
        return LiveShiftStatus(
          badge: 'CANLI • $nowStr • AKTİF ÇALIŞMA',
          headline: '${today.label} (Şu An Mesai)',
          detail: 'Vardiya bitimine ${formatDiff(e - nowMin)} kaldı (${today.line2})',
          isActiveNow: true,
          category: today.category,
        );
      } else if (nowMin < s) {
        return LiveShiftStatus(
          badge: 'CANLI • $nowStr • SIRADAKİ',
          headline: '${today.label} (Bugün)',
          detail: 'Başlangıca ${formatDiff(s - nowMin)} kaldı (${today.line1})',
          isActiveNow: false,
          category: today.category,
        );
      } else {
        return LiveShiftStatus(
          badge: 'CANLI • $nowStr • TAMAMLANDI',
          headline: '${today.label} (Bitti)',
          detail: 'Bugünkü mesai tamamlandı • Yarın: ${tom.label}',
          isActiveNow: false,
          category: ShiftCategory.leave,
        );
      }
    }

    return LiveShiftStatus(
      badge: 'CANLI • $nowStr',
      headline: today.label,
      detail: 'Yarın: ${tom.label}',
      isActiveNow: false,
      category: today.category,
    );
  }

  static String? holidayName(String iso, SheetData? sheet) {
    if (datedHolidays.containsKey(iso)) return datedHolidays[iso];
    if (iso.length >= 10) {
      final mmdd = iso.substring(5, 10);
      if (fixedHolidays.containsKey(mmdd)) return fixedHolidays[mmdd];
    }
    if (sheet != null) {
      int rt = 0;
      for (final p in sheet.staff) {
        if ((p.shifts[iso] ?? '').trim().toUpperCase() == 'R.T') rt++;
        if (rt >= 2) return 'Resmi Tatil (R.T)';
      }
    }
    return null;
  }

  static bool isWeekend(DateEntry d) {
    final u = d.dayName.trim().toUpperCase();
    if (u.contains('CUMARTES') || u == 'PAZAR') return true;
    final dt = DateTime.tryParse(d.date);
    if (dt != null) return dt.weekday == DateTime.saturday || dt.weekday == DateTime.sunday;
    return false;
  }

  static String normalizeRoleGroup(String raw) {
    final r = raw.trim().toUpperCase();
    if (r.isEmpty) return 'DİĞER';
    if (r.contains('SORUMLU')) return 'BAKIMEVİ SORUMLUSU';
    if (r.contains('HEKİM') || r.contains('HEKIM')) return 'VETERİNER HEKİM';
    if (r.contains('TEKNİKER') || r.contains('TEKNIKER')) return 'VETERİNER TEKNİKERİ';
    if (r.contains('EKİP BAŞI') || r.contains('EKIP BASI')) return 'EKİP BAŞI';
    if (r.contains('GECE') && r.contains('TOPLAMA')) return 'GECE TOPLAMA';
    if (r.contains('GECE')) return 'GECE BAKIM';
    if (r.contains('BAKIM')) return 'BAKIM PERSONELİ';
    if (r.contains('TEMİZLİK') || r.contains('TEMIZLIK')) return 'TEMİZLİK';
    if (r.contains('SANTRAL')) return 'SANTRAL';
    if (r.contains('BÜRO') || r.contains('BURO')) return 'BÜRO PERSONELİ';
    return r;
  }

  static double roleBaseHue(String grp) {
    switch (grp) {
      case 'BAKIMEVİ SORUMLUSU':
        return 42;
      case 'VETERİNER HEKİM':
        return 212;
      case 'VETERİNER TEKNİKERİ':
        return 188;
      case 'EKİP BAŞI':
        return 162;
      case 'BAKIM PERSONELİ':
        return 132;
      case 'GECE BAKIM':
        return 256;
      case 'GECE TOPLAMA':
        return 22;
      case 'TEMİZLİK':
        return 336;
      case 'SANTRAL':
        return 288;
      case 'BÜRO PERSONELİ':
        return 198;
      default:
        return 86;
    }
  }

  static Color roleDotColor(String grp, bool isDark) =>
      HSLColor.fromAHSL(1, roleBaseHue(grp), isDark ? 0.65 : 0.72, isDark ? 0.65 : 0.45).toColor();

  static Color staffRowBgColor(String grp, int idx, int count, bool isDark) {
    final t = count <= 1 ? 0.5 : (idx / (count - 1)).clamp(0.0, 1.0);
    final hue = (roleBaseHue(grp) + (t - 0.5) * 24 + 360) % 360;
    return HSLColor.fromAHSL(1, hue, isDark ? 0.36 : 0.42, isDark ? (0.18 + t * 0.08) : (0.95 - t * 0.06)).toColor();
  }

  static Color staffRowAccentBar(String grp, int idx, int count, bool isDark) {
    final t = count <= 1 ? 0.5 : (idx / (count - 1)).clamp(0.0, 1.0);
    final hue = (roleBaseHue(grp) + (t - 0.5) * 24 + 360) % 360;
    return HSLColor.fromAHSL(1, hue, 0.74, isDark ? 0.65 : 0.42).toColor();
  }

  static String dateToIso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String todayIso() => dateToIso(DateTime.now());

  static String shortDay(String dn) {
    switch (dn.trim().toUpperCase()) {
      case 'PAZARTESİ':
        return 'Pzt';
      case 'SALI':
        return 'Sal';
      case 'ÇARŞAMBA':
        return 'Çar';
      case 'PERŞEMBE':
        return 'Per';
      case 'CUMA':
        return 'Cum';
      case 'CUMARTESİ':
        return 'Cmt';
      case 'PAZAR':
        return 'Paz';
      default:
        return dn.length >= 3 ? dn.substring(0, 3) : dn;
    }
  }

  static String shortDate(String iso) {
    const months = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];
    final p = iso.split('-');
    if (p.length != 3) return iso;
    final d = int.tryParse(p[2]);
    final m = int.tryParse(p[1]);
    if (d == null || m == null || m < 1 || m > 12) return iso;
    return '$d ${months[m - 1]}';
  }

  static String shortMonthTab(String key, SheetData? sheet) {
    const months = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];
    if (sheet != null && sheet.dates.isNotEmpty) {
      final p = sheet.dates.first.date.split('-');
      if (p.length == 3) {
        final m = int.tryParse(p[1]);
        if (m != null && m >= 1 && m <= 12) {
          return '${months[m - 1]} ${p[0].substring(2)}';
        }
      }
    }
    return key.replaceAll(' BAKIMEVİ', '');
  }

  static String formatTimestamp(int epochMs) {
    if (epochMs <= 0) return 'Henüz aktarılmadı';
    final d = DateTime.fromMillisecondsSinceEpoch(epochMs);
    const months = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];
    return '${d.day} ${months[d.month - 1]} ${d.year}, ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  static String formatMinutes(int total) {
    final m = ((total % 1440) + 1440) % 1440;
    return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  }
}

// ============================================================================
// APP ROOT & STATE
// ============================================================================
class BakimeviVardiyaApp extends StatefulWidget {
  const BakimeviVardiyaApp({super.key});
  @override
  State<BakimeviVardiyaApp> createState() => _BakimeviVardiyaAppState();
}

class _BakimeviVardiyaAppState extends State<BakimeviVardiyaApp> {
  final FlutterLocalNotificationsPlugin _notifs = FlutterLocalNotificationsPlugin();
  Map<String, SheetData> _sheets = {};
  List<String> _sheetOrder = [];
  String _activeSheetKey = '';
  String _selectedUser = '';
  String _calendarUser = '';
  String _selectedDate = ShiftClassifier.todayIso();
  int _weekStartIdx = 0;
  int _tabIndex = 0;

  // 6×2 Theme state
  AppThemePalette _themePalette = AppThemePalette.pastel;
  AppThemeMode _themeMode = AppThemeMode.light;

  // Sync & Kilitli Linkler (Madde 8)
  String _excelUrl = '';
  String _gasUrl = '';
  bool _urlsLocked = false;
  String _urlFeedback = '';
  late final TextEditingController _urlCtrl = TextEditingController(text: _excelUrl);
  late final TextEditingController _gasCtrl = TextEditingController(text: _gasUrl);
  String _syncInterval = '30m';
  SyncHealthState _syncHealth = SyncHealthState.updateAvailable;
  int _lastSyncMs = 0;
  String _lastSyncError = '';
  String _lastFingerprint = '';
  bool _isSyncing = false;

  // 2D Evcil Hayvan Asistanı (Madde 12 & 13)
  PetAssistantId _selectedPet = PetAssistantId.korsan;
  String _selectedLogo = 'pastel';
  String _calendarTheme = 'guard_dogs';
  static const List<Map<String, String>> _appLogos = [
    {'id': 'pastel', 'name': 'Pastel Çiçekli', 'asset': 'assets/logos/logo_pastel.png'},
    {'id': 'klasik', 'name': 'Klasik Saat', 'asset': 'assets/logos/logo_klasik.png'},
    {'id': 'minimal', 'name': 'Minimal Çizgi', 'asset': 'assets/logos/logo_minimal.png'},
  ];
  String get _activeLogoAsset => 'assets/logos/logo_$_selectedLogo.png';
  bool _petEnabled = true;
  String? _petNotification;
  String _quickPetOutput = '';

  // Alarms (Madde 10)
  List<CustomAlarm> _alarms = [
    CustomAlarm(id: 'a1', hour: 17, minute: 0, label: 'Gece Nöbeti Hazırlık (18:00)', enabled: true, isAppManaged: true),
    CustomAlarm(id: 'a2', hour: 7, minute: 0, label: 'Gündüz Vardiyası (08:00)', enabled: false, isAppManaged: true),
  ];

  // Excel filters (Madde 4, 5, 6)
  String _excelSearch = '';
  String _excelRole = 'TÜMÜ';
  final Set<String> _excelStaffSet = {};
  final Set<String> _excelDaySet = {};
  ExcelDayShiftFilter _excelDayMode = ExcelDayShiftFilter.all;
  bool _highlightHolidays = true;

  bool _yearlyStats = false;
  DateTime _now = DateTime.now();
  Timer? _clockTimer;
  Timer? _syncTimer;

  ResolvedTheme get _theme => ResolvedTheme.resolve(_themePalette, _themeMode);

  SheetData? get _activeSheet =>
      _sheets[_activeSheetKey] ?? (_sheetOrder.isNotEmpty ? _sheets[_sheetOrder.first] : null);

  List<String> get _chronoKeys {
    final keys = List<String>.from(_sheetOrder);
    keys.sort((a, b) {
      final da = (_sheets[a]?.dates.isNotEmpty == true) ? _sheets[a]!.dates.first.date : '';
      final db = (_sheets[b]?.dates.isNotEmpty == true) ? _sheets[b]!.dates.first.date : '';
      return da.compareTo(db);
    });
    return keys;
  }

  List<String> get _allUsers {
    final set = <String>{};
    for (final sh in _sheets.values) {
      for (final p in sh.staff) {
        set.add(p.name);
      }
    }
    final list = set.toList()..sort();
    return list;
  }

  @override
  void initState() {
    super.initState();
    _initAll();
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _syncTimer?.cancel();
    super.dispose();
  }

  Future<void> _initAll() async {
    await _initNotifs();
    await _loadPrefs();
    await _loadSeedData();
    _startAutoSync();
    if (_gasUrl.trim().isNotEmpty) {
      _checkRemoteUpdates();
    }
  }

  Future<void> _initNotifs() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _notifs.initialize(const InitializationSettings(android: androidInit));
  }

  Future<void> _loadPrefs() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      final palName = p.getString('bv_theme_pal');
      if (palName != null) {
        _themePalette = AppThemePalette.values.firstWhere((e) => e.name == palName, orElse: () => AppThemePalette.pastel);
      }
      final modeName = p.getString('bv_theme_mode');
      if (modeName != null) {
        _themeMode = AppThemeMode.values.firstWhere((e) => e.name == modeName, orElse: () => AppThemeMode.light);
      }
      _selectedUser = p.getString('bv_user') ?? _selectedUser;
      _calendarUser = _selectedUser;
      _excelUrl = p.getString('bv_url') ?? _excelUrl;
      _gasUrl = p.getString('bv_gas') ?? '';
      _urlsLocked = p.getBool('bv_urls_locked') ?? false;
      _urlCtrl.text = _excelUrl;
      _gasCtrl.text = _gasUrl;
      final petName = p.getString('bv_pet_id');
      if (petName != null) {
        _selectedPet = PetAssistantId.values.firstWhere((e) => e.name == petName, orElse: () => PetAssistantId.korsan);
      }
      final logoName = p.getString('bv_app_logo');
      if (logoName == 'pastel' || logoName == 'klasik' || logoName == 'minimal') {
        _selectedLogo = logoName!;
      }
      final calTheme = p.getString('bv_cal_theme');
      if (calTheme == 'classic' || calTheme == 'guard_dogs') {
        _calendarTheme = calTheme!;
      }
      _petEnabled = p.getBool('bv_pet_enabled') ?? true;
      _syncInterval = p.getString('bv_interval') ?? '30m';
      final healthName = p.getString('bv_sync_health');
      if (healthName != null) {
        _syncHealth = SyncHealthState.values.firstWhere((e) => e.name == healthName, orElse: () => SyncHealthState.updateAvailable);
      }
      _lastSyncMs = p.getInt('bv_last_sync_ms') ?? 0;
      _lastSyncError = p.getString('bv_sync_err') ?? '';
      _lastFingerprint = p.getString('bv_sync_fp') ?? '';
      final rawAlarms = p.getString('bv_alarms');
      if (rawAlarms != null) {
        try {
          final list = jsonDecode(rawAlarms) as List<dynamic>;
          _alarms = list.map((e) => CustomAlarm.fromJson(e)).toList();
        } catch (_) {}
      }
    });
  }

  Future<void> _savePrefs() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('bv_theme_pal', _themePalette.name);
    await p.setString('bv_theme_mode', _themeMode.name);
    await p.setString('bv_user', _selectedUser);
    await p.setString('bv_url', _excelUrl);
    await p.setString('bv_gas', _gasUrl);
    await p.setBool('bv_urls_locked', _urlsLocked);
    await p.setString('bv_pet_id', _selectedPet.name);
    await p.setString('bv_app_logo', _selectedLogo);
    await p.setString('bv_cal_theme', _calendarTheme);
    await p.setBool('bv_pet_enabled', _petEnabled);
    await p.setString('bv_interval', _syncInterval);
    await p.setString('bv_sync_health', _syncHealth.name);
    await p.setInt('bv_last_sync_ms', _lastSyncMs);
    await p.setString('bv_sync_err', _lastSyncError);
    await p.setString('bv_sync_fp', _lastFingerprint);
    await p.setString('bv_alarms', jsonEncode(_alarms.map((e) => e.toJson()).toList()));
  }

  void _notifyViaPet(String text) {
    if (mounted) setState(() => _petNotification = text);
  }

  bool _isAllowedSyncUrl(String raw, {required bool isGas}) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme.toLowerCase() != 'https') return false;
    final host = uri.host.toLowerCase();
    if (isGas) {
      return host == 'script.google.com' || host == 'script.googleusercontent.com';
    }
    return host == 'docs.google.com';
  }

  void _saveAndLockUrls() {
    final s = _urlCtrl.text.trim();
    final g = _gasCtrl.text.trim();
    if (s.isNotEmpty && !_isAllowedSyncUrl(s, isGas: false)) {
      setState(() => _urlFeedback = 'Yalnızca HTTPS docs.google.com E-Tablo linki kabul edilir.');
      return;
    }
    if (g.isNotEmpty && !_isAllowedSyncUrl(g, isGas: true)) {
      setState(() => _urlFeedback = 'Yalnızca HTTPS script.google.com Apps Script URL kabul edilir.');
      return;
    }
    setState(() {
      _excelUrl = s;
      _gasUrl = g;
      _urlsLocked = true;
      _urlFeedback = 'Linkler kaydedildi ve kilitlendi.';
      _petNotification = 'Linkler kaydedildi ve kilitlendi!';
    });
    _savePrefs();
  }

  String _petQuickSummary(String period) {
    final sh = _activeSheet;
    if (sh == null) return 'Aktif vardiya tablosu yüklenmedi.';
    StaffMember? person;
    for (final p in sh.staff) {
      if (p.name == _selectedUser) {
        person = p;
        break;
      }
    }
    final td = ShiftClassifier.todayIso();
    if (period == 'daily') {
      final raw = person?.shifts[td] ?? person?.shifts[_selectedDate];
      final inf = ShiftClassifier.classify(raw);
      final icap = sh.icapci[td] ?? sh.icapci[_selectedDate] ?? 'Atanmamış';
      return '📅 Günlük Özet (${ShiftClassifier.shortDate(td)}):\n• $_selectedUser: ${inf.label}\n• İcapçı Hekim: $icap';
    } else if (period == 'weekly') {
      final slice = sh.dates.skip(_weekStartIdx).take(7).toList();
      int work = 0, off = 0;
      double hrs = 0;
      final lines = <String>[];
      for (final d in slice) {
        final inf = ShiftClassifier.classify(person?.shifts[d.date]);
        if (inf.category == ShiftCategory.day || inf.category == ShiftCategory.night || inf.category == ShiftCategory.field) {
          work++;
          hrs += inf.hours;
        } else if (inf.category == ShiftCategory.leave || inf.category == ShiftCategory.report) {
          off++;
        }
        lines.add('• ${ShiftClassifier.shortDate(d.date)} ${ShiftClassifier.shortDay(d.dayName)}: ${inf.short}');
      }
      return '📆 Haftalık Çalışma Özeti:\n$work çalışma günü (${hrs.round()} sa) • $off izin\n${lines.join('\n')}';
    } else {
      int work = 0, day = 0, night = 0, off = 0;
      double hrs = 0;
      for (final d in sh.dates) {
        final inf = ShiftClassifier.classify(person?.shifts[d.date]);
        if (inf.category == ShiftCategory.day || inf.category == ShiftCategory.field) {
          work++; day++; hrs += inf.hours;
        } else if (inf.category == ShiftCategory.night) {
          work++; night++; hrs += inf.hours;
        } else if (inf.category == ShiftCategory.leave || inf.category == ShiftCategory.report) {
          off++;
        }
      }
      return '🗓️ Aylık Özet (${sh.title}):\n• Çalışma: $work gün ($day gündüz, $night gece)\n• Toplam Saat: ${hrs.round()} saat\n• İzinli / Yok: $off gün';
    }
  }

  String _answerPetQuestion(String raw) {
    final q = raw.trim().toLowerCase();
    if (q.isEmpty) return 'Bana günlük, haftalık, aylık çalışma günlerini, yarınki vardiyanı, izinlerini veya icapçıyı sorabilirsin!';
    if (q.contains('güncelle') || q.contains('senkron') || q.contains('yenile')) {
      _syncNow();
      return 'E-Tablo güncellemesini başlattım! Yeni veri gelirse haber vereceğim.';
    }
    if (q.contains('günlük') || q.contains('bugün')) return _petQuickSummary('daily');
    if (q.contains('hafta')) return _petQuickSummary('weekly');
    if (q.contains('aylık') || q.contains('bu ay') || q.contains('kaç gün') || q.contains('saat')) return _petQuickSummary('monthly');
    if (q.contains('yarın')) {
      final tmr = DateTime.now().add(const Duration(days: 1));
      final iso = ShiftClassifier.dateToIso(tmr);
      for (final sh in _sheets.values) {
        for (final p in sh.staff) {
          if (p.name == _selectedUser && p.shifts.containsKey(iso)) {
            final inf = ShiftClassifier.classify(p.shifts[iso]);
            return '➡️ Yarın (${ShiftClassifier.shortDate(iso)}): ${inf.label}\nİcapçı: ${sh.icapci[iso] ?? 'Atanmamış'}';
          }
        }
      }
      return 'Yarın (${ShiftClassifier.shortDate(iso)}) için kayıt bulunamadı.';
    }
    if (q.contains('izin') || q.contains('tatil') || q.contains('rapor')) {
      final sh = _activeSheet;
      int off = 0;
      if (sh != null) {
        final p = sh.staff.where((x) => x.name == _selectedUser).firstOrNull;
        for (final d in sh.dates) {
          final c = ShiftClassifier.classify(p?.shifts[d.date]).category;
          if (c == ShiftCategory.leave || c == ShiftCategory.report) off++;
        }
      }
      return '🌿 Bu ay toplam $off izinli/yok günün görünüyor.';
    }
    if (q.contains('icap') || q.contains('hekim')) {
      final icap = _activeSheet?.icapci[ShiftClassifier.todayIso()] ?? _activeSheet?.icapci[_selectedDate] ?? 'Atanmamış';
      return '🩺 İcapçı Hekim (${ShiftClassifier.shortDate(_selectedDate)}): $icap';
    }
    return '${_selectedPet.displayName}: Günlük, haftalık veya aylık çalışma günlerini, yarınki vardiyanı, izinlerini ya da icapçıyı sorabilirsin!';
  }

  void _openPetChatSheet(BuildContext ctx) {
    final t = _theme;
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      builder: (_) => PetAssistantChatSheet(
        pet: _selectedPet,
        userName: _selectedUser,
        bgColor: t.bg,
        cardColor: t.card,
        softColor: t.soft,
        textColor: t.text,
        headingColor: t.heading,
        accentColor: t.accent,
        onAsk: _answerPetQuestion,
      ),
    );
  }

  Future<void> _saveCachedSheets() async {
    try {
      final p = await SharedPreferences.getInstance();
      final payload = _sheets.map((k, v) => MapEntry(k, v.toJson()));
      await p.setString('bv_cached_sheets', jsonEncode(payload));
    } catch (_) {}
  }

  Future<void> _loadSeedData() async {
    final map = <String, SheetData>{};
    try {
      final p = await SharedPreferences.getInstance();
      final cached = p.getString('bv_cached_sheets');
      if (cached != null && cached.isNotEmpty) {
        final decoded = jsonDecode(cached) as Map<String, dynamic>;
        decoded.forEach((k, v) => map[k] = SheetData.fromJson(v));
      }
    } catch (_) {}
    if (map.isEmpty) {
      final raw = await rootBundle.loadString('assets/bakimevi_seed.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      decoded.forEach((k, v) => map[k] = SheetData.fromJson(v));
    }
    setState(() {
      _sheets = map;
      _sheetOrder = map.keys.toList();
      final users = _allUsers;
      if ((_selectedUser.isEmpty || !users.contains(_selectedUser)) && users.isNotEmpty) {
        _selectedUser = users.first;
      }
      if ((_calendarUser.isEmpty || !users.contains(_calendarUser)) && users.isNotEmpty) {
        _calendarUser = _selectedUser.isNotEmpty ? _selectedUser : users.first;
      }
      _jumpToTodayInternal();
    });
  }

  void _alignWeekInternal() {
    final sh = _activeSheet;
    if (sh == null || sh.dates.isEmpty) return;
    final idx = sh.dates.indexWhere((d) => d.date == _selectedDate);
    if (idx >= 0) {
      final maxS = (sh.dates.length - 7).clamp(0, sh.dates.length);
      _weekStartIdx = ((idx ~/ 7) * 7).clamp(0, maxS);
    } else {
      _selectedDate = sh.dates.first.date;
      _weekStartIdx = 0;
    }
  }

  void _jumpToTodayInternal() {
    final td = ShiftClassifier.todayIso();
    for (final k in _chronoKeys) {
      if (_sheets[k]!.dates.any((d) => d.date == td)) {
        _activeSheetKey = k;
        _selectedDate = td;
        _alignWeekInternal();
        return;
      }
    }
    if (_chronoKeys.isNotEmpty) {
      _activeSheetKey = _chronoKeys.last;
      _selectedDate = _sheets[_activeSheetKey]!.dates.first.date;
      _alignWeekInternal();
    }
  }

  void _selectSheet(String key) {
    setState(() {
      _activeSheetKey = key;
      _excelRole = 'TÜMÜ';
      _excelDaySet.clear();
      _excelDayMode = ExcelDayShiftFilter.all;
      final sh = _sheets[key];
      final td = ShiftClassifier.todayIso();
      if (sh != null && sh.dates.isNotEmpty) {
        _selectedDate = sh.dates.any((d) => d.date == td) ? td : sh.dates.first.date;
      }
      _alignWeekInternal();
    });
  }

  void _stepMonth(int delta) {
    final list = _chronoKeys;
    final idx = list.indexOf(_activeSheetKey);
    if (idx + delta >= 0 && idx + delta < list.length) {
      _selectSheet(list[idx + delta]);
    }
  }

  bool _canStepMonth(int delta) {
    final list = _chronoKeys;
    final idx = list.indexOf(_activeSheetKey);
    return idx + delta >= 0 && idx + delta < list.length;
  }

  void _startAutoSync() {
    _syncTimer?.cancel();
    final mins = _syncInterval == '30m' ? 30 : 60;
    _syncTimer = Timer.periodic(Duration(minutes: mins), (_) => _checkRemoteUpdates());
  }

  String _fingerprint(String body) {
    int h = 2166136261;
    for (int i = 0; i < body.length; i++) {
      h ^= body.codeUnitAt(i);
      h = (h * 16777619) & 0xFFFFFFFF;
    }
    return h.toRadixString(16);
  }

  Future<void> _checkRemoteUpdates() async {
    if (_isSyncing) return;
    final gas = _gasUrl.trim();
    if (gas.isEmpty || !_isAllowedSyncUrl(gas, isGas: true)) return;
    try {
      final res = await http.get(Uri.parse(gas)).timeout(const Duration(seconds: 15));
      if (res.statusCode >= 400) {
        setState(() {
          _syncHealth = SyncHealthState.failed;
          _lastSyncError = 'Sunucu hatası (${res.statusCode})';
        });
        _savePrefs();
        return;
      }
      final fp = _fingerprint(res.body);
      setState(() {
        if (_lastFingerprint.isEmpty || fp != _lastFingerprint) {
          _syncHealth = SyncHealthState.updateAvailable;
          _lastSyncError = '';
        } else {
          _syncHealth = SyncHealthState.upToDate;
          _lastSyncError = '';
        }
      });
      _savePrefs();
    } catch (_) {
      setState(() {
        _syncHealth = SyncHealthState.failed;
        _lastSyncError = 'Bağlantı kontrol edilemedi';
      });
      _savePrefs();
    }
  }

  Future<void> _syncNow() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    try {
      final gas = _gasUrl.trim();
      if (gas.isEmpty) {
        throw Exception('Profil ayarlarına Apps Script URL girin');
      }
      if (!_isAllowedSyncUrl(gas, isGas: true)) {
        throw Exception('Yalnızca HTTPS script.google.com Apps Script URL kabul edilir');
      }
      final res = await http.get(Uri.parse(gas)).timeout(const Duration(seconds: 25));
      if (res.statusCode >= 400) throw Exception('Sunucu hatası (${res.statusCode})');
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      if (json['ok'] == false) {
        throw Exception(json['error']?.toString() ?? 'Yetkisiz erişim (anahtar hatalı)');
      }
      final rawSheets = json['sheets'] as Map<String, dynamic>?;
      int cnt = 0;
      if (rawSheets != null) {
        for (final entry in rawSheets.entries) {
          final rows = (entry.value as List<dynamic>)
              .map((r) => (r as List<dynamic>).map((c) => c.toString()).toList())
              .toList();
          final parsed = _parseMatrix(rows, entry.key);
          if (parsed != null) {
            _sheets[entry.key] = parsed;
            if (!_sheetOrder.contains(entry.key)) _sheetOrder.insert(0, entry.key);
            cnt++;
          }
        }
      }
      if (cnt == 0) throw Exception('Tablo verisi ayrıştırılamadı');
      if (rawSheets != null && !rawSheets.containsKey('ÖRNEK VARDİYA')) {
        _sheets.remove('ÖRNEK VARDİYA');
        _sheetOrder.remove('ÖRNEK VARDİYA');
      }
      setState(() {
        final users = _allUsers;
        if ((_selectedUser.isEmpty || !users.contains(_selectedUser)) && users.isNotEmpty) {
          _selectedUser = users.first;
        }
        if ((_calendarUser.isEmpty || !users.contains(_calendarUser)) && users.isNotEmpty) {
          _calendarUser = _selectedUser.isNotEmpty ? _selectedUser : users.first;
        }
        if (!_sheets.containsKey(_activeSheetKey)) {
          _jumpToTodayInternal();
        }
        _lastSyncMs = DateTime.now().millisecondsSinceEpoch;
        _lastFingerprint = _fingerprint(res.body);
        _syncHealth = SyncHealthState.upToDate;
        _lastSyncError = '';
      });
      await _saveCachedSheets();
      await _savePrefs();
    } catch (e) {
      setState(() {
        _syncHealth = SyncHealthState.failed;
        _lastSyncError = e.toString().replaceFirst('Exception: ', '');
      });
      await _savePrefs();
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  SheetData? _parseMatrix(List<List<String>> rows, String title) {
    int hIdx = -1;
    for (int i = 0; i < rows.length && i < 12; i++) {
      if (rows[i].isNotEmpty && rows[i][0].toUpperCase().contains('AD SOYAD')) {
        hIdx = i;
        break;
      }
    }
    if (hIdx < 0) return null;
    final hRow = rows[hIdx];
    final dRow = hIdx + 1 < rows.length ? rows[hIdx + 1] : <String>[];
    final hasDays = dRow.skip(2).take(5).any((c) {
      final u = c.toUpperCase();
      return u.contains('PAZ') || u.contains('SAL') || u.contains('CUM');
    });
    final dates = <(int col, DateEntry entry)>[];
    for (int c = 2; c < hRow.length; c++) {
      final norm = _normalizeDate(hRow[c]);
      if (norm.isNotEmpty) {
        final dn = (hasDays && c < dRow.length) ? dRow[c].trim() : '';
        dates.add((c, DateEntry(date: norm, dayName: dn)));
      }
    }
    if (dates.isEmpty) return null;
    final staff = <StaffMember>[];
    final icapci = <String, String>{};
    for (int r = hasDays ? hIdx + 2 : hIdx + 1; r < rows.length; r++) {
      final row = rows[r];
      if (row.isEmpty) continue;
      final name = row[0].trim();
      if (name.isEmpty) continue;
      final role = row.length > 1 ? row[1].trim() : '';
      if (name.toUpperCase().contains('İCAP') || name.toUpperCase().contains('ICAP')) {
        for (final d in dates) {
          if (d.$1 < row.length && row[d.$1].trim().isNotEmpty) icapci[d.$2.date] = row[d.$1].trim();
        }
        continue;
      }
      final shifts = <String, String>{};
      for (final d in dates) {
        if (d.$1 < row.length && row[d.$1].trim().isNotEmpty) shifts[d.$2.date] = row[d.$1].trim();
      }
      staff.add(StaffMember(name: name, role: role, shifts: shifts));
    }
    return staff.isEmpty ? null : SheetData(title: title, dates: dates.map((e) => e.$2).toList(), staff: staff, icapci: icapci);
  }

  String _normalizeDate(String raw) {
    final s = raw.trim();
    if (s.length >= 10 && s.contains('-')) return s.substring(0, 10);
    final p = s.replaceAll('/', '.').split('.');
    if (p.length == 3) {
      final d = int.tryParse(p[0]), m = int.tryParse(p[1]), y = int.tryParse(p[2]);
      if (d != null && m != null && y != null) {
        final fy = y < 100 ? 2000 + y : y;
        return '${fy.toString().padLeft(4, '0')}-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
      }
    }
    return '';
  }

  // System Alarms (Madde 10 — sadece uygulama içi alarmlar düzenlenebilir)
  Future<void> _scheduleAllAlarms() async {
    await _notifs.cancelAll();
    final androidImpl = _notifs.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
    await androidImpl?.requestExactAlarmsPermission();
    int nid = 100;
    for (final a in _alarms.where((x) => x.enabled && x.isAppManaged)) {
      final now = tz.TZDateTime.now(tz.local);
      var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, a.hour, a.minute);
      if (scheduled.isBefore(now)) scheduled = scheduled.add(const Duration(days: 1));
      await _notifs.zonedSchedule(
        nid++,
        '⏰ Bakımevi Vardiya Alarmı',
        '${a.formatted} — ${a.label}',
        scheduled,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'bakimevi_system_alarm',
            'Bakımevi Sistem Vardiya Alarmları',
            importance: Importance.max,
            priority: Priority.max,
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  void _addAlarm(int hour, int minute, String label) {
    setState(() {
      _alarms.insert(
        0,
        CustomAlarm(
          id: 'a_${DateTime.now().millisecondsSinceEpoch}',
          hour: hour,
          minute: minute,
          label: label.trim().isEmpty ? 'Vardiya Alarmı' : label.trim(),
          enabled: true,
          isAppManaged: true,
        ),
      );
    });
    _savePrefs();
    _scheduleAllAlarms();
  }

  void _updateAlarm(String id, int hour, int minute, String label) {
    final idx = _alarms.indexWhere((a) => a.id == id && a.isAppManaged);
    if (idx < 0) return;
    setState(() {
      _alarms[idx].hour = hour;
      _alarms[idx].minute = minute;
      _alarms[idx].label = label.trim().isEmpty ? 'Vardiya Alarmı' : label.trim();
    });
    _savePrefs();
    _scheduleAllAlarms();
  }

  void _toggleAlarm(String id) {
    final idx = _alarms.indexWhere((a) => a.id == id && a.isAppManaged);
    if (idx < 0) return;
    setState(() => _alarms[idx].enabled = !_alarms[idx].enabled);
    _savePrefs();
    _scheduleAllAlarms();
  }

  void _deleteAlarm(String id) {
    setState(() => _alarms.removeWhere((a) => a.id == id && a.isAppManaged));
    _savePrefs();
    _scheduleAllAlarms();
  }

  List<ShareDayItem> _collectShiftsRange(String userName, DateTime start, DateTime end) {
    final sDay = DateTime(start.year, start.month, start.day);
    final eDay = DateTime(end.year, end.month, end.day);
    final first = sDay.isBefore(eDay) ? sDay : eDay;
    final last = sDay.isBefore(eDay) ? eDay : sDay;

    final lookup = <String, (DateEntry, SheetData)>{};
    for (final k in _chronoKeys) {
      final sh = _sheets[k]!;
      for (final d in sh.dates) {
        lookup[d.date] = (d, sh);
      }
    }
    const wdNames = ['', 'PAZARTESİ', 'SALI', 'ÇARŞAMBA', 'PERŞEMBE', 'CUMA', 'CUMARTESİ', 'PAZAR'];
    final out = <ShareDayItem>[];
    var cur = first;
    int guard = 0;
    while (!cur.isAfter(last) && guard < 93) {
      guard++;
      final iso = ShiftClassifier.dateToIso(cur);
      final found = lookup[iso];
      final dn = (found != null && found.$1.dayName.isNotEmpty) ? found.$1.dayName : wdNames[cur.weekday];
      String? raw;
      if (found != null) {
        for (final p in found.$2.staff) {
          if (p.name == userName) {
            raw = p.shifts[iso];
            break;
          }
        }
      }
      out.add(ShareDayItem(
        date: iso,
        dayName: dn,
        info: ShiftClassifier.classify(raw),
        holidayName: ShiftClassifier.holidayName(iso, found?.$2),
        isWeekend: cur.weekday == DateTime.saturday || cur.weekday == DateTime.sunday,
      ));
      cur = cur.add(const Duration(days: 1));
    }
    return out;
  }

  Widget _minimalSyncBadge() {
    final t = _theme;
    late Color col;
    late String label;
    switch (_syncHealth) {
      case SyncHealthState.failed:
        col = Colors.red;
        label = 'Hata';
        break;
      case SyncHealthState.updateAvailable:
        col = const Color(0xFFD97706);
        label = 'Güncelle';
        break;
      case SyncHealthState.upToDate:
        col = const Color(0xFF16A34A);
        label = _lastSyncMs > 0
            ? ShiftClassifier.formatTimestamp(_lastSyncMs).split(' ').last
            : 'Güncel';
        break;
    }
    return InkWell(
      onTap: _isSyncing ? null : _syncNow,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: col.withValues(alpha: t.isDark ? 0.22 : 0.13),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: col.withValues(alpha: 0.45), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 7, height: 7, decoration: BoxDecoration(color: col, shape: BoxShape.circle)),
            const SizedBox(width: 5),
            Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: t.isDark ? Colors.white : col)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = _theme;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Bakımevi Vardiya',
      theme: ThemeData(
        useMaterial3: true,
        brightness: t.isDark ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor: t.bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: t.accent,
          brightness: t.isDark ? Brightness.dark : Brightness.light,
        ),
        cardTheme: CardThemeData(
          color: t.card.withValues(alpha: t.isDark ? 0.94 : 0.96),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: t.cardBorder, width: t.isNeon ? 1.5 : 1),
          ),
        ),
      ),
      home: Builder(
        builder: (ctx) => Scaffold(
          appBar: AppBar(
            backgroundColor: t.card,
            surfaceTintColor: Colors.transparent,
            toolbarHeight: 54,
            title: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(_activeLogoAsset, width: 30, height: 30, fit: BoxFit.cover),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Bakımevi Vardiya', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: t.heading)),
                      Text(_selectedUser, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: t.muted, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              _minimalSyncBadge(),
              IconButton(
                onPressed: _isSyncing ? null : _syncNow,
                tooltip: 'E-Tabloyu Yenile',
                icon: _isSyncing
                    ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: t.accent))
                    : Icon(Icons.refresh_rounded, color: t.accent, size: 22),
              ),
            ],
          ),
          body: Stack(
            children: [
              Positioned.fill(
                child: PetWallpaperLayer(accent: t.accent, heading: t.heading, isDark: t.isDark),
              ),
              IndexedStack(
                index: _tabIndex,
                children: [
                  _buildHomeTab(ctx),
                  _buildExcelTab(ctx),
                  _buildCalendarTab(ctx),
                  _buildSettingsTab(ctx),
                ],
              ),
              PetAssistantOverlay(
                pet: _selectedPet,
                enabled: _petEnabled,
                cardColor: t.card,
                textColor: t.text,
                accentColor: t.accent,
                incomingNotification: _petNotification,
                onNotificationConsumed: () {
                  if (mounted && _petNotification != null) {
                    setState(() => _petNotification = null);
                  }
                },
                onOpenChat: () => _openPetChatSheet(ctx),
              ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tabIndex,
            backgroundColor: t.card,
            indicatorColor: t.accent.withValues(alpha: 0.2),
            onDestinationSelected: (i) => setState(() => _tabIndex = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Ana Sayfa'),
              NavigationDestination(icon: Icon(Icons.table_chart_outlined), selectedIcon: Icon(Icons.table_chart), label: 'Excel'),
              NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Geniş Takvim'),
              NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profil / Ayarlar'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeading(String title, IconData icon) {
    final t = _theme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 4.5, height: 22, decoration: BoxDecoration(color: t.accent, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 8),
        Icon(icon, size: 19, color: t.heading),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 0.2, color: t.heading),
          ),
        ),
      ],
    );
  }

  Widget _monthNavigatorBar() {
    final t = _theme;
    final keys = _chronoKeys;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: t.card.withValues(alpha: t.isDark ? 0.94 : 0.96),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: t.cardBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 34,
                height: 34,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  onPressed: _canStepMonth(-1) ? () => _stepMonth(-1) : null,
                  icon: const Icon(Icons.chevron_left_rounded, size: 22),
                  style: IconButton.styleFrom(backgroundColor: t.soft, foregroundColor: t.heading, shape: const CircleBorder()),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: t.soft,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: t.accent.withValues(alpha: 0.22)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: keys.contains(_activeSheetKey) ? _activeSheetKey : (keys.isNotEmpty ? keys.first : null),
                      isExpanded: true,
                      isDense: true,
                      dropdownColor: t.card,
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: t.heading),
                      items: keys.map((k) => DropdownMenuItem(value: k, child: Text(k, overflow: TextOverflow.ellipsis))).toList(),
                      onChanged: (v) {
                        if (v != null) _selectSheet(v);
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 34,
                height: 34,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  onPressed: _canStepMonth(1) ? () => _stepMonth(1) : null,
                  icon: const Icon(Icons.chevron_right_rounded, size: 22),
                  style: IconButton.styleFrom(backgroundColor: t.soft, foregroundColor: t.heading, shape: const CircleBorder()),
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: () => setState(_jumpToTodayInternal),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 11),
                  decoration: BoxDecoration(color: t.accent, borderRadius: BorderRadius.circular(20)),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.today_rounded, size: 15, color: Colors.white),
                      SizedBox(width: 4),
                      Text('Bugün', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (keys.length > 1) ...[
            const SizedBox(height: 7),
            SizedBox(
              height: 28,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: keys.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (_, i) {
                  final k = keys[i];
                  final active = k == _activeSheetKey;
                  return InkWell(
                    onTap: () => _selectSheet(k),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: active ? t.accent : t.soft, borderRadius: BorderRadius.circular(14)),
                      child: Text(
                        ShiftClassifier.shortMonthTab(k, _sheets[k]),
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: active ? Colors.white : t.text),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHomeTab(BuildContext ctx) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 92),
      children: [
        _buildActiveWeekCard(),
        const SizedBox(height: 12),
        _buildHomePetQuickCard(ctx),
        const SizedBox(height: 12),
        _buildDutyInfoCard(),
        const SizedBox(height: 12),
        _buildWorkStatsCard(),
      ],
    );
  }

  Widget _buildHomePetQuickCard(BuildContext ctx) {
    final t = _theme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: t.soft,
                  child: Image.asset(_selectedPet.assetPath, width: 34, height: 34, fit: BoxFit.contain),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${_selectedPet.displayName} • Vardiya Asistanı',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: t.heading)),
                      Text('Çift tıkla soru sor veya aşağıdan özet çıkar',
                          style: TextStyle(fontSize: 11.5, color: t.muted)),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _openPetChatSheet(ctx),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15),
                  label: const Text('Sor', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                  style: FilledButton.styleFrom(
                    backgroundColor: t.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _quickPetOutput = _petQuickSummary('daily')),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 8), side: BorderSide(color: t.accent.withValues(alpha: 0.45))),
                    child: Text('Günlük', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: t.heading)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _quickPetOutput = _petQuickSummary('weekly')),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 8), side: BorderSide(color: t.accent.withValues(alpha: 0.45))),
                    child: Text('Haftalık', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: t.heading)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _quickPetOutput = _petQuickSummary('monthly')),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 8), side: BorderSide(color: t.accent.withValues(alpha: 0.45))),
                    child: Text('Aylık', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: t.heading)),
                  ),
                ),
              ],
            ),
            if (_quickPetOutput.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: t.soft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: t.accent.withValues(alpha: 0.25)),
                ),
                child: Text(_quickPetOutput, style: TextStyle(fontSize: 13, height: 1.4, fontWeight: FontWeight.w600, color: t.text)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActiveWeekCard() {
    final t = _theme;
    final sh = _activeSheet;
    final dates = sh?.dates ?? [];
    final slice = dates.skip(_weekStartIdx).take(7).toList();
    StaffMember? userRec;
    if (sh != null) {
      for (final p in sh.staff) {
        if (p.name == _selectedUser) {
          userRec = p;
          break;
        }
      }
    }
    final myShift = ShiftClassifier.classify(userRec?.shifts[_selectedDate]);
    final td = ShiftClassifier.todayIso();
    final hol = ShiftClassifier.holidayName(_selectedDate, sh);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: _sectionHeading('AKTİF HAFTA', Icons.view_week_rounded)),
                InkWell(
                  onTap: () => setState(_jumpToTodayInternal),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: t.todayBg, borderRadius: BorderRadius.circular(20), border: Border.all(color: t.todayBorder)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.today_rounded, size: 14, color: t.todayFg),
                        const SizedBox(width: 4),
                        Text('Bugün', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: t.todayFg)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                IconButton(
                  onPressed: () {
                    final maxS = (dates.length - 7).clamp(0, dates.length);
                    setState(() {
                      _weekStartIdx = (_weekStartIdx - 7).clamp(0, maxS);
                      if (_weekStartIdx < dates.length) _selectedDate = dates[_weekStartIdx].date;
                    });
                  },
                  icon: const Icon(Icons.chevron_left_rounded, size: 22),
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  onPressed: () {
                    final maxS = (dates.length - 7).clamp(0, dates.length);
                    setState(() {
                      _weekStartIdx = (_weekStartIdx + 7).clamp(0, maxS);
                      if (_weekStartIdx < dates.length) _selectedDate = dates[_weekStartIdx].date;
                    });
                  },
                  icon: const Icon(Icons.chevron_right_rounded, size: 22),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                if (slice.isNotEmpty)
                  Text('${ShiftClassifier.shortDate(slice.first.date)} – ${ShiftClassifier.shortDate(slice.last.date)}',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: t.muted)),
                const Spacer(),
                _legendDot(t.workDayFg, 'Çalışma'),
                const SizedBox(width: 8),
                _legendDot(t.leaveDayFg, 'İzin'),
                const SizedBox(width: 8),
                _legendDot(t.todayBorder, 'Bugün'),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: slice.map((d) {
                final info = ShiftClassifier.classify(userRec?.shifts[d.date]);
                final pill = t.pillColors(info.category);
                final isSel = d.date == _selectedDate;
                final isTd = d.date == td;
                final isHol = ShiftClassifier.holidayName(d.date, sh) != null;

                Color cellBg = t.soft;
                Color headFg = t.muted;
                Color borderCol = Colors.transparent;
                if (isTd) {
                  cellBg = t.todayBg;
                  headFg = t.todayFg;
                  borderCol = t.todayBorder;
                } else if (isHol) {
                  cellBg = t.holidayDayBg;
                  headFg = t.holidayDayFg;
                  borderCol = t.holidayDayFg.withValues(alpha: 0.45);
                } else if (info.category == ShiftCategory.leave || info.category == ShiftCategory.report) {
                  cellBg = t.leaveDayBg;
                  headFg = t.leaveDayFg;
                  borderCol = t.leaveDayFg.withValues(alpha: 0.45);
                } else if (info.category == ShiftCategory.night) {
                  cellBg = t.nightWorkBg;
                  headFg = t.nightWorkFg;
                  borderCol = t.nightWorkFg.withValues(alpha: 0.45);
                } else if (info.category == ShiftCategory.day || info.category == ShiftCategory.field) {
                  cellBg = t.workDayBg;
                  headFg = t.workDayFg;
                  borderCol = t.workDayFg.withValues(alpha: 0.45);
                }

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1.5),
                    child: InkWell(
                      onTap: () => setState(() => _selectedDate = d.date),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 96),
                        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
                        decoration: BoxDecoration(
                          color: cellBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: isSel ? t.accent : borderCol, width: isSel ? 2.4 : 1.2),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(isTd ? 'BUGÜN' : ShiftClassifier.shortDay(d.dayName).toUpperCase(),
                                  maxLines: 1, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: headFg)),
                            ),
                            Text(d.date.substring(8, 10),
                                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: isTd ? t.todayFg : t.text, height: 1.0)),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 1),
                              decoration: BoxDecoration(color: pill.$1, borderRadius: BorderRadius.circular(6)),
                              child: Column(
                                children: [
                                  FittedBox(fit: BoxFit.scaleDown, child: Text(info.line1, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: pill.$2))),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(info.line2.isEmpty ? (isHol ? 'Tatil' : ' ') : info.line2,
                                        style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: pill.$2)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            if (hol != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(color: t.holidayDayBg, borderRadius: BorderRadius.circular(10)),
                child: Row(
                  children: [
                    Icon(Icons.flag_rounded, size: 16, color: t.holidayDayFg),
                    const SizedBox(width: 6),
                    Expanded(child: Text('Resmi Tatil: $hol', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: t.holidayDayFg))),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${ShiftClassifier.shortDate(_selectedDate)} • $_selectedUser',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: t.muted)),
                        Text(myShift.label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: t.text)),
                      ],
                    ),
                  ),
                  if (myShift.startMinutes != null)
                    FilledButton.icon(
                      onPressed: () {
                        final tm = ((myShift.startMinutes! - 60) % 1440 + 1440) % 1440;
                        _addAlarm(tm ~/ 60, tm % 60, '${ShiftClassifier.shortDate(_selectedDate)} ${myShift.label}');
                        _notifyViaPet('${ShiftClassifier.formatMinutes(tm)} için alarm kurdum!');
                      },
                      icon: const Icon(Icons.alarm_add, size: 16),
                      label: Text(ShiftClassifier.formatMinutes(((myShift.startMinutes! - 60) % 1440 + 1440) % 1440),
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                      style: FilledButton.styleFrom(backgroundColor: t.accent, foregroundColor: Colors.white),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color c, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _theme.muted)),
        ],
      );

  Widget _buildDutyInfoCard() {
    final t = _theme;
    final sh = _activeSheet;
    final staff = sh?.staff ?? [];
    final icapci = sh?.icapci[_selectedDate] ?? 'Atanmamış';
    final geceTop = staff.where((p) => ShiftClassifier.classify(p.shifts[_selectedDate]).category == ShiftCategory.night && p.role.toUpperCase().contains('TOPLAMA')).toList();
    final gecePer = staff.where((p) => ShiftClassifier.classify(p.shifts[_selectedDate]).category == ShiftCategory.night && !p.role.toUpperCase().contains('TOPLAMA')).toList();
    final gunduz = staff.where((p) {
      final c = ShiftClassifier.classify(p.shifts[_selectedDate]).category;
      return c == ShiftCategory.day || c == ShiftCategory.field;
    }).toList();

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: _sectionHeading('NÖBET & EKİP (${ShiftClassifier.shortDate(_selectedDate)})', Icons.groups_rounded)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(color: t.accent.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(10)),
                  child: Text('${gunduz.length} G • ${geceTop.length + gecePer.length} N',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: t.heading)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('İCAPÇI HEKİM', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: t.heading)),
                  Text(icapci, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: t.text)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(12)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Gece Toplama (${geceTop.length})', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: t.heading)),
                        const SizedBox(height: 4),
                        if (geceTop.isEmpty)
                          Text('Kayıt yok', style: TextStyle(fontSize: 12, color: t.muted))
                        else
                          ...geceTop.map((p) => Text('• ${p.name} (${ShiftClassifier.classify(p.shifts[_selectedDate]).short})',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: t.text))),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(12)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Gece Personeli (${gecePer.length})', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: t.heading)),
                        const SizedBox(height: 4),
                        if (gecePer.isEmpty)
                          Text('Kayıt yok', style: TextStyle(fontSize: 12, color: t.muted))
                        else
                          ...gecePer.map((p) => Text('• ${p.name} (${ShiftClassifier.classify(p.shifts[_selectedDate]).short})',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: t.text))),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Gündüz Çalışanlar (${gunduz.length} kişi)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: t.heading)),
                  const SizedBox(height: 6),
                  if (gunduz.isEmpty)
                    Text('Bu gün için gündüz çalışan kaydı yok', style: TextStyle(fontSize: 12, color: t.muted))
                  else
                    ...gunduz.map((p) {
                      final inf = ShiftClassifier.classify(p.shifts[_selectedDate]);
                      final pill = t.pillColors(inf.category);
                      final sc = deterministicStaffColor(p.name, t.isDark);
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Container(width: 4, height: 26, decoration: BoxDecoration(color: sc.bar, borderRadius: BorderRadius.circular(2))),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.name, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: t.text)),
                                  Text(p.role, style: TextStyle(fontSize: 11, color: t.muted)),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(color: pill.$1, borderRadius: BorderRadius.circular(7)),
                              child: Text('${inf.line1}–${inf.line2}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: pill.$2)),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkStatsCard() {
    final t = _theme;
    final targets = _yearlyStats ? _chronoKeys.map((k) => _sheets[k]!).toList() : (_activeSheet != null ? [_activeSheet!] : <SheetData>[]);
    int workDays = 0, dayDays = 0, nightDays = 0, leaveDays = 0, reportDays = 0;
    double totalHours = 0;
    final perMonth = <(String, int, double)>[];
    final pastDays = <(String, String, ShiftInfo)>[];
    final td = ShiftClassifier.todayIso();

    for (final s in targets) {
      StaffMember? p;
      for (final x in s.staff) {
        if (x.name == _selectedUser) {
          p = x;
          break;
        }
      }
      if (p == null) continue;
      int mw = 0;
      double mh = 0;
      for (final d in s.dates) {
        final inf = ShiftClassifier.classify(p.shifts[d.date]);
        if (inf.category == ShiftCategory.day || inf.category == ShiftCategory.field) {
          workDays++; dayDays++; mw++; totalHours += inf.hours; mh += inf.hours;
        } else if (inf.category == ShiftCategory.night) {
          workDays++; nightDays++; mw++; totalHours += inf.hours; mh += inf.hours;
        } else if (inf.category == ShiftCategory.leave) {
          leaveDays++;
        } else if (inf.category == ShiftCategory.report) {
          reportDays++;
        }
        if (!_yearlyStats && (inf.category == ShiftCategory.day || inf.category == ShiftCategory.night || inf.category == ShiftCategory.field) && d.date.compareTo(td) <= 0) {
          pastDays.add((d.date, d.dayName, inf));
        }
      }
      perMonth.add((s.title, mw, mh));
    }

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: _sectionHeading('ÇALIŞMA GÜNÜ', Icons.bar_chart_rounded)),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Aylık', style: TextStyle(fontSize: 11.5))),
                    ButtonSegment(value: true, label: Text('Yıllık', style: TextStyle(fontSize: 11.5))),
                  ],
                  selected: {_yearlyStats},
                  onSelectionChanged: (s) => setState(() => _yearlyStats = s.first),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _statBox('Çalışma', '$workDays gün', '${dayDays}G • ${nightDays}N')),
                const SizedBox(width: 8),
                Expanded(child: _statBox('Toplam Saat', '${totalHours.round()} sa', _yearlyStats ? '${perMonth.length} ay' : 'Bu ay')),
                const SizedBox(width: 8),
                Expanded(child: _statBox('İzinli / Yok', '${leaveDays + reportDays}', 'Toplam izin')),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_yearlyStats ? 'Aylara Göre Yıllık Döküm' : 'Geçmiş Çalışma Günleri',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: t.heading)),
                  const SizedBox(height: 5),
                  if (_yearlyStats)
                    ...perMonth.map((r) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2.5),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(r.$1, style: TextStyle(fontSize: 12.5, color: t.text)),
                              Text('${r.$2} gün • ${r.$3.round()} sa', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: t.heading)),
                            ],
                          ),
                        ))
                  else
                    ...pastDays.reversed.take(8).map((i) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2.5),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('${ShiftClassifier.shortDate(i.$1)} (${ShiftClassifier.shortDay(i.$2)})', style: TextStyle(fontSize: 12.5, color: t.text)),
                              Text('${i.$3.label} (${i.$3.hours.round()} sa)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: t.accent)),
                            ],
                          ),
                        )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statBox(String title, String val, String sub) {
    final t = _theme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: t.heading)),
          Text(val, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: t.text)),
          if (sub.isNotEmpty) Text(sub, style: TextStyle(fontSize: 11, color: t.muted)),
        ],
      ),
    );
  }

  // ============================================================================
  // TAB 2: EXCEL MATRİSİ (Madde 2: Tek Tuş Filtre, Madde 3: Sabit Personel Rengi, Madde 4: Excel PNG Çıktı)
  // ============================================================================
  int get _activeExcelFilterCount {
    int n = 0;
    if (_excelSearch.trim().isNotEmpty) n++;
    if (_excelRole != 'TÜMÜ') n++;
    if (_excelStaffSet.isNotEmpty) n++;
    if (_excelDaySet.isNotEmpty) n++;
    if (_excelDayMode != ExcelDayShiftFilter.all) n++;
    return n;
  }

  Widget _buildExcelTab(BuildContext ctx) {
    final t = _theme;
    final sh = _activeSheet;
    if (sh == null) return const Center(child: Text('Veri yükleniyor...'));

    final groups = <String, List<String>>{};
    final order = <String>[];
    for (final p in sh.staff) {
      final g = ShiftClassifier.normalizeRoleGroup(p.role);
      if (!groups.containsKey(g)) {
        groups[g] = [];
        order.add(g);
      }
      groups[g]!.add(p.name);
    }

    final dates = _excelDaySet.isEmpty ? sh.dates : sh.dates.where((d) => _excelDaySet.contains(d.date)).toList();
    final q = _excelSearch.trim().toLowerCase();
    final filtered = sh.staff.where((p) {
      final g = ShiftClassifier.normalizeRoleGroup(p.role);
      if (_excelRole != 'TÜMÜ' && g != _excelRole) return false;
      if (_excelStaffSet.isNotEmpty && !_excelStaffSet.contains(p.name)) return false;
      if (q.isNotEmpty && !p.name.toLowerCase().contains(q) && !p.role.toLowerCase().contains(q) && !g.toLowerCase().contains(q)) {
        return false;
      }
      if (_excelDaySet.isNotEmpty && _excelDayMode != ExcelDayShiftFilter.all) {
        final ok = dates.any((d) {
          final c = ShiftClassifier.classify(p.shifts[d.date]).category;
          switch (_excelDayMode) {
            case ExcelDayShiftFilter.all:
              return true;
            case ExcelDayShiftFilter.working:
              return c == ShiftCategory.day || c == ShiftCategory.night || c == ShiftCategory.field;
            case ExcelDayShiftFilter.day:
              return c == ShiftCategory.day || c == ShiftCategory.field;
            case ExcelDayShiftFilter.night:
              return c == ShiftCategory.night;
            case ExcelDayShiftFilter.off:
              return c == ShiftCategory.leave || c == ShiftCategory.report;
          }
        });
        if (!ok) return false;
      }
      return true;
    }).toList();

    final fCount = _activeExcelFilterCount;

    return Column(
      children: [
        Padding(padding: const EdgeInsets.fromLTRB(12, 6, 12, 6), child: _monthNavigatorBar()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              FilledButton.icon(
                onPressed: () => _openUnifiedExcelFilterSheet(ctx, sh, groups, order),
                icon: const Icon(Icons.filter_list_rounded, size: 17),
                label: Text(fCount > 0 ? 'Filtrele ($fCount)' : 'Filtrele',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                style: FilledButton.styleFrom(
                  backgroundColor: fCount > 0 ? t.accent : t.card,
                  foregroundColor: fCount > 0 ? Colors.white : t.heading,
                  side: BorderSide(color: t.accent.withValues(alpha: 0.45)),
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                ),
              ),
              if (fCount > 0) ...[
                const SizedBox(width: 6),
                IconButton.filledTonal(
                  tooltip: 'Filtreleri Temizle',
                  onPressed: () => setState(() {
                    _excelSearch = '';
                    _excelRole = 'TÜMÜ';
                    _excelStaffSet.clear();
                    _excelDaySet.clear();
                    _excelDayMode = ExcelDayShiftFilter.all;
                  }),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  style: IconButton.styleFrom(backgroundColor: Colors.red.withValues(alpha: 0.16), foregroundColor: Colors.red),
                ),
              ],
              const Spacer(),
              FilledButton.icon(
                onPressed: () => _openExcelExportSheet(ctx, sh, filtered),
                icon: const Icon(Icons.image_outlined, size: 17),
                label: const Text('PNG Çıktı', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                style: FilledButton.styleFrom(
                  backgroundColor: t.accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filledTonal(
                tooltip: 'Resmi Tatil / Hafta Sonu Vurgula',
                onPressed: () => setState(() => _highlightHolidays = !_highlightHolidays),
                icon: const Icon(Icons.flag_rounded, size: 18),
                style: IconButton.styleFrom(
                  backgroundColor: _highlightHolidays ? Colors.red.withValues(alpha: 0.22) : t.card,
                  foregroundColor: _highlightHolidays ? Colors.red : t.muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: Card(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 80),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 154,
                          child: Text('PERSONEL (${filtered.length})', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: t.heading)),
                        ),
                        ...dates.map((d) {
                          final isHol = ShiftClassifier.holidayName(d.date, sh) != null;
                          final isWk = ShiftClassifier.isWeekend(d);
                          final picked = _excelDaySet.contains(d.date);
                          final bg = picked
                              ? t.accent
                              : (_highlightHolidays && isHol
                                  ? Colors.red.withValues(alpha: 0.25)
                                  : (_highlightHolidays && isWk ? Colors.orange.withValues(alpha: 0.22) : Colors.transparent));
                          final fg = picked
                              ? Colors.white
                              : (_highlightHolidays && isHol ? Colors.red : (_highlightHolidays && isWk ? Colors.orange : t.text));
                          return InkWell(
                            onTap: () => setState(() {
                              if (picked) {
                                _excelDaySet.remove(d.date);
                              } else {
                                _excelDaySet.add(d.date);
                              }
                            }),
                            child: Container(
                              width: 50,
                              height: 36,
                              margin: const EdgeInsets.symmetric(horizontal: 1.5),
                              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(7)),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(d.date.substring(8, 10), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: fg)),
                                  Text(_highlightHolidays && isHol ? 'R.T' : ShiftClassifier.shortDay(d.dayName),
                                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: fg)),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ...filtered.map((p) {
                      final g = ShiftClassifier.normalizeRoleGroup(p.role);
                      final sc = deterministicStaffColor(p.name, t.isDark);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 3.5),
                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                        decoration: BoxDecoration(
                          color: sc.bg,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: sc.bar.withValues(alpha: 0.35), width: 1),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 150,
                              child: Row(
                                children: [
                                  Container(width: 5, height: 28, decoration: BoxDecoration(color: sc.bar, borderRadius: BorderRadius.circular(3))),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: sc.fg)),
                                        Text(g, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: sc.bar)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ...dates.map((d) {
                              final inf = ShiftClassifier.classify(p.shifts[d.date]);
                              final col = t.pillColors(inf.category);
                              final isHol = ShiftClassifier.holidayName(d.date, sh) != null;
                              final isWk = ShiftClassifier.isWeekend(d);
                              final ov = _highlightHolidays && isHol
                                  ? Colors.red.withValues(alpha: 0.16)
                                  : (_highlightHolidays && isWk ? Colors.orange.withValues(alpha: 0.14) : Colors.transparent);
                              return Container(
                                width: 50,
                                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(color: ov, borderRadius: BorderRadius.circular(6)),
                                child: Container(
                                  height: 26,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(color: col.$1, borderRadius: BorderRadius.circular(6)),
                                  child: Text(inf.short, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: col.$2)),
                                ),
                              );
                            }),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _openUnifiedExcelFilterSheet(BuildContext ctx, SheetData sh, Map<String, List<String>> groups, List<String> order) {
    final searchCtrl = TextEditingController(text: _excelSearch);
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (c, setM) {
          final t = _theme;
          return SafeArea(
            child: DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.82,
              maxChildSize: 0.94,
              builder: (_, scrollCtrl) => ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.all(14),
                children: [
                  Row(
                    children: [
                      Text('Excel Filtreleri', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: t.heading)),
                      const Spacer(),
                      TextButton(
                        onPressed: () {
                          searchCtrl.clear();
                          setState(() {
                            _excelSearch = '';
                            _excelRole = 'TÜMÜ';
                            _excelStaffSet.clear();
                            _excelDaySet.clear();
                            _excelDayMode = ExcelDayShiftFilter.all;
                          });
                          setM(() {});
                        },
                        child: const Text('Tümünü Temizle', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w800)),
                      ),
                      IconButton(onPressed: () => Navigator.pop(c), icon: const Icon(Icons.close)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: searchCtrl,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      hintText: 'Personel veya birim ara...',
                      filled: true,
                      fillColor: t.soft,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                    onChanged: (v) {
                      setState(() => _excelSearch = v);
                      setM(() {});
                    },
                  ),
                  const SizedBox(height: 14),
                  Text('Birim / Görev', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: t.heading)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        label: Text('Tümü (${sh.staff.length})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        selected: _excelRole == 'TÜMÜ',
                        onSelected: (_) {
                          setState(() => _excelRole = 'TÜMÜ');
                          setM(() {});
                        },
                      ),
                      ...order.map((g) => ChoiceChip(
                            avatar: CircleAvatar(radius: 4.5, backgroundColor: ShiftClassifier.roleDotColor(g, t.isDark)),
                            label: Text('$g (${groups[g]!.length})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                            selected: _excelRole == g,
                            onSelected: (_) {
                              setState(() => _excelRole = g);
                              setM(() {});
                            },
                          )),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text('Gün Seçimi (${_excelDaySet.length})', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: t.heading)),
                  const SizedBox(height: 6),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, crossAxisSpacing: 5, mainAxisSpacing: 5, childAspectRatio: 1.05),
                    itemCount: sh.dates.length,
                    itemBuilder: (_, i) {
                      final d = sh.dates[i];
                      final on = _excelDaySet.contains(d.date);
                      final isH = ShiftClassifier.holidayName(d.date, sh) != null;
                      return InkWell(
                        onTap: () {
                          setState(() {
                            if (on) {
                              _excelDaySet.remove(d.date);
                            } else {
                              _excelDaySet.add(d.date);
                            }
                          });
                          setM(() {});
                        },
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          decoration: BoxDecoration(
                            color: on ? t.accent : (isH ? Colors.red.withValues(alpha: 0.18) : t.soft),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(d.date.substring(8, 10), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: on ? Colors.white : (isH ? Colors.red : t.text))),
                              Text(isH ? 'R.T' : ShiftClassifier.shortDay(d.dayName), style: TextStyle(fontSize: 8.5, color: on ? Colors.white70 : t.muted)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  if (_excelDaySet.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: ExcelDayShiftFilter.values.map((m) {
                        const labels = {
                          ExcelDayShiftFilter.all: 'Tümü',
                          ExcelDayShiftFilter.working: 'Çalışanlar',
                          ExcelDayShiftFilter.day: 'Gündüz',
                          ExcelDayShiftFilter.night: 'Gece',
                          ExcelDayShiftFilter.off: 'İzin/Tatil',
                        };
                        return ChoiceChip(
                          label: Text(labels[m]!, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                          selected: _excelDayMode == m,
                          onSelected: (_) {
                            setState(() => _excelDayMode = m);
                            setM(() {});
                          },
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Text('Personel Seçimi (${_excelStaffSet.length})', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: t.heading)),
                  const SizedBox(height: 6),
                  ...sh.staff.map((p) {
                    final on = _excelStaffSet.contains(p.name);
                    final sc = deterministicStaffColor(p.name, t.isDark);
                    return CheckboxListTile(
                      dense: true,
                      value: on,
                      secondary: Container(width: 12, height: 12, decoration: BoxDecoration(color: sc.bar, shape: BoxShape.circle)),
                      title: Text(p.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                      subtitle: Text(ShiftClassifier.normalizeRoleGroup(p.role), style: const TextStyle(fontSize: 11)),
                      onChanged: (v) {
                        setState(() {
                          if (v == true) {
                            _excelStaffSet.add(p.name);
                          } else {
                            _excelStaffSet.remove(p.name);
                          }
                        });
                        setM(() {});
                      },
                    );
                  }),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => Navigator.pop(c),
                    style: FilledButton.styleFrom(backgroundColor: t.accent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13)),
                    child: const Text('Filtreyi Uygula', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openExcelExportSheet(BuildContext ctx, SheetData initialSheet, List<StaffMember> initialFiltered) {
    String selectedKey = _chronoKeys.contains(_activeSheetKey) ? _activeSheetKey : (_chronoKeys.isNotEmpty ? _chronoKeys.first : '');
    SheetData currentSheet() => _sheets[selectedKey] ?? initialSheet;
    bool useCustomRange = false;
    DateTime start = DateTime.tryParse(currentSheet().dates.isNotEmpty ? currentSheet().dates.first.date : _selectedDate) ?? DateTime.now();
    DateTime end = DateTime.tryParse(currentSheet().dates.isNotEmpty ? currentSheet().dates.last.date : _selectedDate) ?? start.add(const Duration(days: 6));
    final boundaryKey = GlobalKey();

    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (c, setM) {
          final t = _theme;
          final sh = currentSheet();
          final sIso = ShiftClassifier.dateToIso(start.isBefore(end) ? start : end);
          final eIso = ShiftClassifier.dateToIso(start.isBefore(end) ? end : start);
          final dates = useCustomRange
              ? sh.dates.where((d) => d.date.compareTo(sIso) >= 0 && d.date.compareTo(eIso) <= 0).toList()
              : sh.dates;
          final staffList = sh.staff.where((p) {
            final g = ShiftClassifier.normalizeRoleGroup(p.role);
            if (_excelRole != 'TÜMÜ' && g != _excelRole) return false;
            if (_excelStaffSet.isNotEmpty && !_excelStaffSet.contains(p.name)) return false;
            return true;
          }).toList();

          return SafeArea(
            child: DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.86,
              maxChildSize: 0.96,
              builder: (_, scrollCtrl) => ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.all(14),
                children: [
                  Row(
                    children: [
                      Text('Excel Tablosu PNG Çıktı', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: t.heading)),
                      const Spacer(),
                      IconButton(onPressed: () => Navigator.pop(c), icon: const Icon(Icons.close)),
                    ],
                  ),
                  DropdownButtonFormField<String>(
                    value: _chronoKeys.contains(selectedKey) ? selectedKey : null,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Ay / Sayfa Seç',
                      filled: true,
                      fillColor: t.soft,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                    items: _chronoKeys.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setM(() {
                        selectedKey = v;
                        final ns = _sheets[v];
                        if (ns != null && ns.dates.isNotEmpty) {
                          start = DateTime.tryParse(ns.dates.first.date) ?? start;
                          end = DateTime.tryParse(ns.dates.last.date) ?? end;
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Özel Tarih Aralığı Seç', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                    value: useCustomRange,
                    onChanged: (v) => setM(() => useCustomRange = v),
                  ),
                  if (useCustomRange)
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final p = await showDatePicker(context: c, initialDate: start, firstDate: DateTime(2025), lastDate: DateTime(2028));
                              if (p != null) setM(() => start = p);
                            },
                            icon: const Icon(Icons.date_range, size: 16),
                            label: Text('Baş: ${ShiftClassifier.shortDate(ShiftClassifier.dateToIso(start))}'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final p = await showDatePicker(context: c, initialDate: end, firstDate: DateTime(2025), lastDate: DateTime(2028));
                              if (p != null) setM(() => end = p);
                            },
                            icon: const Icon(Icons.date_range, size: 16),
                            label: Text('Bit: ${ShiftClassifier.shortDate(ShiftClassifier.dateToIso(end))}'),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: RepaintBoundary(
                      key: boundaryKey,
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: t.accent, width: 2),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('BAKIMEVİ VARDİYA — EXCEL TABLOSU (${sh.title})',
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF111827))),
                            Text(
                              dates.isEmpty
                                  ? 'Seçili aralıkta gün bulunamadı'
                                  : '${ShiftClassifier.shortDate(dates.first.date)} – ${ShiftClassifier.shortDate(dates.last.date)} • ${staffList.length} personel',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF4B5563)),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const SizedBox(
                                  width: 136,
                                  child: Text('PERSONEL', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: Color(0xFF111827))),
                                ),
                                ...dates.map((d) => SizedBox(
                                      width: 42,
                                      child: Column(
                                        children: [
                                          Text(d.date.substring(8, 10), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Color(0xFF111827))),
                                          Text(ShiftClassifier.shortDay(d.dayName), style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w700, color: Color(0xFF6B7280))),
                                        ],
                                      ),
                                    )),
                              ],
                            ),
                            const SizedBox(height: 4),
                            ...staffList.map((p) {
                              final sc = deterministicStaffColor(p.name, false);
                              return Container(
                                margin: const EdgeInsets.only(bottom: 3),
                                padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 4),
                                decoration: BoxDecoration(
                                  color: sc.bg,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: sc.bar.withValues(alpha: 0.45)),
                                ),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 132,
                                      child: Row(
                                        children: [
                                          Container(width: 4, height: 20, color: sc.bar),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: sc.fg)),
                                          ),
                                        ],
                                      ),
                                    ),
                                    ...dates.map((d) {
                                      final inf = ShiftClassifier.classify(p.shifts[d.date]);
                                      final col = ResolvedTheme.resolve(AppThemePalette.pastel, AppThemeMode.light).pillColors(inf.category);
                                      return Container(
                                        width: 40,
                                        height: 20,
                                        margin: const EdgeInsets.symmetric(horizontal: 1),
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(color: col.$1, borderRadius: BorderRadius.circular(4)),
                                        child: Text(inf.short, style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: col.$2)),
                                      );
                                    }),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: dates.isEmpty
                        ? null
                        : () async {
                            final boundary = boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
                            if (boundary == null) return;
                            final image = await boundary.toImage(pixelRatio: 2.5);
                            final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
                            if (byteData == null) return;
                            final dir = await getTemporaryDirectory();
                            final file = File('${dir.path}/bakimevi_excel_${DateTime.now().millisecondsSinceEpoch}.png');
                            await file.writeAsBytes(byteData.buffer.asUint8List());
                            await Share.shareXFiles([XFile(file.path)], text: 'Bakımevi Vardiya Excel — ${sh.title}');
                          },
                    icon: const Icon(Icons.download_rounded),
                    label: const Text('Excel Tablosunu PNG Olarak Paylaş'),
                    style: FilledButton.styleFrom(backgroundColor: t.accent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================================================
  // TAB 3: RETRO GENİŞ TAKVİM YAPRAKLARI, AYLARA ÖZEL PNG PAYLAŞIM & SİSTEM ALARMI (Madde 5 & 6)
  // ============================================================================
  Widget _buildCalendarTab(BuildContext ctx) {
    final t = _theme;
    final sh = _activeSheet;
    final staff = sh?.staff ?? [];
    final names = staff.map((e) => e.name).toList();
    final activeUser = names.contains(_calendarUser) ? _calendarUser : (names.contains(_selectedUser) ? _selectedUser : (names.isNotEmpty ? names.first : ''));
    StaffMember? person;
    for (final p in staff) {
      if (p.name == activeUser) {
        person = p;
        break;
      }
    }
    final td = ShiftClassifier.todayIso();
    final monthPal = (sh != null && sh.dates.isNotEmpty)
        ? RetroMonthPalette.forIsoDate(sh.dates.first.date)
        : RetroMonthPalette.forMonth(DateTime.now().month);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 92),
      children: [
        _monthNavigatorBar(),
        const SizedBox(height: 12),
        if (sh != null && person != null)
          Builder(builder: (_) {
            final isGuard = _calendarTheme == 'guard_dogs';
            final calBorder = isGuard ? const Color(0xFFD97706) : monthPal.border;
            final calPaper = isGuard ? const Color(0xFF1E1715) : t.card;
            return Container(
              decoration: BoxDecoration(
                color: calPaper,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: calBorder, width: isGuard ? 2.0 : 1.0),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isGuard)
                    SizedBox(
                      height: 154,
                      width: double.infinity,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset('assets/cal_guard_dogs.png', fit: BoxFit.cover),
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.black.withValues(alpha: 0.12), Colors.black.withValues(alpha: 0.86)],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(color: const Color(0xFFD97706), borderRadius: BorderRadius.circular(999)),
                                      child: const Text('🐾 SERT KORUMA KÖPEKLERİ', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.black)),
                                    ),
                                    const Spacer(),
                                    GestureDetector(
                                      onTap: () {
                                        setState(() => _calendarTheme = 'classic');
                                        _savePrefs();
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(alpha: 0.55),
                                          borderRadius: BorderRadius.circular(999),
                                          border: Border.all(color: Colors.white38),
                                        ),
                                        child: const Text('Klasik', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Colors.white)),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    GestureDetector(
                                      onTap: () => _openShareScheduleSheet(ctx, activeUser),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(color: const Color(0xFFB91C1C), borderRadius: BorderRadius.circular(999)),
                                        child: const Text('PNG', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white)),
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                Text(sh.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
                                const Text(
                                  'Pitbull • Dogo Argentino • Cane Corso • Rottweiler • Doberman • Kangal',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Color(0xFFFDE68A)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                      child: Row(
                        children: [
                          Expanded(child: _sectionHeading('RETRO TAKVİM', Icons.calendar_month_rounded)),
                          OutlinedButton(
                            onPressed: () {
                              setState(() => _calendarTheme = 'guard_dogs');
                              _savePrefs();
                            },
                            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), minimumSize: Size.zero),
                            child: const Text('🐾 Köpek', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(width: 6),
                          FilledButton.icon(
                            onPressed: () => _openShareScheduleSheet(ctx, activeUser),
                            icon: const Icon(Icons.image_outlined, size: 15),
                            label: const Text('PNG', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                            style: FilledButton.styleFrom(backgroundColor: monthPal.headerBg, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
                          ),
                        ],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: isGuard ? const Color(0xFF2B211E) : t.soft,
                            borderRadius: BorderRadius.circular(12),
                            border: isGuard ? Border.all(color: calBorder.withValues(alpha: 0.45)) : null,
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: activeUser,
                              isExpanded: true,
                              dropdownColor: isGuard ? const Color(0xFF2B211E) : t.card,
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: isGuard ? const Color(0xFFFDE68A) : t.text),
                              items: staff.map((p) => DropdownMenuItem(value: p.name, child: Text('${p.name} (${ShiftClassifier.normalizeRoleGroup(p.role)})', overflow: TextOverflow.ellipsis))).toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _calendarUser = v);
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7,
                            crossAxisSpacing: 3,
                            mainAxisSpacing: 5,
                            childAspectRatio: 0.62,
                          ),
                          itemCount: sh.dates.length,
                          itemBuilder: (_, i) {
                            final d = sh.dates[i];
                            final inf = ShiftClassifier.classify(person!.shifts[d.date]);
                            final col = ResolvedTheme.resolve(_themePalette, AppThemeMode.light).pillColors(inf.category);
                            final isSel = d.date == _selectedDate;
                            final isTd = d.date == td;
                            final isH = ShiftClassifier.holidayName(d.date, sh) != null;
                            final isW = ShiftClassifier.isWeekend(d);
                            final leafPal = RetroMonthPalette.forIsoDate(d.date);
                            final topColor = isTd ? const Color(0xFFCA8A04) : (isH ? const Color(0xFFB91C1C) : (isW ? const Color(0xFFD97706) : (isGuard ? const Color(0xFF7F1D1D) : leafPal.headerBg)));

                            return InkWell(
                              onTap: () => setState(() => _selectedDate = d.date),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isTd ? const Color(0xFFFEF9C3) : (isGuard ? const Color(0xFF2B211E) : leafPal.paperBg),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isSel ? (isGuard ? const Color(0xFFF59E0B) : t.accent) : (isTd ? t.todayBorder : calBorder.withValues(alpha: 0.65)),
                                    width: isSel ? 2.2 : (isTd ? 1.8 : 1.0),
                                  ),
                                  boxShadow: [
                                    BoxShadow(color: Colors.black.withValues(alpha: 0.10), blurRadius: 2, offset: const Offset(0, 1)),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(vertical: 2.5, horizontal: 2),
                                      decoration: BoxDecoration(
                                        color: topColor,
                                        borderRadius: const BorderRadius.vertical(top: Radius.circular(7)),
                                      ),
                                      child: Center(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            isTd ? 'BUGÜN' : ShiftClassifier.shortDay(d.dayName).toUpperCase(),
                                            style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900, color: Colors.white),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                          children: [
                                            Text(
                                              d.date.substring(8, 10),
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w900,
                                                color: isH ? const Color(0xFFEF4444) : (isTd ? const Color(0xFF111827) : (isGuard ? Colors.white : const Color(0xFF111827))),
                                                height: 1.0,
                                              ),
                                            ),
                                            Container(
                                              width: double.infinity,
                                              padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 1),
                                              decoration: BoxDecoration(color: col.$1, borderRadius: BorderRadius.circular(5)),
                                              child: Column(
                                                children: [
                                                  FittedBox(
                                                    fit: BoxFit.scaleDown,
                                                    child: Text(inf.line1, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: col.$2)),
                                                  ),
                                                  if (inf.line2.isNotEmpty)
                                                    FittedBox(
                                                      fit: BoxFit.scaleDown,
                                                      child: Text(inf.line2, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: col.$2)),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: _sectionHeading('VARDİYA ALARMLARI', Icons.alarm_rounded)),
                    FilledButton.icon(
                      onPressed: () => _openAlarmEditor(ctx, null),
                      icon: const Icon(Icons.add_alarm, size: 16),
                      label: const Text('Alarm Kur', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                      style: FilledButton.styleFrom(backgroundColor: t.accent, foregroundColor: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Uygulamadan kurulan alarmlar Android sistem alarm kanalına tam zamanlı işlenir.',
                    style: TextStyle(fontSize: 12.5, color: t.muted)),
                const SizedBox(height: 10),
                ..._alarms.map((a) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: t.soft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: a.enabled ? t.accent.withValues(alpha: 0.4) : t.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(a.formatted, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: t.heading)),
                                Text(a.label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: t.text)),
                              ],
                            ),
                          ),
                          if (a.isAppManaged) ...[
                            IconButton(
                              onPressed: () => _openAlarmEditor(ctx, a),
                              icon: Icon(Icons.edit_rounded, size: 20, color: t.accent),
                              tooltip: 'Düzenle',
                            ),
                            Switch(value: a.enabled, onChanged: (_) => _toggleAlarm(a.id)),
                            IconButton(
                              onPressed: () => _deleteAlarm(a.id),
                              icon: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 21),
                            ),
                          ],
                        ],
                      ),
                    )),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openAlarmEditor(BuildContext ctx, CustomAlarm? existing) async {
    TimeOfDay picked = existing != null ? TimeOfDay(hour: existing.hour, minute: existing.minute) : const TimeOfDay(hour: 7, minute: 0);
    final ctrl = TextEditingController(text: existing?.label ?? '');
    await showDialog(
      context: ctx,
      builder: (dCtx) => StatefulBuilder(
        builder: (c, setD) => AlertDialog(
          title: Text(existing == null ? 'Yeni Sistem Alarmı Kur' : 'Vardiya Alarmını Düzenle'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Saat: ${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}', style: const TextStyle(fontWeight: FontWeight.w800)),
                trailing: TextButton(
                  onPressed: () async {
                    final res = await showTimePicker(context: c, initialTime: picked);
                    if (res != null) setD(() => picked = res);
                  },
                  child: const Text('Seç'),
                ),
              ),
              TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Alarm Notu')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('İptal')),
            FilledButton(
              onPressed: () {
                if (existing == null) {
                  _addAlarm(picked.hour, picked.minute, ctrl.text);
                } else {
                  _updateAlarm(existing.id, picked.hour, picked.minute, ctrl.text);
                }
                Navigator.pop(dCtx);
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }

  void _openShareScheduleSheet(BuildContext ctx, String userName) {
    final sh = _activeSheet;
    DateTime start = DateTime.tryParse(_selectedDate) ?? DateTime.now();
    DateTime end = start.add(const Duration(days: 6));
    if (sh != null && sh.dates.isNotEmpty) {
      start = DateTime.tryParse(sh.dates.first.date) ?? start;
      end = DateTime.tryParse(sh.dates.last.date) ?? end;
    }
    ShareRangePreset preset = ShareRangePreset.month;
    final boundaryKey = GlobalKey();

    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (c, setM) {
          final items = _collectShiftsRange(userName, start, end);
          final workCnt = items.where((i) => i.info.category == ShiftCategory.day || i.info.category == ShiftCategory.night || i.info.category == ShiftCategory.field).length;
          final hrs = items.fold<double>(0, (a, b) => a + b.info.hours).round();
          final offCnt = items.where((i) => i.info.category == ShiftCategory.leave || i.info.category == ShiftCategory.report).length;
          final retroPal = items.isNotEmpty ? RetroMonthPalette.forIsoDate(items.first.date) : RetroMonthPalette.forMonth(start.month);

          void applyPreset(ShareRangePreset p) {
            preset = p;
            if (p == ShareRangePreset.week && sh != null) {
              final sl = sh.dates.skip(_weekStartIdx).take(7).toList();
              if (sl.isNotEmpty) {
                start = DateTime.tryParse(sl.first.date) ?? start;
                end = DateTime.tryParse(sl.last.date) ?? end;
              }
            } else if (p == ShareRangePreset.month && sh != null && sh.dates.isNotEmpty) {
              start = DateTime.tryParse(sh.dates.first.date) ?? start;
              end = DateTime.tryParse(sh.dates.last.date) ?? end;
            }
            setM(() {});
          }

          return SafeArea(
            child: DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.88,
              maxChildSize: 0.96,
              builder: (_, scrollCtrl) => ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.all(14),
                children: [
                  Row(
                    children: [
                      const Text('Retro Takvim PNG Çıktı', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900)),
                      const Spacer(),
                      IconButton(onPressed: () => Navigator.pop(c), icon: const Icon(Icons.close)),
                    ],
                  ),
                  SegmentedButton<ShareRangePreset>(
                    segments: const [
                      ButtonSegment(value: ShareRangePreset.week, label: Text('Haftalık')),
                      ButtonSegment(value: ShareRangePreset.month, label: Text('Aylık')),
                      ButtonSegment(value: ShareRangePreset.custom, label: Text('Özel Aralık')),
                    ],
                    selected: {preset},
                    onSelectionChanged: (s) => applyPreset(s.first),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(context: c, initialDate: start, firstDate: DateTime(2025), lastDate: DateTime(2028));
                            if (picked != null) {
                              setM(() {
                                preset = ShareRangePreset.custom;
                                start = picked;
                              });
                            }
                          },
                          icon: const Icon(Icons.date_range, size: 16),
                          label: Text('Baş: ${ShiftClassifier.shortDate(ShiftClassifier.dateToIso(start))}'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(context: c, initialDate: end, firstDate: DateTime(2025), lastDate: DateTime(2028));
                            if (picked != null) {
                              setM(() {
                                preset = ShareRangePreset.custom;
                                end = picked;
                              });
                            }
                          },
                          icon: const Icon(Icons.date_range, size: 16),
                          label: Text('Bit: ${ShiftClassifier.shortDate(ShiftClassifier.dateToIso(end))}'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  RepaintBoundary(
                    key: boundaryKey,
                    child: Container(
                      decoration: BoxDecoration(
                        color: retroPal.paperBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: retroPal.headerBg, width: 2.2),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: retroPal.headerBg,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                            ),
                            child: Row(
                              children: [
                                ClipRRect(borderRadius: BorderRadius.circular(9), child: Image.asset(_activeLogoAsset, width: 38, height: 38, fit: BoxFit.cover)),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('BAKIMEVİ VARDİYA • RETRO TAKVİM', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.white70)),
                                      Text(userName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.white)),
                                      Text('${ShiftClassifier.shortDate(ShiftClassifier.dateToIso(start))} – ${ShiftClassifier.shortDate(ShiftClassifier.dateToIso(end))} (${items.length} gün)',
                                          style: const TextStyle(fontSize: 11, color: Colors.white70)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(color: retroPal.badgeBg, borderRadius: BorderRadius.circular(10)),
                                        child: Column(
                                          children: [
                                            Text('Çalışma', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: retroPal.accent)),
                                            Text('$workCnt gün', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: retroPal.headerBg)),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(color: retroPal.badgeBg, borderRadius: BorderRadius.circular(10)),
                                        child: Column(
                                          children: [
                                            Text('Toplam Saat', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: retroPal.accent)),
                                            Text('$hrs sa', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: retroPal.headerBg)),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(color: retroPal.badgeBg, borderRadius: BorderRadius.circular(10)),
                                        child: Column(
                                          children: [
                                            Text('İzin / Tatil', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: retroPal.accent)),
                                            Text('$offCnt gün', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: retroPal.headerBg)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 5,
                                    crossAxisSpacing: 5,
                                    mainAxisSpacing: 5,
                                    childAspectRatio: 0.78,
                                  ),
                                  itemCount: items.length,
                                  itemBuilder: (_, i) {
                                    final it = items[i];
                                    final lp = RetroMonthPalette.forIsoDate(it.date);
                                    final pill = ResolvedTheme.resolve(AppThemePalette.pastel, AppThemeMode.light).pillColors(it.info.category);
                                    final topC = it.holidayName != null ? const Color(0xFFB91C1C) : (it.isWeekend ? const Color(0xFFD97706) : lp.headerBg);
                                    return Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: lp.border.withValues(alpha: 0.7)),
                                      ),
                                      child: Column(
                                        children: [
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.symmetric(vertical: 2),
                                            decoration: BoxDecoration(color: topC, borderRadius: const BorderRadius.vertical(top: Radius.circular(6))),
                                            alignment: Alignment.center,
                                            child: Text(ShiftClassifier.shortDay(it.dayName), style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Colors.white)),
                                          ),
                                          Expanded(
                                            child: Padding(
                                              padding: const EdgeInsets.all(2),
                                              child: Column(
                                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                                children: [
                                                  Text(it.date.substring(8, 10), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF111827))),
                                                  Container(
                                                    width: double.infinity,
                                                    padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
                                                    decoration: BoxDecoration(color: pill.$1, borderRadius: BorderRadius.circular(4)),
                                                    child: Column(
                                                      children: [
                                                        FittedBox(fit: BoxFit.scaleDown, child: Text(it.info.line1, style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900, color: pill.$2))),
                                                        if (it.info.line2.isNotEmpty)
                                                          FittedBox(fit: BoxFit.scaleDown, child: Text(it.info.line2, style: TextStyle(fontSize: 7.5, fontWeight: FontWeight.w800, color: pill.$2))),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () async {
                      final boundary = boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
                      if (boundary == null) return;
                      final image = await boundary.toImage(pixelRatio: 3.0);
                      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
                      if (byteData == null) return;
                      final dir = await getTemporaryDirectory();
                      final file = File('${dir.path}/bakimevi_retro_takvim_${DateTime.now().millisecondsSinceEpoch}.png');
                      await file.writeAsBytes(byteData.buffer.asUint8List());
                      await Share.shareXFiles([XFile(file.path)], text: 'Bakımevi Vardiya — $userName');
                    },
                    icon: const Icon(Icons.share_rounded),
                    label: const Text('Retro Takvimi PNG Olarak Paylaş'),
                    style: FilledButton.styleFrom(backgroundColor: retroPal.headerBg, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================================================
  // TAB 4: PROFİL & AYARLAR (Madde 8: Kilitli Linkler, Madde 9: Minimal 7 Tema + Eskişehirspor, Madde 12: 4 Hayvan Asistan)
  // ============================================================================
  Widget _buildSettingsTab(BuildContext ctx) {
    final t = _theme;
    final users = _allUsers;

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 92),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionHeading('KULLANICI PROFİLİ', Icons.person_rounded),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: users.contains(_selectedUser) ? _selectedUser : (users.isNotEmpty ? users.first : null),
                  isExpanded: true,
                  decoration: InputDecoration(filled: true, fillColor: t.soft, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
                  items: users.map((u) => DropdownMenuItem(value: u, child: Text(u, style: const TextStyle(fontWeight: FontWeight.w700)))).toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _selectedUser = v;
                        _calendarUser = v;
                      });
                      _savePrefs();
                    }
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionHeading('UYGULAMA LOGOSU (3 SEÇENEK)', Icons.auto_awesome_mosaic_rounded),
                const SizedBox(height: 10),
                Row(
                  children: _appLogos.map((item) {
                    final id = item['id']!;
                    final sel = _selectedLogo == id;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            setState(() => _selectedLogo = id);
                            _savePrefs();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                            decoration: BoxDecoration(
                              color: sel ? t.accent.withOpacity(0.14) : t.soft,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: sel ? t.accent : t.muted.withOpacity(0.18), width: sel ? 2 : 1),
                            ),
                            child: Column(
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.asset(item['asset']!, width: 60, height: 60, fit: BoxFit.cover),
                                    ),
                                    if (sel)
                                      Positioned(
                                        right: -4,
                                        top: -4,
                                        child: Container(
                                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                          child: Icon(Icons.check_circle_rounded, size: 18, color: t.accent),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item['name']!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: sel ? t.accent : t.text),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: _sectionHeading('HAYVAN ASİSTANI', Icons.pets_rounded)),
                    Switch(
                      value: _petEnabled,
                      onChanged: (v) {
                        setState(() => _petEnabled = v);
                        _savePrefs();
                      },
                    ),
                  ],
                ),
                Text('Seçtiğin dostun ekranda dolaşır, tek dokunuşta oynar, çift dokunuşta sorularını yanıtlar.',
                    style: TextStyle(fontSize: 12, color: t.muted)),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1.28,
                  ),
                  itemCount: PetAssistantId.values.length,
                  itemBuilder: (_, i) {
                    final pet = PetAssistantId.values[i];
                    final sel = _selectedPet == pet;
                    return InkWell(
                      onTap: () {
                        setState(() {
                          _selectedPet = pet;
                          _petNotification = 'Merhaba! Ben ${pet.displayName}!';
                        });
                        _savePrefs();
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: sel ? t.accent.withValues(alpha: t.isDark ? 0.24 : 0.14) : t.soft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: sel ? t.accent : t.cardBorder, width: sel ? 2.2 : 1),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Expanded(child: Image.asset(pet.assetPath, fit: BoxFit.contain)),
                            const SizedBox(height: 4),
                            Text(pet.displayName, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: t.heading)),
                            Text(pet.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: t.muted)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _openPetChatSheet(ctx),
                    icon: const Icon(Icons.chat_rounded, size: 17),
                    label: Text('${_selectedPet.displayName} ile Soru-Cevap Aç'),
                    style: FilledButton.styleFrom(backgroundColor: t.accent, foregroundColor: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: _sectionHeading('TEMALAR (7 × 2)', Icons.palette_rounded)),
                    SegmentedButton<AppThemeMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: AppThemeMode.light, icon: Icon(Icons.light_mode, size: 15), label: Text('Açık', style: TextStyle(fontSize: 11.5))),
                        ButtonSegment(value: AppThemeMode.dark, icon: Icon(Icons.dark_mode, size: 15), label: Text('Koyu', style: TextStyle(fontSize: 11.5))),
                      ],
                      selected: {_themeMode},
                      onSelectionChanged: (s) {
                        setState(() => _themeMode = s.first);
                        _savePrefs();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 62,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: AppThemePalette.values.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final pal = AppThemePalette.values[i];
                      final prev = ResolvedTheme.resolve(pal, _themeMode);
                      final active = _themePalette == pal;
                      return InkWell(
                        onTap: () {
                          setState(() => _themePalette = pal);
                          _savePrefs();
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                          decoration: BoxDecoration(
                            color: active ? t.accent.withValues(alpha: t.isDark ? 0.25 : 0.14) : t.soft,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: active ? t.accent : t.cardBorder, width: active ? 2.2 : 1),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _swatch(prev.bg),
                                  const SizedBox(width: 3),
                                  _swatch(prev.accent),
                                  const SizedBox(width: 3),
                                  _swatch(prev.secondaryAccent),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Text(
                                ResolvedTheme.paletteName(pal),
                                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: active ? t.heading : t.text),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: _sectionHeading('E-TABLO BAĞLANTISI', Icons.link_rounded)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: (_urlsLocked ? Colors.green : Colors.orange).withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_urlsLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
                              size: 13, color: _urlsLocked ? Colors.green : Colors.orange),
                          const SizedBox(width: 4),
                          Text(_urlsLocked ? 'Kilitli' : 'Düzenleme Açık',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _urlsLocked ? Colors.green : Colors.orange)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _urlCtrl,
                  readOnly: _urlsLocked,
                  decoration: InputDecoration(
                    labelText: 'Google E-Tablo Linki',
                    filled: true,
                    fillColor: t.soft,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _gasCtrl,
                  readOnly: _urlsLocked,
                  decoration: InputDecoration(
                    labelText: 'Apps Script URL',
                    filled: true,
                    fillColor: t.soft,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                if (_urlFeedback.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(_urlFeedback, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: t.accent)),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _urlsLocked
                          ? OutlinedButton.icon(
                              onPressed: () => setState(() {
                                _urlsLocked = false;
                                _urlFeedback = 'Kilit açıldı. Linkleri düzenleyip tekrar kilitleyebilirsiniz.';
                              }),
                              icon: const Icon(Icons.lock_open_rounded, size: 17),
                              label: const Text('Kilidi Aç / Düzenle'),
                            )
                          : FilledButton.icon(
                              onPressed: _saveAndLockUrls,
                              icon: const Icon(Icons.lock_rounded, size: 17),
                              label: const Text('Kaydet ve Kilitle'),
                              style: FilledButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                            ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: _isSyncing ? null : _syncNow,
                      icon: const Icon(Icons.refresh_rounded, size: 17),
                      label: const Text('Güncelle'),
                      style: FilledButton.styleFrom(backgroundColor: t.accent, foregroundColor: Colors.white),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _swatch(Color c) => Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: Colors.grey.withValues(alpha: 0.45))),
      );
}
