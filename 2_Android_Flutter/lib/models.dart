import 'package:flutter/material.dart';

class DateEntry {
  final String date;
  final String dayName;
  DateEntry({required this.date, required this.dayName});
  factory DateEntry.fromJson(Map<String, dynamic> j) =>
      DateEntry(date: (j['date'] ?? '').toString(), dayName: (j['dayName'] ?? '').toString());
}

class StaffMember {
  final String name;
  final String role;
  final Map<String, String> shifts;
  StaffMember({required this.name, required this.role, required this.shifts});
  factory StaffMember.fromJson(Map<String, dynamic> j) {
    final raw = (j['shifts'] as Map?) ?? {};
    return StaffMember(
      name: (j['name'] ?? '').toString(),
      role: (j['role'] ?? '').toString(),
      shifts: raw.map((k, v) => MapEntry(k.toString(), v.toString())),
    );
  }
}

class SheetData {
  final String title;
  final List<DateEntry> dates;
  final List<StaffMember> staff;
  final Map<String, String> icapci;
  SheetData({required this.title, required this.dates, required this.staff, required this.icapci});

  factory SheetData.fromJson(Map<String, dynamic> j) {
    final rawIcap = (j['icapci'] as Map?) ?? {};
    return SheetData(
      title: (j['title'] ?? '').toString(),
      dates: ((j['dates'] as List?) ?? []).map((e) => DateEntry.fromJson(Map<String, dynamic>.from(e))).toList(),
      staff: ((j['staff'] as List?) ?? []).map((e) => StaffMember.fromJson(Map<String, dynamic>.from(e))).toList(),
      icapci: rawIcap.map((k, v) => MapEntry(k.toString(), v.toString())),
    );
  }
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
  const ShiftInfo(
    this.category,
    this.label,
    this.short,
    this.line1,
    this.line2,
    this.hours,
    this.startMinutes, {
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

class CustomAlarm {
  final String id;
  final int hour;
  final int minute;
  final String label;
  bool enabled;

  CustomAlarm({required this.id, required this.hour, required this.minute, required this.label, this.enabled = true});

  String get formatted => '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {'id': id, 'hour': hour, 'minute': minute, 'label': label, 'enabled': enabled};

  factory CustomAlarm.fromJson(Map<String, dynamic> j) => CustomAlarm(
        id: (j['id'] ?? '').toString(),
        hour: (j['hour'] as num?)?.toInt() ?? 7,
        minute: (j['minute'] as num?)?.toInt() ?? 0,
        label: (j['label'] ?? 'Vardiya Alarmı').toString(),
        enabled: j['enabled'] == true,
      );
}

class AppThemePalette {
  final String id;
  final String name;
  final String subtitle;
  final bool isDark;
  final Color bg;
  final Color card;
  final Color soft;
  final Color text;
  final Color muted;
  final Color accent;
  final Color heading;

  const AppThemePalette({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.isDark,
    required this.bg,
    required this.card,
    required this.soft,
    required this.text,
    required this.muted,
    required this.accent,
    required this.heading,
  });

  (Color bg, Color fg) pill(ShiftCategory c) {
    if (isDark) {
      return switch (c) {
        ShiftCategory.day => (const Color(0x47F59E0B), const Color(0xFFFDE68A)),
        ShiftCategory.night => (const Color(0x52818CF8), const Color(0xFFE0E7FF)),
        ShiftCategory.leave => (const Color(0x4210B981), const Color(0xFF6EE7B7)),
        ShiftCategory.report => (const Color(0x4AF43F5E), const Color(0xFFFDA4AF)),
        ShiftCategory.field => (const Color(0x4A06B6D4), const Color(0xFF67E8F9)),
        ShiftCategory.empty => (const Color(0x2894A3B8), muted),
      };
    } else {
      return switch (c) {
        ShiftCategory.day => (const Color(0xFFFEF3C7), const Color(0xFF92400E)),
        ShiftCategory.night => (const Color(0xFFE0E7FF), const Color(0xFF3730A3)),
        ShiftCategory.leave => (const Color(0xFFD1FAE5), const Color(0xFF065F46)),
        ShiftCategory.report => (const Color(0xFFFFE4E6), const Color(0xFFBE123C)),
        ShiftCategory.field => (const Color(0xFFCFFAFE), const Color(0xFF155E75)),
        ShiftCategory.empty => (const Color(0xFFE2E8F0), const Color(0xFF64748B)),
      };
    }
  }
}

const List<AppThemePalette> kAppThemes = [
  AppThemePalette(
    id: 'doga', name: 'Bakımevi Doğa', subtitle: 'Ferah açık yeşil', isDark: false,
    bg: Color(0xFFF4F7F5), card: Color(0xFFFFFFFF), soft: Color(0xFFEEF3F0),
    text: Color(0xFF0F172A), muted: Color(0xFF52635B), accent: Color(0xFF059669),
    heading: Color(0xFF047857),
  ),
  AppThemePalette(
    id: 'gece', name: 'Gece Nöbeti', subtitle: 'Koyu gece modu', isDark: true,
    bg: Color(0xFF0B1120), card: Color(0xFF131C31), soft: Color(0xFF1C2842),
    text: Color(0xFFF1F5F9), muted: Color(0xFF94A3B8), accent: Color(0xFF6366F1),
    heading: Color(0xFFA5B4FC),
  ),
  AppThemePalette(
    id: 'cam', name: 'Okyanus Cam', subtitle: 'Turkuaz cam stil', isDark: true,
    bg: Color(0xFF062129), card: Color(0xFF0F3A45), soft: Color(0xFF145260),
    text: Color(0xFFECFEFF), muted: Color(0xFF99D5D9), accent: Color(0xFF14B8A6),
    heading: Color(0xFF5EEAD4),
  ),
  AppThemePalette(
    id: 'defter', name: 'Sıcak Defter', subtitle: 'Krem defter tonu', isDark: false,
    bg: Color(0xFFF6F1E7), card: Color(0xFFFFFDF9), soft: Color(0xFFEFE7D8),
    text: Color(0xFF2D241B), muted: Color(0xFF746453), accent: Color(0xFFD95D39),
    heading: Color(0xFFC2410C),
  ),
];

ShiftInfo classifyShift(String? raw) {
  final t = (raw ?? '').trim();
  final code = t.toUpperCase();
  if (code.isEmpty) return const ShiftInfo(ShiftCategory.empty, 'Kayıt Yok', '—', '—', '', 0, null);
  if (code == 'H.İ' || code == 'H.I') return const ShiftInfo(ShiftCategory.leave, 'Haftalık İzin', 'H.İ', 'H.İ', 'İzin', 0, null);
  if (code == 'Y.İ' || code == 'Y.I') return const ShiftInfo(ShiftCategory.leave, 'Yıllık İzin', 'Y.İ', 'Y.İ', 'İzin', 0, null);
  if (code == 'R' || code == 'R.') return const ShiftInfo(ShiftCategory.report, 'İzinli / Yok', 'İzinli', 'İzinli', 'Yok', 0, null);
  if (code == 'R.T') return const ShiftInfo(ShiftCategory.leave, 'Resmi Tatil', 'R.T', 'R.T', 'Tatil', 0, null);
  if (code == 'İ.İ' || code == 'I.I') return const ShiftInfo(ShiftCategory.leave, 'İdari İzin', 'İ.İ', 'İ.İ', 'İzin', 0, null);
  if (code == 'M.İ' || code == 'M.I') return const ShiftInfo(ShiftCategory.leave, 'Mazeret İzni', 'M.İ', 'M.İ', 'İzin', 0, null);

  final rx = RegExp(r'(\d{1,2})[:.](\d{2})\s*[\/\-]\s*(\d{1,2})[:.](\d{2})');
  final m = rx.firstMatch(code);
  if (m != null) {
    final sh = int.parse(m.group(1)!);
    final sm = int.parse(m.group(2)!);
    final eh = int.parse(m.group(3)!);
    final em = int.parse(m.group(4)!);
    final sMin = sh * 60 + sm;
    final eMin = eh * 60 + em;
    final crosses = eMin <= sMin;
    double diff = (eh + em / 60.0) - (sh + sm / 60.0);
    if (diff <= 0) diff += 24.0;
    final isNight = sh >= 17 || sh < 6;
    final sStr = '${sh.toString().padLeft(2, '0')}:${sm.toString().padLeft(2, '0')}';
    final eStr = '${eh.toString().padLeft(2, '0')}:${em.toString().padLeft(2, '0')}';
    final short = '${sh.toString().padLeft(2, '0')}-${eh.toString().padLeft(2, '0')}';
    final label = '${isNight ? 'Gece' : 'Gündüz'} $sStr–$eStr';
    return ShiftInfo(
      isNight ? ShiftCategory.night : ShiftCategory.day,
      label,
      short,
      sStr,
      eStr,
      diff,
      sMin,
      endMinutes: eMin,
      crossesMidnight: crosses,
    );
  }
  final s = t.length > 7 ? t.substring(0, 7) : t;
  return ShiftInfo(ShiftCategory.field, 'Saha: $t', s, s, 'Saha', 9, 480, endMinutes: 1020);
}

String _formatDiffMinutes(int mins) {
  final safe = mins < 0 ? 0 : mins;
  final h = safe ~/ 60;
  final m = safe % 60;
  if (h > 0 && m > 0) return '$h sa $m dk';
  if (h > 0) return '$h saat';
  return '$m dk';
}

/// Saatlik (dakika hassasiyetli) canlı vardiya durumunu hesaplar.
/// Gece nöbetinden çıkan personel 08:00'e kadar aktif nöbette görünür;
/// 08:00'den sonra bugünkü güncel programa (çalışma veya izin) geçer.
LiveShiftStatus computeLiveShiftStatus({
  required DateTime now,
  required Map<String, SheetData> sheets,
  required String userName,
}) {
  String isoOf(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String? rawShiftFor(String iso) {
    for (final sh in sheets.values) {
      if (sh.dates.any((d) => d.date == iso)) {
        final p = sh.staff.where((e) => e.name == userName).firstOrNull;
        if (p != null) return p.shifts[iso];
      }
    }
    return null;
  }

  final todayIso = isoOf(now);
  final yestIso = isoOf(now.subtract(const Duration(days: 1)));
  final tomIso = isoOf(now.add(const Duration(days: 1)));
  final nowMin = now.hour * 60 + now.minute;
  final nowStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

  final yestShift = classifyShift(rawShiftFor(yestIso));
  final todayShift = classifyShift(rawShiftFor(todayIso));
  final tomShift = classifyShift(rawShiftFor(tomIso));

  // 1. Dün gece nöbeti varsa ve şu an bitiş saatinden (örn. 08:00) önceyse: hala aktif çalışıyor!
  if (yestShift.crossesMidnight && yestShift.endMinutes != null && nowMin < yestShift.endMinutes!) {
    final rem = yestShift.endMinutes! - nowMin;
    return LiveShiftStatus(
      badge: 'CANLI • $nowStr • AKTİF NÖBET',
      headline: '${yestShift.label} (Devam Ediyor)',
      detail: 'Bitişe ${_formatDiffMinutes(rem)} kaldı • 08:00 sonrası: ${todayShift.label}',
      isActiveNow: true,
      category: ShiftCategory.night,
    );
  }

  // 2. Bugün izinli / tatil / raporlu ise (08:00 sonrası veya gece devri bittikten sonra):
  if (todayShift.category == ShiftCategory.leave || todayShift.category == ShiftCategory.report) {
    if (nowMin < 480) {
      // 08:00 öncesi gün devri bekleniyor
      final rem = 480 - nowMin;
      return LiveShiftStatus(
        badge: 'CANLI • $nowStr • 08:00 DEVİR',
        headline: '${todayShift.label} (08:00 sonrası)',
        detail: '08:00 geçişine ${_formatDiffMinutes(rem)} kaldı • Yarın: ${tomShift.label}',
        isActiveNow: false,
        category: todayShift.category,
      );
    }
    return LiveShiftStatus(
      badge: 'CANLI • $nowStr • GÜNCEL DURUM',
      headline: '${todayShift.label} (08:00 itibarıyla)',
      detail: 'Bugün aktif mesai yok • Yarın: ${tomShift.label}',
      isActiveNow: false,
      category: todayShift.category,
    );
  }

  // 3. Bugün çalışma vardiyası varsa (Gündüz / Gece / Saha):
  if (todayShift.startMinutes != null && todayShift.endMinutes != null) {
    final s = todayShift.startMinutes!;
    final e = todayShift.crossesMidnight ? todayShift.endMinutes! + 1440 : todayShift.endMinutes!;
    if (nowMin >= s && nowMin < e) {
      final rem = e - nowMin;
      return LiveShiftStatus(
        badge: 'CANLI • $nowStr • AKTİF ÇALIŞMA',
        headline: '${todayShift.label} (Şu An Mesai)',
        detail: 'Vardiya bitimine ${_formatDiffMinutes(rem)} kaldı (${todayShift.line2})',
        isActiveNow: true,
        category: todayShift.category,
      );
    } else if (nowMin < s) {
      final rem = s - nowMin;
      return LiveShiftStatus(
        badge: 'CANLI • $nowStr • SIRADAKİ',
        headline: '${todayShift.label} (Bugün)',
        detail: 'Başlangıca ${_formatDiffMinutes(rem)} kaldı (${todayShift.line1})',
        isActiveNow: false,
        category: todayShift.category,
      );
    } else {
      return LiveShiftStatus(
        badge: 'CANLI • $nowStr • TAMAMLANDI',
        headline: '${todayShift.label} (Bitti)',
        detail: 'Bugünkü mesai tamamlandı • Yarın: ${tomShift.label}',
        isActiveNow: false,
        category: ShiftCategory.leave,
      );
    }
  }

  return LiveShiftStatus(
    badge: 'CANLI • $nowStr',
    headline: todayShift.label,
    detail: 'Yarın: ${tomShift.label}',
    isActiveNow: false,
    category: todayShift.category,
  );
}

String normalizeRoleGroup(String rawRole) {
  final r = rawRole.trim().toUpperCase();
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

double roleBaseHue(String roleGroup) {
  switch (roleGroup) {
    case 'BAKIMEVİ SORUMLUSU': return 42.0;
    case 'VETERİNER HEKİM': return 212.0;
    case 'VETERİNER TEKNİKERİ': return 188.0;
    case 'EKİP BAŞI': return 162.0;
    case 'BAKIM PERSONELİ': return 132.0;
    case 'GECE BAKIM': return 256.0;
    case 'GECE TOPLAMA': return 22.0;
    case 'TEMİZLİK': return 336.0;
    case 'SANTRAL': return 288.0;
    case 'BÜRO PERSONELİ': return 198.0;
    default: return 86.0;
  }
}

Color roleDotColor(String roleGroup, bool isDark) {
  final h = roleBaseHue(roleGroup);
  return HSLColor.fromAHSL(1.0, h, isDark ? 0.72 : 0.68, isDark ? 0.62 : 0.44).toColor();
}

Color staffRowBgColor(String roleGroup, int indexInGroup, int groupCount, bool isDark) {
  final baseHue = roleBaseHue(roleGroup);
  final t = groupCount <= 1 ? 0.5 : (indexInGroup / (groupCount - 1)).clamp(0.0, 1.0);
  final hue = (baseHue + (t - 0.5) * 24.0 + 360.0) % 360.0;
  final sat = isDark ? (0.42 + (indexInGroup % 3) * 0.12) : (0.52 + (indexInGroup % 3) * 0.14);
  final light = isDark ? (0.17 + t * 0.13) : (0.93 - t * 0.11);
  return HSLColor.fromAHSL(1.0, hue, sat.clamp(0.3, 0.85), light.clamp(0.14, 0.95)).toColor();
}

Color staffRowAccentBar(String roleGroup, int indexInGroup, int groupCount, bool isDark) {
  final baseHue = roleBaseHue(roleGroup);
  final t = groupCount <= 1 ? 0.5 : (indexInGroup / (groupCount - 1)).clamp(0.0, 1.0);
  final hue = (baseHue + (t - 0.5) * 24.0 + 360.0) % 360.0;
  return HSLColor.fromAHSL(1.0, hue, 0.75, isDark ? 0.62 : 0.45).toColor();
}

/// Miladi Takvim — Türkiye Sabit Milli Bayramları ve Resmi Tatilleri (AA-GG)
const Map<String, String> kTurkeyFixedHolidays = {
  '01-01': 'Yılbaşı (Resmi Tatil)',
  '04-23': '23 Nisan Ulusal Egemenlik ve Çocuk Bayramı',
  '05-01': '1 Mayıs Emek ve Dayanışma Günü',
  '05-19': '19 Mayıs Atatürk\'ü Anma, Gençlik ve Spor Bayramı',
  '07-15': '15 Temmuz Demokrasi ve Millî Birlik Günü',
  '08-30': '30 Ağustos Zafer Bayramı',
  '10-28': 'Cumhuriyet Bayramı Arifesi (Yarım Gün)',
  '10-29': '29 Ekim Cumhuriyet Bayramı',
};

/// Miladi Takvim — 2026 ve 2027 Dini Bayramlar (YYYY-AA-GG)
const Map<String, String> kTurkeyDatedHolidays = {
  // 2026
  '2026-03-19': 'Ramazan Bayramı Arifesi (Yarım Gün)',
  '2026-03-20': 'Ramazan Bayramı 1. Gün',
  '2026-03-21': 'Ramazan Bayramı 2. Gün',
  '2026-03-22': 'Ramazan Bayramı 3. Gün',
  '2026-05-26': 'Kurban Bayramı Arifesi (Yarım Gün)',
  '2026-05-27': 'Kurban Bayramı 1. Gün',
  '2026-05-28': 'Kurban Bayramı 2. Gün',
  '2026-05-29': 'Kurban Bayramı 3. Gün',
  '2026-05-30': 'Kurban Bayramı 4. Gün',
  // 2027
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

String? holidayNameFor(String isoDate, [SheetData? sheet]) {
  if (kTurkeyDatedHolidays.containsKey(isoDate)) return kTurkeyDatedHolidays[isoDate];
  if (isoDate.length >= 10) {
    final md = isoDate.substring(5, 10);
    if (kTurkeyFixedHolidays.containsKey(md)) return kTurkeyFixedHolidays[md];
  }
  if (sheet != null) {
    int rtCount = 0;
    for (final p in sheet.staff) {
      final v = (p.shifts[isoDate] ?? '').trim().toUpperCase();
      if (v == 'R.T') rtCount++;
      if (rtCount >= 2) return 'Resmi Tatil (R.T)';
    }
  }
  return null;
}

bool isWeekendDate(DateEntry d) {
  final dn = d.dayName.trim().toUpperCase();
  if (dn.contains('CUMARTES') || dn == 'PAZAR') return true;
  final dt = DateTime.tryParse(d.date);
  if (dt != null) return dt.weekday == DateTime.saturday || dt.weekday == DateTime.sunday;
  return false;
}

bool isOfficialHoliday(DateEntry d, SheetData sheet) {
  return holidayNameFor(d.date, sheet) != null;
}

String todayIsoString() {
  final now = DateTime.now();
  return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
}

String shortDayTr(String dayName) {
  switch (dayName.trim().toUpperCase()) {
    case 'PAZARTESİ': return 'Pzt';
    case 'SALI': return 'Sal';
    case 'ÇARŞAMBA': return 'Çar';
    case 'PERŞEMBE': return 'Per';
    case 'CUMA': return 'Cum';
    case 'CUMARTESİ': return 'Cmt';
    case 'PAZAR': return 'Paz';
    default: return dayName.length > 3 ? dayName.substring(0, 3) : dayName;
  }
}

String shortDateTr(String iso) {
  const months = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];
  final p = iso.split('-');
  if (p.length != 3) return iso;
  final d = int.tryParse(p[2]) ?? 0;
  final m = int.tryParse(p[1]) ?? 1;
  return '$d ${months[(m - 1).clamp(0, 11)]}';
}
