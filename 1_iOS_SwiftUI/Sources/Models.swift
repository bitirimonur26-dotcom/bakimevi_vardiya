import SwiftUI

struct DateEntry: Codable, Hashable, Identifiable {
    var id: String { date }
    let date: String
    let dayName: String
}

struct StaffMember: Codable, Hashable, Identifiable {
    var id: String { name }
    let name: String
    let role: String
    let shifts: [String: String]
}

struct SheetData: Codable, Hashable {
    let title: String
    let dates: [DateEntry]
    let staff: [StaffMember]
    let icapci: [String: String]
}

enum ShiftCategory: String {
    case day, night, leave, report, field, empty
}

struct ShiftInfo {
    let category: ShiftCategory
    let label: String
    let short: String
    let line1: String
    let line2: String
    let hours: Double
    let startMinutes: Int?
    let endMinutes: Int?
    let crossesMidnight: Bool
}

struct LiveShiftStatus {
    let badge: String
    let headline: String
    let detail: String
    let isActiveNow: Bool
    let category: ShiftCategory
}

enum SyncHealthState: String, Codable {
    case upToDate
    case updateAvailable
    case failed
}

struct CustomAlarm: Codable, Identifiable, Equatable {
    let id: String
    var hour: Int
    var minute: Int
    var label: String
    var enabled: Bool
    var isAppManaged: Bool
    var ekEventIdentifier: String?
    var syncedToSystem: Bool

    init(
        id: String,
        hour: Int,
        minute: Int,
        label: String,
        enabled: Bool,
        isAppManaged: Bool = true,
        ekEventIdentifier: String? = nil,
        syncedToSystem: Bool = false
    ) {
        self.id = id
        self.hour = hour
        self.minute = minute
        self.label = label
        self.enabled = enabled
        self.isAppManaged = isAppManaged
        self.ekEventIdentifier = ekEventIdentifier
        self.syncedToSystem = syncedToSystem
    }

    var formattedTime: String {
        String(format: "%02d:%02d", hour, minute)
    }
}

enum SyncIntervalOption: String, CaseIterable, Identifiable {
    case thirtyMin = "30m"
    case oneHour = "1h"
    case daily18 = "18:00"

    var id: String { rawValue }
    var title: String {
        switch self {
        case .thirtyMin: return "30 dk"
        case .oneHour: return "1 saat"
        case .daily18: return "Her gün 18:00"
        }
    }
}

enum ExcelDayShiftFilter: String, CaseIterable, Identifiable {
    case all = "Tümü"
    case working = "Çalışanlar"
    case day = "Gündüz"
    case night = "Gece"
    case off = "İzin / Tatil"

    var id: String { rawValue }
}

enum ShareRangePreset: String, CaseIterable, Identifiable {
    case week = "Haftalık"
    case month = "Aylık"
    case custom = "Özel Aralık"

    var id: String { rawValue }
}

// MARK: - 7 Tema Paleti × 2 Mod (Aydınlık / Koyu) = 14 Tema (Eskişehirspor dahil)
enum AppThemeMode: String, CaseIterable, Identifiable, Codable {
    case light = "light"
    case dark = "dark"

    var id: String { rawValue }
    var title: String {
        self == .light ? "Aydınlık" : "Koyu"
    }
    var icon: String {
        self == .light ? "sun.max.fill" : "moon.stars.fill"
    }
}

enum AppThemeCategory: String, CaseIterable, Identifiable {
    case contrast = "Zıt Temalar"
    case calm = "Sakin Temalar"
    case vibrant = "Canlı & Özel Temalar"

    var id: String { rawValue }
}

enum AppThemePalette: String, CaseIterable, Identifiable, Codable {
    case pastel
    case neon
    case orman
    case deniz
    case gunbatimi
    case tropikal
    case eskisehirspor

    var id: String { rawValue }

    var category: AppThemeCategory {
        switch self {
        case .pastel, .neon: return .contrast
        case .orman, .deniz: return .calm
        case .gunbatimi, .tropikal, .eskisehirspor: return .vibrant
        }
    }

    var name: String {
        switch self {
        case .pastel: return "Pastel"
        case .neon: return "Neon"
        case .orman: return "Orman"
        case .deniz: return "Deniz"
        case .gunbatimi: return "Gün Batımı"
        case .tropikal: return "Tropikal"
        case .eskisehirspor: return "Eskişehirspor"
        }
    }

    var subtitle: String {
        switch self {
        case .pastel: return "Lavanta & şeftali"
        case .neon: return "Elektrik neon"
        case .orman: return "Adaçayı & okaliptüs"
        case .deniz: return "Sahil mavisi"
        case .gunbatimi: return "Mercan & turuncu"
        case .tropikal: return "Turkuaz & fuşya"
        case .eskisehirspor: return "Kırmızı & Siyah Es-Es"
        }
    }

    var isNeon: Bool { self == .neon }

    func resolved(mode: AppThemeMode) -> ResolvedTheme {
        ResolvedTheme(palette: self, mode: mode)
    }
}

struct ResolvedTheme: Equatable {
    let palette: AppThemePalette
    let mode: AppThemeMode

    var isDark: Bool { mode == .dark }
    var isNeon: Bool { palette == .neon }

    var bg: Color {
        switch (palette, mode) {
        case (.pastel, .light): return Color(hex: "FBF6FA")
        case (.pastel, .dark): return Color(hex: "1E1929")
        case (.neon, .light): return Color(hex: "F2F7FF")
        case (.neon, .dark): return Color(hex: "070812")
        case (.orman, .light): return Color(hex: "F2F7F4")
        case (.orman, .dark): return Color(hex: "0E1A16")
        case (.deniz, .light): return Color(hex: "F0F6FA")
        case (.deniz, .dark): return Color(hex: "0A1724")
        case (.gunbatimi, .light): return Color(hex: "FFF6F0")
        case (.gunbatimi, .dark): return Color(hex: "1F120E")
        case (.tropikal, .light): return Color(hex: "F0FDFC")
        case (.tropikal, .dark): return Color(hex: "091C1F")
        case (.eskisehirspor, .light): return Color(hex: "FFF5F5")
        case (.eskisehirspor, .dark): return Color(hex: "0B0B0D")
        }
    }

    var card: Color {
        switch (palette, mode) {
        case (.pastel, .light): return Color(hex: "FFFFFF")
        case (.pastel, .dark): return Color(hex: "2A2338")
        case (.neon, .light): return Color(hex: "FFFFFF")
        case (.neon, .dark): return Color(hex: "101326")
        case (.orman, .light): return Color(hex: "FFFFFF")
        case (.orman, .dark): return Color(hex: "162620")
        case (.deniz, .light): return Color(hex: "FFFFFF")
        case (.deniz, .dark): return Color(hex: "122436")
        case (.gunbatimi, .light): return Color(hex: "FFFFFF")
        case (.gunbatimi, .dark): return Color(hex: "2C1A14")
        case (.tropikal, .light): return Color(hex: "FFFFFF")
        case (.tropikal, .dark): return Color(hex: "112A2E")
        case (.eskisehirspor, .light): return Color(hex: "FFFFFF")
        case (.eskisehirspor, .dark): return Color(hex: "17171B")
        }
    }

    var soft: Color {
        switch (palette, mode) {
        case (.pastel, .light): return Color(hex: "F3EBF6")
        case (.pastel, .dark): return Color(hex: "362D47")
        case (.neon, .light): return Color(hex: "E6F0FF")
        case (.neon, .dark): return Color(hex: "181D38")
        case (.orman, .light): return Color(hex: "E7F1EB")
        case (.orman, .dark): return Color(hex: "1F342C")
        case (.deniz, .light): return Color(hex: "E4EFF7")
        case (.deniz, .dark): return Color(hex: "1A3147")
        case (.gunbatimi, .light): return Color(hex: "FDECE2")
        case (.gunbatimi, .dark): return Color(hex: "3B241C")
        case (.tropikal, .light): return Color(hex: "E1F9F7")
        case (.tropikal, .dark): return Color(hex: "193B40")
        case (.eskisehirspor, .light): return Color(hex: "FDE8E8")
        case (.eskisehirspor, .dark): return Color(hex: "251417")
        }
    }

    var text: Color {
        isDark ? Color(hex: "F5F7FA") : Color(hex: "18202C")
    }

    var muted: Color {
        switch (palette, mode) {
        case (.pastel, .light): return Color(hex: "6E5D7A")
        case (.pastel, .dark): return Color(hex: "BFAFD0")
        case (.neon, .light): return Color(hex: "3F5175")
        case (.neon, .dark): return Color(hex: "8FA4D6")
        case (.orman, .light): return Color(hex: "4F665B")
        case (.orman, .dark): return Color(hex: "9AB8A8")
        case (.deniz, .light): return Color(hex: "4A6278")
        case (.deniz, .dark): return Color(hex: "93B3CC")
        case (.gunbatimi, .light): return Color(hex: "7A5545")
        case (.gunbatimi, .dark): return Color(hex: "D4AB98")
        case (.tropikal, .light): return Color(hex: "3E686B")
        case (.tropikal, .dark): return Color(hex: "8EC8CC")
        case (.eskisehirspor, .light): return Color(hex: "52525B")
        case (.eskisehirspor, .dark): return Color(hex: "B8B8C2")
        }
    }

    var accent: Color {
        switch (palette, mode) {
        case (.pastel, .light): return Color(hex: "B37BD6")
        case (.pastel, .dark): return Color(hex: "9B63CC")
        case (.neon, .light): return Color(hex: "00A8E8")
        case (.neon, .dark): return Color(hex: "00B4D8")
        case (.orman, .light): return Color(hex: "2E7D5B")
        case (.orman, .dark): return Color(hex: "2A9466")
        case (.deniz, .light): return Color(hex: "256D9B")
        case (.deniz, .dark): return Color(hex: "2B84BD")
        case (.gunbatimi, .light): return Color(hex: "E85D2A")
        case (.gunbatimi, .dark): return Color(hex: "E05A2B")
        case (.tropikal, .light): return Color(hex: "00A896")
        case (.tropikal, .dark): return Color(hex: "0E9A8C")
        case (.eskisehirspor, .light): return Color(hex: "D90429")
        case (.eskisehirspor, .dark): return Color(hex: "EF233C")
        }
    }

    var secondaryAccent: Color {
        switch (palette, mode) {
        case (.pastel, .light): return Color(hex: "F29E8E")
        case (.pastel, .dark): return Color(hex: "FFB5A7")
        case (.neon, .light): return Color(hex: "D900FF")
        case (.neon, .dark): return Color(hex: "FF2CF7")
        case (.orman, .light): return Color(hex: "639A88")
        case (.orman, .dark): return Color(hex: "87CBB9")
        case (.deniz, .light): return Color(hex: "4E93B8")
        case (.deniz, .dark): return Color(hex: "7AC7E8")
        case (.gunbatimi, .light): return Color(hex: "F59E0B")
        case (.gunbatimi, .dark): return Color(hex: "FBBF24")
        case (.tropikal, .light): return Color(hex: "E11D74")
        case (.tropikal, .dark): return Color(hex: "FF4D97")
        case (.eskisehirspor, .light): return Color(hex: "111111")
        case (.eskisehirspor, .dark): return Color(hex: "FF4D6D")
        }
    }

    var heading: Color {
        switch (palette, mode) {
        case (.pastel, .light): return Color(hex: "8A4FB3")
        case (.pastel, .dark): return Color(hex: "E3C0FA")
        case (.neon, .light): return Color(hex: "0077CC")
        case (.neon, .dark): return Color(hex: "3BF7FF")
        case (.orman, .light): return Color(hex: "216346")
        case (.orman, .dark): return Color(hex: "74DBA9")
        case (.deniz, .light): return Color(hex: "1B547A")
        case (.deniz, .dark): return Color(hex: "7BC8F5")
        case (.gunbatimi, .light): return Color(hex: "C84418")
        case (.gunbatimi, .dark): return Color(hex: "FF9B73")
        case (.tropikal, .light): return Color(hex: "008274")
        case (.tropikal, .dark): return Color(hex: "5CEAD8")
        case (.eskisehirspor, .light): return Color(hex: "B80422")
        case (.eskisehirspor, .dark): return Color(hex: "FF5C77")
        }
    }

    var cardBorder: Color {
        if isNeon {
            return accent.opacity(isDark ? 0.65 : 0.45)
        }
        return muted.opacity(isDark ? 0.22 : 0.14)
    }

    // Aktif Hafta için belirgin renk ayrımları (Çalışma ≠ Tatil ≠ Bugün)
    var workDayBg: Color {
        isDark ? Color(hex: "1C3B57") : Color(hex: "DBEAFE")
    }
    var workDayFg: Color {
        isDark ? Color(hex: "93C5FD") : Color(hex: "1E40AF")
    }

    var nightWorkBg: Color {
        isDark ? Color(hex: "2E235C") : Color(hex: "E0E7FF")
    }
    var nightWorkFg: Color {
        isDark ? Color(hex: "C7D2FE") : Color(hex: "3730A3")
    }

    var leaveDayBg: Color {
        isDark ? Color(hex: "163D2E") : Color(hex: "D1FAE5")
    }
    var leaveDayFg: Color {
        isDark ? Color(hex: "6EE7B7") : Color(hex: "065F46")
    }

    var holidayDayBg: Color {
        isDark ? Color(hex: "4C1D24") : Color(hex: "FFE4E6")
    }
    var holidayDayFg: Color {
        isDark ? Color(hex: "FDA4AF") : Color(hex: "BE123C")
    }

    // Bugün: Çalışma ve tatil günlerinden tamamen farklı, yüksek kontrastlı altın/mor vurgu
    var todayBg: Color {
        if isNeon {
            return isDark ? Color(hex: "4A1152") : Color(hex: "FCE7F3")
        }
        return isDark ? Color(hex: "59380C") : Color(hex: "FEF08A")
    }
    var todayFg: Color {
        if isNeon {
            return isDark ? Color(hex: "FF6BF8") : Color(hex: "9D174D")
        }
        return isDark ? Color(hex: "FDE047") : Color(hex: "854D0E")
    }
    var todayBorder: Color {
        if isNeon { return secondaryAccent }
        return isDark ? Color(hex: "FACC15") : Color(hex: "CA8A04")
    }

    func pillColors(for category: ShiftCategory) -> (bg: Color, fg: Color) {
        if isDark {
            switch category {
            case .day: return (Color(hex: "78350F").opacity(0.65), Color(hex: "FDE68A"))
            case .night: return (Color(hex: "312E81").opacity(0.75), Color(hex: "E0E7FF"))
            case .leave: return (Color(hex: "065F46").opacity(0.65), Color(hex: "6EE7B7"))
            case .report: return (Color(hex: "881337").opacity(0.70), Color(hex: "FDA4AF"))
            case .field: return (Color(hex: "155E75").opacity(0.70), Color(hex: "67E8F9"))
            case .empty: return (Color.gray.opacity(0.22), muted)
            }
        } else {
            switch category {
            case .day: return (Color(hex: "FEF3C7"), Color(hex: "92400E"))
            case .night: return (Color(hex: "E0E7FF"), Color(hex: "3730A3"))
            case .leave: return (Color(hex: "D1FAE5"), Color(hex: "065F46"))
            case .report: return (Color(hex: "FFE4E6"), Color(hex: "BE123C"))
            case .field: return (Color(hex: "CFFAFE"), Color(hex: "155E75"))
            case .empty: return (Color(hex: "E2E8F0"), Color(hex: "64748B"))
            }
        }
    }
}

enum ShiftClassifier {
    static let turkeyFixedHolidays: [String: String] = [
        "01-01": "Yılbaşı (Resmi Tatil)",
        "04-23": "23 Nisan Ulusal Egemenlik ve Çocuk Bayramı",
        "05-01": "1 Mayıs Emek ve Dayanışma Günü",
        "05-19": "19 Mayıs Atatürk'ü Anma, Gençlik ve Spor Bayramı",
        "07-15": "15 Temmuz Demokrasi ve Millî Birlik Günü",
        "08-30": "30 Ağustos Zafer Bayramı",
        "10-28": "Cumhuriyet Bayramı Arifesi (Yarım Gün)",
        "10-29": "29 Ekim Cumhuriyet Bayramı"
    ]

    static let turkeyDatedHolidays: [String: String] = [
        "2026-03-19": "Ramazan Bayramı Arifesi (Yarım Gün)",
        "2026-03-20": "Ramazan Bayramı 1. Gün",
        "2026-03-21": "Ramazan Bayramı 2. Gün",
        "2026-03-22": "Ramazan Bayramı 3. Gün",
        "2026-05-26": "Kurban Bayramı Arifesi (Yarım Gün)",
        "2026-05-27": "Kurban Bayramı 1. Gün",
        "2026-05-28": "Kurban Bayramı 2. Gün",
        "2026-05-29": "Kurban Bayramı 3. Gün",
        "2026-05-30": "Kurban Bayramı 4. Gün",
        "2027-03-08": "Ramazan Bayramı Arifesi (Yarım Gün)",
        "2027-03-09": "Ramazan Bayramı 1. Gün",
        "2027-03-10": "Ramazan Bayramı 2. Gün",
        "2027-03-11": "Ramazan Bayramı 3. Gün",
        "2027-05-15": "Kurban Bayramı Arifesi (Yarım Gün)",
        "2027-05-16": "Kurban Bayramı 1. Gün",
        "2027-05-17": "Kurban Bayramı 2. Gün",
        "2027-05-18": "Kurban Bayramı 3. Gün",
        "2027-05-19": "19 Mayıs & Kurban Bayramı 4. Gün"
    ]

    static func classify(_ raw: String?) -> ShiftInfo {
        let trimmed = (raw ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let code = trimmed.uppercased(with: Locale(identifier: "tr_TR"))
        if code.isEmpty {
            return ShiftInfo(category: .empty, label: "Kayıt Yok", short: "—", line1: "—", line2: "", hours: 0, startMinutes: nil, endMinutes: nil, crossesMidnight: false)
        }
        if code == "H.İ" || code == "H.I" {
            return ShiftInfo(category: .leave, label: "Haftalık İzin", short: "H.İ", line1: "H.İ", line2: "İzin", hours: 0, startMinutes: nil, endMinutes: nil, crossesMidnight: false)
        }
        if code == "Y.İ" || code == "Y.I" {
            return ShiftInfo(category: .leave, label: "Yıllık İzin", short: "Y.İ", line1: "Y.İ", line2: "İzin", hours: 0, startMinutes: nil, endMinutes: nil, crossesMidnight: false)
        }
        if code == "R" || code == "R." {
            return ShiftInfo(category: .report, label: "İzinli / Yok", short: "İzinli", line1: "İzinli", line2: "Yok", hours: 0, startMinutes: nil, endMinutes: nil, crossesMidnight: false)
        }
        if code == "R.T" {
            return ShiftInfo(category: .leave, label: "Resmi Tatil", short: "R.T", line1: "R.T", line2: "Tatil", hours: 0, startMinutes: nil, endMinutes: nil, crossesMidnight: false)
        }
        if code == "İ.İ" || code == "I.I" {
            return ShiftInfo(category: .leave, label: "İdari İzin", short: "İ.İ", line1: "İ.İ", line2: "İzin", hours: 0, startMinutes: nil, endMinutes: nil, crossesMidnight: false)
        }
        if code == "M.İ" || code == "M.I" {
            return ShiftInfo(category: .leave, label: "Mazeret İzni", short: "M.İ", line1: "M.İ", line2: "İzin", hours: 0, startMinutes: nil, endMinutes: nil, crossesMidnight: false)
        }

        let parts = code.replacingOccurrences(of: "-", with: "/").split(separator: "/")
        if parts.count == 2 {
            let sComps = parts[0].split(separator: ":").compactMap { Int($0) }
            let eComps = parts[1].split(separator: ":").compactMap { Int($0) }
            if sComps.count == 2 && eComps.count == 2 {
                let sh = sComps[0], sm = sComps[1]
                let eh = eComps[0], em = eComps[1]
                let sMin = sh * 60 + sm
                let eMin = eh * 60 + em
                let crosses = eMin <= sMin
                var diff = (Double(eh) + Double(em) / 60.0) - (Double(sh) + Double(sm) / 60.0)
                if diff <= 0 { diff += 24.0 }
                let sStr = String(format: "%02d:%02d", sh, sm)
                let eStr = String(format: "%02d:%02d", eh, em)
                let compact = String(format: "%02d-%02d", sh, eh)
                let isNight = sh >= 17 || sh < 6
                let label = (isNight ? "Gece " : "Gündüz ") + "\(sStr)–\(eStr)"
                return ShiftInfo(category: isNight ? .night : .day, label: label, short: compact, line1: sStr, line2: eStr, hours: diff, startMinutes: sMin, endMinutes: eMin, crossesMidnight: crosses)
            }
        }
        let s = String(trimmed.prefix(7))
        return ShiftInfo(category: .field, label: "Saha: \(trimmed)", short: s, line1: s, line2: "Saha", hours: 9, startMinutes: 480, endMinutes: 1020, crossesMidnight: false)
    }

    static func formatDiff(_ mins: Int) -> String {
        let safe = max(0, mins)
        let h = safe / 60
        let m = safe % 60
        if h > 0 && m > 0 { return "\(h) sa \(m) dk" }
        if h > 0 { return "\(h) saat" }
        return "\(m) dk"
    }

    static func computeLiveStatus(now: Date, sheets: [String: SheetData], userName: String) -> LiveShiftStatus {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        let cal = Calendar.current
        let todayIso = df.string(from: now)
        let yestIso = df.string(from: cal.date(byAdding: .day, value: -1, to: now) ?? now)
        let tomIso = df.string(from: cal.date(byAdding: .day, value: 1, to: now) ?? now)

        func rawShift(_ iso: String) -> String? {
            for sh in sheets.values {
                if sh.dates.contains(where: { $0.date == iso }),
                   let p = sh.staff.first(where: { $0.name == userName }) {
                    return p.shifts[iso]
                }
            }
            return nil
        }

        let comps = cal.dateComponents([.hour, .minute], from: now)
        let hr = comps.hour ?? 0
        let mn = comps.minute ?? 0
        let nowMin = hr * 60 + mn
        let nowStr = String(format: "%02d:%02d", hr, mn)

        let yestShift = classify(rawShift(yestIso))
        let todayShift = classify(rawShift(todayIso))
        let tomShift = classify(rawShift(tomIso))

        if yestShift.crossesMidnight, let yEnd = yestShift.endMinutes, nowMin < yEnd {
            let rem = yEnd - nowMin
            return LiveShiftStatus(
                badge: "CANLI • \(nowStr) • AKTİF NÖBET",
                headline: "\(yestShift.label) (Devam Ediyor)",
                detail: "Bitişe \(formatDiff(rem)) kaldı • 08:00 sonrası: \(todayShift.label)",
                isActiveNow: true,
                category: .night
            )
        }

        if todayShift.category == .leave || todayShift.category == .report {
            if nowMin < 480 {
                let rem = 480 - nowMin
                return LiveShiftStatus(
                    badge: "CANLI • \(nowStr) • 08:00 DEVİR",
                    headline: "\(todayShift.label) (08:00 sonrası)",
                    detail: "08:00 geçişine \(formatDiff(rem)) kaldı • Yarın: \(tomShift.label)",
                    isActiveNow: false,
                    category: todayShift.category
                )
            }
            return LiveShiftStatus(
                badge: "CANLI • \(nowStr) • GÜNCEL DURUM",
                headline: "\(todayShift.label) (08:00 itibarıyla)",
                detail: "Bugün aktif mesai yok • Yarın: \(tomShift.label)",
                isActiveNow: false,
                category: todayShift.category
            )
        }

        if let s = todayShift.startMinutes, let rawE = todayShift.endMinutes {
            let e = todayShift.crossesMidnight ? rawE + 1440 : rawE
            if nowMin >= s && nowMin < e {
                let rem = e - nowMin
                return LiveShiftStatus(
                    badge: "CANLI • \(nowStr) • AKTİF ÇALIŞMA",
                    headline: "\(todayShift.label) (Şu An Mesai)",
                    detail: "Vardiya bitimine \(formatDiff(rem)) kaldı (\(todayShift.line2))",
                    isActiveNow: true,
                    category: todayShift.category
                )
            } else if nowMin < s {
                let rem = s - nowMin
                return LiveShiftStatus(
                    badge: "CANLI • \(nowStr) • SIRADAKİ",
                    headline: "\(todayShift.label) (Bugün)",
                    detail: "Başlangıca \(formatDiff(rem)) kaldı (\(todayShift.line1))",
                    isActiveNow: false,
                    category: todayShift.category
                )
            } else {
                return LiveShiftStatus(
                    badge: "CANLI • \(nowStr) • TAMAMLANDI",
                    headline: "\(todayShift.label) (Bitti)",
                    detail: "Bugünkü mesai tamamlandı • Yarın: \(tomShift.label)",
                    isActiveNow: false,
                    category: .leave
                )
            }
        }

        return LiveShiftStatus(
            badge: "CANLI • \(nowStr)",
            headline: todayShift.label,
            detail: "Yarın: \(tomShift.label)",
            isActiveNow: false,
            category: todayShift.category
        )
    }

    static func holidayName(for isoDate: String, in sheet: SheetData? = nil) -> String? {
        if let named = turkeyDatedHolidays[isoDate] { return named }
        if isoDate.count >= 10 {
            let start = isoDate.index(isoDate.startIndex, offsetBy: 5)
            let end = isoDate.index(isoDate.startIndex, offsetBy: 10)
            if let fixed = turkeyFixedHolidays[String(isoDate[start..<end])] { return fixed }
        }
        if let sh = sheet {
            var rtCount = 0
            for p in sh.staff {
                let v = (p.shifts[isoDate] ?? "").trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                if v == "R.T" { rtCount += 1 }
                if rtCount >= 2 { return "Resmi Tatil (R.T)" }
            }
        }
        return nil
    }

    static func normalizeRoleGroup(_ rawRole: String) -> String {
        let r = rawRole.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(with: Locale(identifier: "tr_TR"))
        if r.isEmpty { return "DİĞER" }
        if r.contains("SORUMLU") { return "BAKIMEVİ SORUMLUSU" }
        if r.contains("HEKİM") || r.contains("HEKIM") { return "VETERİNER HEKİM" }
        if r.contains("TEKNİKER") || r.contains("TEKNIKER") { return "VETERİNER TEKNİKERİ" }
        if r.contains("EKİP BAŞI") || r.contains("EKIP BASI") { return "EKİP BAŞI" }
        if r.contains("GECE") && r.contains("TOPLAMA") { return "GECE TOPLAMA" }
        if r.contains("GECE") { return "GECE BAKIM" }
        if r.contains("BAKIM") { return "BAKIM PERSONELİ" }
        if r.contains("TEMİZLİK") || r.contains("TEMIZLIK") { return "TEMİZLİK" }
        if r.contains("SANTRAL") { return "SANTRAL" }
        if r.contains("BÜRO") || r.contains("BURO") { return "BÜRO PERSONELİ" }
        return r
    }

    static func roleBaseHue(_ group: String) -> Double {
        switch group {
        case "BAKIMEVİ SORUMLUSU": return 42.0 / 360.0
        case "VETERİNER HEKİM": return 212.0 / 360.0
        case "VETERİNER TEKNİKERİ": return 188.0 / 360.0
        case "EKİP BAŞI": return 162.0 / 360.0
        case "BAKIM PERSONELİ": return 132.0 / 360.0
        case "GECE BAKIM": return 256.0 / 360.0
        case "GECE TOPLAMA": return 22.0 / 360.0
        case "TEMİZLİK": return 336.0 / 360.0
        case "SANTRAL": return 288.0 / 360.0
        case "BÜRO PERSONELİ": return 198.0 / 360.0
        default: return 86.0 / 360.0
        }
    }

    static func roleDotColor(_ group: String, isDark: Bool) -> Color {
        Color(hue: roleBaseHue(group), saturation: isDark ? 0.65 : 0.72, brightness: isDark ? 0.85 : 0.68)
    }

    static func staffRowBgColor(group: String, indexInGroup: Int, groupCount: Int, isDark: Bool) -> Color {
        let baseHue = roleBaseHue(group)
        let t = groupCount <= 1 ? 0.5 : min(1.0, max(0.0, Double(indexInGroup) / Double(groupCount - 1)))
        var hue = baseHue + (t - 0.5) * (24.0 / 360.0)
        if hue < 0 { hue += 1.0 }
        if hue >= 1 { hue -= 1.0 }
        let sat = isDark ? (0.38 + Double(indexInGroup % 3) * 0.10) : (0.14 + Double(indexInGroup % 3) * 0.06 + t * 0.08)
        let bri = isDark ? (0.24 + t * 0.14) : (0.97 - t * 0.08)
        return Color(hue: hue, saturation: min(0.85, sat), brightness: min(0.98, max(0.18, bri)))
    }

    static func staffRowAccentBar(group: String, indexInGroup: Int, groupCount: Int, isDark: Bool) -> Color {
        let baseHue = roleBaseHue(group)
        let t = groupCount <= 1 ? 0.5 : min(1.0, max(0.0, Double(indexInGroup) / Double(groupCount - 1)))
        var hue = baseHue + (t - 0.5) * (24.0 / 360.0)
        if hue < 0 { hue += 1.0 }
        if hue >= 1 { hue -= 1.0 }
        return Color(hue: hue, saturation: 0.75, brightness: isDark ? 0.88 : 0.65)
    }

    // Madde 3: Her personel için sabit, deterministik benzersiz renk
    static func staffColor(for name: String, isDark: Bool) -> (bg: Color, bar: Color, fg: Color) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(with: Locale(identifier: "tr_TR"))
        var hash: UInt64 = 5381
        for scalar in clean.unicodeScalars {
            hash = ((hash &<< 5) &+ hash) &+ UInt64(scalar.value)
        }
        let hue = Double((hash &* 137) % 360) / 360.0
        let bg = isDark
            ? Color(hue: hue, saturation: 0.44, brightness: 0.24)
            : Color(hue: hue, saturation: 0.22, brightness: 0.96)
        let bar = Color(hue: hue, saturation: 0.78, brightness: isDark ? 0.85 : 0.58)
        let fg = isDark
            ? Color(hue: hue, saturation: 0.28, brightness: 0.95)
            : Color(hue: hue, saturation: 0.82, brightness: 0.34)
        return (bg, bar, fg)
    }

    static func isWeekend(_ d: DateEntry) -> Bool {
        let dn = d.dayName.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(with: Locale(identifier: "tr_TR"))
        if dn.contains("CUMARTES") || dn == "PAZAR" { return true }
        if let dt = isoToDate(d.date) {
            let wd = Calendar.current.component(.weekday, from: dt)
            return wd == 1 || wd == 7
        }
        return false
    }

    static func isOfficialHoliday(_ d: DateEntry, in sheet: SheetData) -> Bool {
        return holidayName(for: d.date, in: sheet) != nil
    }

    static func todayIso() -> String {
        dateToIso(Date())
    }

    static func isoToDate(_ iso: String) -> Date? {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        df.locale = Locale(identifier: "en_US_POSIX")
        return df.date(from: iso)
    }

    static func dateToIso(_ date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        df.locale = Locale(identifier: "en_US_POSIX")
        return df.string(from: date)
    }

    static func shortMonthTabLabel(for key: String, sheet: SheetData?) -> String {
        if let first = sheet?.dates.first?.date {
            let months = ["Oca", "Şub", "Mar", "Nis", "May", "Haz", "Tem", "Ağu", "Eyl", "Eki", "Kas", "Ara"]
            let p = first.split(separator: "-")
            if p.count == 3, let m = Int(p[1]), m >= 1 && m <= 12 {
                let yr = String(p[0].suffix(2))
                return "\(months[m - 1]) \(yr)"
            }
        }
        return key.replacingOccurrences(of: " BAKIMEVİ", with: "")
    }

    static func formatSyncTimestamp(_ date: Date?) -> String {
        guard let date = date else { return "Henüz aktarılmadı" }
        let df = DateFormatter()
        df.locale = Locale(identifier: "tr_TR")
        df.dateFormat = "d MMM yyyy, HH:mm"
        return df.string(from: date)
    }

    static func shortDay(_ dayName: String) -> String {
        switch dayName.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(with: Locale(identifier: "tr_TR")) {
        case "PAZARTESİ": return "Pzt"
        case "SALI": return "Sal"
        case "ÇARŞAMBA": return "Çar"
        case "PERŞEMBE": return "Per"
        case "CUMA": return "Cum"
        case "CUMARTESİ": return "Cmt"
        case "PAZAR": return "Paz"
        default: return String(dayName.prefix(3))
        }
    }

    static func shortDate(_ iso: String) -> String {
        let months = ["Oca", "Şub", "Mar", "Nis", "May", "Haz", "Tem", "Ağu", "Eyl", "Eki", "Kas", "Ara"]
        let p = iso.split(separator: "-")
        guard p.count == 3, let d = Int(p[2]), let m = Int(p[1]), m >= 1 && m <= 12 else { return iso }
        return "\(d) \(months[m - 1])"
    }

    static func fullDateTurkish(_ iso: String) -> String {
        let months = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]
        let p = iso.split(separator: "-")
        guard p.count == 3, let d = Int(p[2]), let m = Int(p[1]), m >= 1 && m <= 12 else { return iso }
        return "\(d) \(months[m - 1]) \(p[0])"
    }

    static func formatMinutes(_ total: Int) -> String {
        let m = ((total % 1440) + 1440) % 1440
        return String(format: "%02d:%02d", m / 60, m % 60)
    }
}

// MARK: - Madde 5 & 6: 12 Ay İçin Ayrı Retro Takvim Yaprağı Renk Paletleri
struct RetroMonthPalette {
    let month: Int
    let headerBg: Color
    let headerFg: Color
    let paperBg: Color
    let border: Color
    let accent: Color
    let badgeBg: Color

    static func forMonth(_ m: Int) -> RetroMonthPalette {
        switch m {
        case 1: return RetroMonthPalette(month: 1, headerBg: Color(hex: "1D3557"), headerFg: .white, paperBg: Color(hex: "F7FAFC"), border: Color(hex: "457B9D"), accent: Color(hex: "1D3557"), badgeBg: Color(hex: "E2ECF5"))
        case 2: return RetroMonthPalette(month: 2, headerBg: Color(hex: "6D28D9"), headerFg: .white, paperBg: Color(hex: "FAF7FF"), border: Color(hex: "8B5CF6"), accent: Color(hex: "5B21B6"), badgeBg: Color(hex: "EDE9FE"))
        case 3: return RetroMonthPalette(month: 3, headerBg: Color(hex: "15803D"), headerFg: .white, paperBg: Color(hex: "F4FBF6"), border: Color(hex: "22C55E"), accent: Color(hex: "166534"), badgeBg: Color(hex: "DCFCE7"))
        case 4: return RetroMonthPalette(month: 4, headerBg: Color(hex: "BE185D"), headerFg: .white, paperBg: Color(hex: "FFF5F9"), border: Color(hex: "EC4899"), accent: Color(hex: "9D174D"), badgeBg: Color(hex: "FCE7F3"))
        case 5: return RetroMonthPalette(month: 5, headerBg: Color(hex: "0F766E"), headerFg: .white, paperBg: Color(hex: "F2FBF9"), border: Color(hex: "14B8A6"), accent: Color(hex: "115E59"), badgeBg: Color(hex: "CCFBF1"))
        case 6: return RetroMonthPalette(month: 6, headerBg: Color(hex: "B45309"), headerFg: .white, paperBg: Color(hex: "FFFBF2"), border: Color(hex: "F59E0B"), accent: Color(hex: "92400E"), badgeBg: Color(hex: "FEF3C7"))
        case 7: return RetroMonthPalette(month: 7, headerBg: Color(hex: "C2410C"), headerFg: .white, paperBg: Color(hex: "FFF7F2"), border: Color(hex: "F97316"), accent: Color(hex: "9A3412"), badgeBg: Color(hex: "FFEDD5"))
        case 8: return RetroMonthPalette(month: 8, headerBg: Color(hex: "0369A1"), headerFg: .white, paperBg: Color(hex: "F2F9FE"), border: Color(hex: "0EA5E9"), accent: Color(hex: "075985"), badgeBg: Color(hex: "E0F2FE"))
        case 9: return RetroMonthPalette(month: 9, headerBg: Color(hex: "854D0E"), headerFg: .white, paperBg: Color(hex: "FDFBF4"), border: Color(hex: "CA8A04"), accent: Color(hex: "713F12"), badgeBg: Color(hex: "FEF9C3"))
        case 10: return RetroMonthPalette(month: 10, headerBg: Color(hex: "9A3412"), headerFg: .white, paperBg: Color(hex: "FDF6F3"), border: Color(hex: "EA580C"), accent: Color(hex: "7C2D12"), badgeBg: Color(hex: "FFEDD5"))
        case 11: return RetroMonthPalette(month: 11, headerBg: Color(hex: "3730A3"), headerFg: .white, paperBg: Color(hex: "F5F6FF"), border: Color(hex: "6366F1"), accent: Color(hex: "312E81"), badgeBg: Color(hex: "E0E7FF"))
        default: return RetroMonthPalette(month: 12, headerBg: Color(hex: "B91C1C"), headerFg: .white, paperBg: Color(hex: "FFF7F5"), border: Color(hex: "DC2626"), accent: Color(hex: "991B1B"), badgeBg: Color(hex: "FEE2E2"))
        }
    }

    static func forIsoDate(_ iso: String) -> RetroMonthPalette {
        let parts = iso.split(separator: "-")
        if parts.count >= 2, let m = Int(parts[1]), m >= 1 && m <= 12 {
            return forMonth(m)
        }
        return forMonth(12)
    }
}

// MARK: - Madde 12 & 13: 4 Evcil Hayvan Asistanı (2 Köpek + 2 Kedi)
enum PetAssistantId: String, CaseIterable, Identifiable, Codable {
    case korsan
    case rio
    case tekir
    case yavru

    var id: String { rawValue }

    var name: String {
        switch self {
        case .korsan: return "Korsan"
        case .rio: return "Rio"
        case .tekir: return "Büyük Tekir"
        case .yavru: return "Beyazlı Yavru"
        }
    }

    var subtitle: String {
        switch self {
        case .korsan: return "Av Köpeği Pointer • Erkek • Maskot"
        case .rio: return "Dogo Arjantino • Dişi • Çok Sevecen"
        case .tekir: return "İri Uzun Tüylü Tekir • Ağırbaşlı"
        case .yavru: return "Beyazlı Calico Yavru • Yaramaz"
        }
    }

    var isDog: Bool {
        self == .korsan || self == .rio
    }

    var assetName: String {
        "pet_\(rawValue)"
    }

    var tapLines: [String] {
        switch self {
        case .korsan: return ["Hav! Ben Korsan, vardiya hazır!", "Pati verdim! Çift tıkla sor.", "Koku aldım, nöbet zamanı!", "Sev beni, kuyruk sallıyorum!"]
        case .rio: return ["Hav hav! Kuyruğum durmuyor!", "Rio seni çok seviyor!", "Biraz daha sev, çift tıkla konuşalım!", "Vardiyanı hemen hesaplayayım!"]
        case .tekir: return ["Mırrr... Keyfim yerinde.", "Pati yalıyorum, çift tıkla sor.", "Sakin ol, çalışma günlerin bende.", "Gıdımı sev ama fazla değil!"]
        case .yavru: return ["Miyav! Yakala beni!", "Hop zıpladım! Çift tıkla sor!", "Çok yaramazım, oyun oynayalım!", "Mır mır! Vardiyanı söyleyeyim!"]
        }
    }
}

// MARK: - Seçilebilir Uygulama Logoları (3 Seçenek)
enum AppLogoChoice: String, CaseIterable, Identifiable, Codable {
    case pastel
    case klasik
    case minimal

    var id: String { rawValue }

    var name: String {
        switch self {
        case .pastel: return "Pastel Çiçekli"
        case .klasik: return "Klasik Saat"
        case .minimal: return "Minimal Çizgi"
        }
    }

    var assetName: String {
        "logo_\(rawValue)"
    }
}

extension Color {
    init(hex: String) {
        let clean = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: clean).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}
