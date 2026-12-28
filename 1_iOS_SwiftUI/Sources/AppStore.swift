import SwiftUI
import UserNotifications
import EventKit
import UIKit

struct UserWorkStats {
    let workDays: Int
    let dayDays: Int
    let nightDays: Int
    let leaveDays: Int
    let reportDays: Int
    let totalHours: Double
    let perMonth: [(title: String, workDays: Int, hours: Double)]
    let pastDays: [(date: String, dayName: String, info: ShiftInfo)]
}

struct ShareScheduleDayItem: Identifiable {
    var id: String { date }
    let date: String
    let dayName: String
    let info: ShiftInfo
    let holidayName: String?
    let isWeekend: Bool
}

@MainActor
final class AppStore: ObservableObject {
    @Published var sheets: [String: SheetData] = [:]
    @Published var sheetOrder: [String] = []
    @Published var activeSheetKey: String = ""
    @Published var selectedUser: String = ""
    @Published var calendarUser: String = ""
    @Published var selectedDate: String = "2026-12-01"
    @Published var weekStartIdx: Int = 0

    // 6 Tema × 2 Mod (Aydınlık / Koyu)
    @Published var themePalette: AppThemePalette = .pastel
    @Published var themeMode: AppThemeMode = .light

    var theme: ResolvedTheme {
        themePalette.resolved(mode: themeMode)
    }

    // E-Tablo Senkronizasyon & Kilitli Linkler (Madde 8)
    @Published var excelUrl: String = ""
    @Published var gasUrl: String = ""
    @Published var urlsLocked: Bool = false
    @Published var autoSyncEnabled: Bool = true
    @Published var syncInterval: SyncIntervalOption = .thirtyMin
    @Published var syncStatusText: String = "Güncelleme bekliyor"
    @Published var syncHealth: SyncHealthState = .updateAvailable
    @Published var lastSyncDate: Date? = nil
    @Published var lastSyncError: String = ""
    @Published var lastAppliedFingerprint: String = ""
    @Published var isSyncing: Bool = false

    // 2D Evcil Hayvan Asistanı (Madde 12 & 13)
    @Published var selectedPet: PetAssistantId = .korsan
    @Published var selectedLogo: AppLogoChoice = .pastel
    @Published var calendarTheme: String = "guard_dogs"
    @Published var petEnabled: Bool = true
    @Published var petNotificationText: String? = nil
    @Published var showPetChatSheet: Bool = false

    // Sistem Alarmları (Madde 10 — Bildirim + Sistem Takvim Alarmı)
    @Published var autoShiftAlarm: Bool = true
    @Published var autoAlarmLeadMinutes: Int = 60
    @Published var alarms: [CustomAlarm] = [
        CustomAlarm(id: "a1", hour: 17, minute: 0, label: "Gece Nöbeti Hazırlık (18:00)", enabled: true, isAppManaged: true),
        CustomAlarm(id: "a2", hour: 7, minute: 0, label: "Gündüz Vardiyası (08:00)", enabled: false, isAppManaged: true)
    ]
    @Published var notificationStatus: String = "Kontrol ediliyor"
    @Published var calendarPermissionStatus: String = "Kontrol ediliyor"

    private var syncTimer: Timer?
    private let defaults = UserDefaults.standard
    private let eventStore = EKEventStore()

    init() {
        loadPrefs()
        calendarUser = selectedUser
        loadSeedData()
        applyWindowStyle()
        refreshNotificationStatus()
        refreshCalendarStatus()
        startAutoSyncTimer()
    }

    var activeSheet: SheetData? {
        sheets[activeSheetKey] ?? sheetOrder.first.flatMap { sheets[$0] }
    }

    var chronologicalSheets: [String] {
        sheetOrder.sorted { a, b in
            let da = sheets[a]?.dates.first?.date ?? ""
            let db = sheets[b]?.dates.first?.date ?? ""
            return da < db
        }
    }

    var allUsers: [String] {
        var set = Set<String>()
        for sh in sheets.values {
            for p in sh.staff { set.insert(p.name) }
        }
        return set.sorted { $0.localizedCompare($1) == .orderedAscending }
    }

    private var cachedSheetsFileURL: URL? {
        guard let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("cached_sheets.json")
    }

    private func loadCachedSheets() -> [String: SheetData]? {
        guard let url = cachedSheetsFileURL,
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: SheetData].self, from: data),
              !decoded.isEmpty else {
            return nil
        }
        return decoded
    }

    private func saveCachedSheets() {
        guard let url = cachedSheetsFileURL,
              let data = try? JSONEncoder().encode(sheets) else { return }
        try? data.write(to: url, options: .atomic)
    }

    func loadSeedData() {
        let decoded: [String: SheetData]
        if let cached = loadCachedSheets() {
            decoded = cached
        } else if let url = Bundle.main.url(forResource: "bakimevi_seed", withExtension: "json"),
                  let data = try? Data(contentsOf: url),
                  let seed = try? JSONDecoder().decode([String: SheetData].self, from: data) {
            decoded = seed
        } else {
            return
        }
        self.sheets = decoded
        let preferred = ["ARALIK BAKIMEVİ", "OCAK 2027 BAKIMEVİ", "KASIM BAKIMEVİ", "EKİM BAKIMEVİ", "EYLÜL BAKIMEVİ", "AĞUSTOS BAKIMEVİ", "TEMMUZ BAKIMEVİ", "HAZİRAN BAKIMEVİ", "MAYIS BAKIMEVİ", "NİSAN BAKIMEVİ", "MART BAKIMEVİ"]
        self.sheetOrder = preferred.filter { decoded[$0] != nil } + decoded.keys.filter { !preferred.contains($0) }.sorted()
        if decoded[activeSheetKey] == nil, let first = sheetOrder.first {
            activeSheetKey = first
        }
        let users = allUsers
        if selectedUser.isEmpty || !users.contains(selectedUser), let firstUser = users.first {
            selectedUser = firstUser
        }
        if calendarUser.isEmpty || !users.contains(calendarUser) {
            calendarUser = selectedUser
        }
        jumpToToday()
    }

    func alignWeekToSelectedDate() {
        guard let sh = activeSheet else { return }
        if let idx = sh.dates.firstIndex(where: { $0.date == selectedDate }) {
            weekStartIdx = max(0, min(max(0, sh.dates.count - 7), (idx / 7) * 7))
        } else if let first = sh.dates.first {
            selectedDate = first.date
            weekStartIdx = 0
        }
    }

    func selectSheet(_ key: String) {
        activeSheetKey = key
        if let sh = sheets[key] {
            let today = ShiftClassifier.todayIso()
            if sh.dates.contains(where: { $0.date == today }) {
                selectedDate = today
            } else {
                selectedDate = sh.dates.first?.date ?? ""
            }
            alignWeekToSelectedDate()
        }
    }

    func stepMonth(by delta: Int) {
        let list = chronologicalSheets
        guard let idx = list.firstIndex(of: activeSheetKey) else { return }
        let nextIdx = idx + delta
        if nextIdx >= 0 && nextIdx < list.count {
            selectSheet(list[nextIdx])
        }
    }

    func canStepMonth(by delta: Int) -> Bool {
        let list = chronologicalSheets
        guard let idx = list.firstIndex(of: activeSheetKey) else { return false }
        let nextIdx = idx + delta
        return nextIdx >= 0 && nextIdx < list.count
    }

    func jumpToToday() {
        let today = ShiftClassifier.todayIso()
        for key in sheetOrder {
            if let sh = sheets[key], sh.dates.contains(where: { $0.date == today }) {
                activeSheetKey = key
                selectedDate = today
                alignWeekToSelectedDate()
                return
            }
        }
        let chrono = chronologicalSheets
        if let last = chrono.last {
            activeSheetKey = last
            selectedDate = sheets[last]?.dates.first?.date ?? today
            alignWeekToSelectedDate()
        }
    }

    func shiftWeek(by delta: Int) {
        guard let sh = activeSheet else { return }
        let maxStart = max(0, sh.dates.count - 7)
        weekStartIdx = max(0, min(maxStart, weekStartIdx + delta))
        if weekStartIdx < sh.dates.count {
            selectedDate = sh.dates[weekStartIdx].date
        }
    }

    func computeStats(yearly: Bool) -> UserWorkStats {
        let targets: [SheetData] = yearly ? sheetOrder.compactMap { sheets[$0] } : (activeSheet.map { [$0] } ?? [])
        var workDays = 0, dayDays = 0, nightDays = 0, leaveDays = 0, reportDays = 0
        var totalHours = 0.0
        var perMonth: [(String, Int, Double)] = []
        var pastDays: [(String, String, ShiftInfo)] = []
        let today = ShiftClassifier.todayIso()

        for sh in targets {
            guard let person = sh.staff.first(where: { $0.name == selectedUser }) else { continue }
            var mWork = 0
            var mHours = 0.0
            for d in sh.dates {
                let info = ShiftClassifier.classify(person.shifts[d.date])
                switch info.category {
                case .day, .field:
                    workDays += 1; dayDays += 1; mWork += 1; totalHours += info.hours; mHours += info.hours
                case .night:
                    workDays += 1; nightDays += 1; mWork += 1; totalHours += info.hours; mHours += info.hours
                case .leave:
                    leaveDays += 1
                case .report:
                    reportDays += 1
                case .empty:
                    break
                }
                if !yearly && (info.category == .day || info.category == .night || info.category == .field) && d.date <= today {
                    pastDays.append((d.date, d.dayName, info))
                }
            }
            perMonth.append((sh.title, mWork, mHours))
        }
        return UserWorkStats(workDays: workDays, dayDays: dayDays, nightDays: nightDays, leaveDays: leaveDays, reportDays: reportDays, totalHours: totalHours, perMonth: perMonth, pastDays: pastDays)
    }

    // MARK: - Paylaşım İçin Tarih Aralığı Toplama (Madde 15)
    func collectShifts(for userName: String, from startDate: Date, to endDate: Date) -> [ShareScheduleDayItem] {
        let cal = Calendar.current
        let sDay = cal.startOfDay(for: min(startDate, endDate))
        let eDay = cal.startOfDay(for: max(startDate, endDate))

        // Tüm sayfalardan tarih haritası çıkar
        var dateLookup: [String: (entry: DateEntry, sheet: SheetData)] = [:]
        for key in chronologicalSheets {
            guard let sh = sheets[key] else { continue }
            for d in sh.dates {
                dateLookup[d.date] = (d, sh)
            }
        }

        let weekdayNames = ["PAZAR", "PAZARTESİ", "SALI", "ÇARŞAMBA", "PERŞEMBE", "CUMA", "CUMARTESİ"]
        var items: [ShareScheduleDayItem] = []
        var cursor = sDay
        var guardCount = 0
        while cursor <= eDay && guardCount < 93 {
            guardCount += 1
            let iso = ShiftClassifier.dateToIso(cursor)
            let wd = cal.component(.weekday, from: cursor)
            let fallbackDayName = weekdayNames[max(0, min(6, wd - 1))]
            if let found = dateLookup[iso] {
                let raw = found.sheet.staff.first(where: { $0.name == userName })?.shifts[iso]
                let info = ShiftClassifier.classify(raw)
                let hol = ShiftClassifier.holidayName(for: iso, in: found.sheet)
                let wknd = ShiftClassifier.isWeekend(found.entry)
                items.append(ShareScheduleDayItem(date: iso, dayName: found.entry.dayName.isEmpty ? fallbackDayName : found.entry.dayName, info: info, holidayName: hol, isWeekend: wknd))
            } else {
                let entry = DateEntry(date: iso, dayName: fallbackDayName)
                let hol = ShiftClassifier.holidayName(for: iso, in: nil)
                let wknd = wd == 1 || wd == 7
                items.append(ShareScheduleDayItem(date: iso, dayName: fallbackDayName, info: ShiftClassifier.classify(nil), holidayName: hol, isWeekend: wknd))
            }
            guard let next = cal.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
        }
        return items
    }

    func roleForUser(_ userName: String) -> String {
        if let r = activeSheet?.staff.first(where: { $0.name == userName })?.role, !r.isEmpty {
            return ShiftClassifier.normalizeRoleGroup(r)
        }
        for sh in sheets.values {
            if let r = sh.staff.first(where: { $0.name == userName })?.role, !r.isEmpty {
                return ShiftClassifier.normalizeRoleGroup(r)
            }
        }
        return "PERSONEL"
    }

    // MARK: - 6×2 Theme & Window Style (Madde 11–14)
    func setTheme(palette: AppThemePalette, mode: AppThemeMode) {
        themePalette = palette
        themeMode = mode
        savePrefs()
        applyWindowStyle()
    }

    func setThemeMode(_ mode: AppThemeMode) {
        themeMode = mode
        savePrefs()
        applyWindowStyle()
    }

    func applyWindowStyle() {
        let style: UIUserInterfaceStyle = theme.isDark ? .dark : .light
        for scene in UIApplication.shared.connectedScenes {
            if let ws = scene as? UIWindowScene {
                for window in ws.windows {
                    window.overrideUserInterfaceStyle = style
                }
            }
        }
    }

    // MARK: - Live Google Sheets Sync & Update Detection (Madde 16)
    func startAutoSyncTimer() {
        syncTimer?.invalidate()
        guard autoSyncEnabled else { return }
        let seconds: TimeInterval = syncInterval == .thirtyMin ? 1800 : 3600
        syncTimer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.checkForRemoteUpdates()
            }
        }
    }

    private func computeFingerprint(_ data: Data) -> String {
        var hash: UInt64 = 14695981039346656037
        for byte in data {
            hash ^= UInt64(byte)
            hash = hash &* 1099511628211
        }
        return String(format: "%016llx", hash)
    }

    private func isAllowedSyncUrl(_ raw: String, isGas: Bool) -> Bool {
        guard let url = URL(string: raw),
              url.scheme?.lowercased() == "https",
              let host = url.host?.lowercased() else { return false }
        if isGas {
            return host == "script.google.com" || host == "script.googleusercontent.com"
        }
        return host == "docs.google.com"
    }

    func checkForRemoteUpdates() async {
        guard !isSyncing else { return }
        let trimmedGas = gasUrl.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedExcel = excelUrl.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedGas.isEmpty && trimmedExcel.isEmpty {
            syncHealth = .updateAvailable
            lastSyncError = ""
            syncStatusText = "Ayarlardan link girin"
            return
        }
        let targetUrl: URL?
        if !trimmedGas.isEmpty {
            guard isAllowedSyncUrl(trimmedGas, isGas: true) else {
                syncHealth = .failed
                lastSyncError = "Yalnızca script.google.com HTTPS adresine izin verilir"
                syncStatusText = "Güvensiz link"
                savePrefs()
                return
            }
            targetUrl = URL(string: trimmedGas)
        } else if isAllowedSyncUrl(trimmedExcel, isGas: false), let (sheetId, gid) = extractSheetIds(from: trimmedExcel) {
            var comps = URLComponents()
            comps.scheme = "https"
            comps.host = "docs.google.com"
            comps.path = "/spreadsheets/d/\(sheetId)/gviz/tq"
            comps.queryItems = [URLQueryItem(name: "tqx", value: "out:csv"), URLQueryItem(name: "gid", value: gid)]
            targetUrl = comps.url
        } else {
            targetUrl = nil
        }

        guard let url = targetUrl else {
            syncHealth = .failed
            lastSyncError = "Geçersiz E-Tablo bağlantısı"
            syncStatusText = "Geçersiz link"
            savePrefs()
            return
        }

        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
                syncHealth = .failed
                lastSyncError = "Sunucu hatası (\(http.statusCode))"
                syncStatusText = "Aktarılamadı"
                savePrefs()
                return
            }
            if let text = String(data: data, encoding: .utf8),
               text.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("<!DOCTYPE") {
                syncHealth = .failed
                lastSyncError = "Gizli tablo — Apps Script URL gerekli"
                syncStatusText = "Aktarılamadı"
                savePrefs()
                return
            }
            let fp = computeFingerprint(data)
            if lastAppliedFingerprint.isEmpty || fp != lastAppliedFingerprint {
                syncHealth = .updateAvailable
                lastSyncError = ""
                syncStatusText = "Yeni güncelleme var"
            } else {
                syncHealth = .upToDate
                lastSyncError = ""
                syncStatusText = "Güncel"
            }
            savePrefs()
        } catch {
            syncHealth = .failed
            lastSyncError = "İnternet veya bağlantı hatası"
            syncStatusText = "Aktarılamadı"
            savePrefs()
        }
    }

    func syncNow() async {
        guard !isSyncing else { return }
        isSyncing = true
        syncStatusText = "Güncelleniyor..."
        defer { isSyncing = false }

        do {
            let trimmedGas = gasUrl.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedGas.isEmpty {
                guard isAllowedSyncUrl(trimmedGas, isGas: true), let url = URL(string: trimmedGas) else {
                    throw NSError(domain: "Sync", code: 400, userInfo: [NSLocalizedDescriptionKey: "Yalnızca script.google.com HTTPS adresine izin verilir"])
                }
                let (data, response) = try await URLSession.shared.data(from: url)
                if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
                    throw NSError(domain: "Sync", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "Sunucu hatası (\(http.statusCode))"])
                }
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    if let ok = json["ok"] as? Bool, ok == false {
                        let msg = (json["error"] as? String) ?? "Yetkisiz erişim (anahtar hatalı)"
                        throw NSError(domain: "Sync", code: 401, userInfo: [NSLocalizedDescriptionKey: msg])
                    }
                    if let rawSheets = json["sheets"] as? [String: [[String]]] {
                        var count = 0
                        for (name, rows) in rawSheets {
                            if let parsed = parseMatrix(rows, title: name) {
                                sheets[name] = parsed
                                if !sheetOrder.contains(name) { sheetOrder.insert(name, at: 0) }
                                count += 1
                            }
                        }
                        if count > 0 {
                            if rawSheets["ÖRNEK VARDİYA"] == nil {
                                sheets.removeValue(forKey: "ÖRNEK VARDİYA")
                                sheetOrder.removeAll { $0 == "ÖRNEK VARDİYA" }
                            }
                            saveCachedSheets()
                            if let firstUser = allUsers.first, selectedUser.isEmpty || !allUsers.contains(selectedUser) {
                                selectedUser = firstUser
                                calendarUser = firstUser
                            }
                            if sheets[activeSheetKey] == nil {
                                jumpToToday()
                            }
                            lastSyncDate = Date()
                            lastAppliedFingerprint = computeFingerprint(data)
                            syncHealth = .upToDate
                            lastSyncError = ""
                            syncStatusText = "Güncel (\(count) sekme)"
                            savePrefs()
                            return
                        }
                    }
                }
            }

            let trimmedExcel = excelUrl.trimmingCharacters(in: .whitespacesAndNewlines)
            var comps = URLComponents()
            comps.scheme = "https"
            comps.host = "docs.google.com"
            guard isAllowedSyncUrl(trimmedExcel, isGas: false),
                  let (sheetId, gid) = extractSheetIds(from: trimmedExcel) else {
                syncHealth = .failed
                lastSyncError = "Geçerli bir docs.google.com E-Tablo linki girin"
                syncStatusText = "Geçersiz link"
                savePrefs()
                return
            }
            comps.path = "/spreadsheets/d/\(sheetId)/gviz/tq"
            comps.queryItems = [URLQueryItem(name: "tqx", value: "out:csv"), URLQueryItem(name: "gid", value: gid)]
            guard let csvUrl = comps.url else {
                syncHealth = .failed
                lastSyncError = "Geçersiz E-Tablo linki"
                syncStatusText = "Geçersiz link"
                savePrefs()
                return
            }
            let (data, _) = try await URLSession.shared.data(from: csvUrl)
            guard let text = String(data: data, encoding: .utf8),
                  !text.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("<!DOCTYPE") else {
                syncHealth = .failed
                lastSyncError = "Gizli tablo — Profil ayarlarına Apps Script URL girin"
                syncStatusText = "Gizli tablo"
                savePrefs()
                return
            }
            let rows = parseCSV(text)
            if let parsed = parseMatrix(rows, title: "CANLI SEKME") {
                sheets.removeValue(forKey: "ÖRNEK VARDİYA")
                sheetOrder.removeAll { $0 == "ÖRNEK VARDİYA" }
                sheets["CANLI SEKME"] = parsed
                if !sheetOrder.contains("CANLI SEKME") { sheetOrder.insert("CANLI SEKME", at: 0) }
                saveCachedSheets()
                if let firstUser = allUsers.first, selectedUser.isEmpty || !allUsers.contains(selectedUser) {
                    selectedUser = firstUser
                    calendarUser = firstUser
                }
                activeSheetKey = "CANLI SEKME"
                alignWeekToSelectedDate()
                lastSyncDate = Date()
                lastAppliedFingerprint = computeFingerprint(data)
                syncHealth = .upToDate
                lastSyncError = ""
                syncStatusText = "Güncel"
                savePrefs()
            } else {
                syncHealth = .failed
                lastSyncError = "Tablo formatı okunamadı"
                syncStatusText = "Ayrıştırılamadı"
                savePrefs()
            }
        } catch {
            syncHealth = .failed
            lastSyncError = error.localizedDescription
            syncStatusText = "Aktarılamadı"
            savePrefs()
        }
    }

    private func extractSheetIds(from url: String) -> (String, String)? {
        guard let idRange = url.range(of: "/spreadsheets/d/") else { return nil }
        let afterId = url[idRange.upperBound...]
        let id = String(afterId.prefix(while: { $0 != "/" && $0 != "?" && $0 != "#" }))
        guard !id.isEmpty else { return nil }
        var gid = "0"
        if let gRange = url.range(of: "gid=") {
            gid = String(url[gRange.upperBound...].prefix(while: { $0.isNumber }))
        }
        return (id, gid.isEmpty ? "0" : gid)
    }

    private func parseCSV(_ text: String) -> [[String]] {
        var rows: [[String]] = []
        var row: [String] = []
        var cell = ""
        var inQuotes = false
        let chars = Array(text)
        var i = 0
        while i < chars.count {
            let ch = chars[i]
            if inQuotes {
                if ch == "\"" && i + 1 < chars.count && chars[i + 1] == "\"" {
                    cell.append("\""); i += 2; continue
                } else if ch == "\"" {
                    inQuotes = false
                } else {
                    cell.append(ch)
                }
            } else {
                if ch == "\"" { inQuotes = true }
                else if ch == "," { row.append(cell); cell = "" }
                else if ch == "\n" { row.append(cell); rows.append(row); row = []; cell = "" }
                else if ch != "\r" { cell.append(ch) }
            }
            i += 1
        }
        if !cell.isEmpty || !row.isEmpty { row.append(cell); rows.append(row) }
        return rows
    }

    private func parseMatrix(_ rows: [[String]], title: String) -> SheetData? {
        guard let hIdx = rows.prefix(12).firstIndex(where: { ($0.first ?? "").uppercased().contains("AD SOYAD") }) else { return nil }
        let hRow = rows[hIdx]
        let dRow = hIdx + 1 < rows.count ? rows[hIdx + 1] : []
        let hasDays = dRow.dropFirst(2).prefix(5).contains { $0.uppercased().contains("PAZ") || $0.uppercased().contains("SAL") || $0.uppercased().contains("CUM") }

        var dates: [(col: Int, entry: DateEntry)] = []
        for c in 2..<hRow.count {
            let norm = normalizeDate(hRow[c])
            if !norm.isEmpty {
                let dn = hasDays && c < dRow.count ? dRow[c].trimmingCharacters(in: .whitespacesAndNewlines) : ""
                dates.append((c, DateEntry(date: norm, dayName: dn)))
            }
        }
        guard !dates.isEmpty else { return nil }

        var staff: [StaffMember] = []
        var icapci: [String: String] = [:]
        let startRow = hasDays ? hIdx + 2 : hIdx + 1
        for r in startRow..<rows.count {
            let row = rows[r]
            guard let first = row.first else { continue }
            let name = first.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { continue }
            let role = row.count > 1 ? row[1].trimmingCharacters(in: .whitespacesAndNewlines) : ""
            if name.uppercased().contains("İCAP") || name.uppercased().contains("ICAP") {
                for d in dates where d.col < row.count {
                    let v = row[d.col].trimmingCharacters(in: .whitespacesAndNewlines)
                    if !v.isEmpty { icapci[d.entry.date] = v }
                }
                continue
            }
            var shifts: [String: String] = [:]
            for d in dates where d.col < row.count {
                let v = row[d.col].trimmingCharacters(in: .whitespacesAndNewlines)
                if !v.isEmpty { shifts[d.entry.date] = v }
            }
            staff.append(StaffMember(name: name, role: role, shifts: shifts))
        }
        return staff.isEmpty ? nil : SheetData(title: title, dates: dates.map { $0.entry }, staff: staff, icapci: icapci)
    }

    private func normalizeDate(_ raw: String) -> String {
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.count >= 10 && s.contains("-") { return String(s.prefix(10)) }
        let parts = s.replacingOccurrences(of: "/", with: ".").split(separator: ".")
        if parts.count == 3, let d = Int(parts[0]), let m = Int(parts[1]), let y = Int(parts[2]) {
            let fullY = y < 100 ? 2000 + y : y
            return String(format: "%04d-%02d-%02d", fullY, m, d)
        }
        return ""
    }

    // MARK: - Native iOS System Alarms (UNUserNotificationCenter + EventKit System Alarm) (Madde 10)
    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            Task { @MainActor in
                self.notificationStatus = granted ? "İzin Verildi (Aktif)" : "Reddedildi (Ayarlardan açın)"
                if granted { self.scheduleAllAlarms() }
            }
        }
    }

    func refreshNotificationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            Task { @MainActor in
                switch settings.authorizationStatus {
                case .authorized, .provisional: self.notificationStatus = "İzin Verildi (Aktif)"
                case .denied: self.notificationStatus = "Reddedildi"
                default: self.notificationStatus = "İzin Bekleniyor"
                }
            }
        }
    }

    func requestCalendarPermission() {
        if #available(iOS 17.0, *) {
            eventStore.requestFullAccessToEvents { granted, _ in
                Task { @MainActor in
                    self.calendarPermissionStatus = granted ? "Sistem Takvim Alarmı Aktif" : "Reddedildi (Ayarlardan açın)"
                    if granted { self.syncAllAlarmsToSystemCalendar() }
                }
            }
        } else {
            eventStore.requestAccess(to: .event) { granted, _ in
                Task { @MainActor in
                    self.calendarPermissionStatus = granted ? "Sistem Takvim Alarmı Aktif" : "Reddedildi (Ayarlardan açın)"
                    if granted { self.syncAllAlarmsToSystemCalendar() }
                }
            }
        }
    }

    func refreshCalendarStatus() {
        let status = EKEventStore.authorizationStatus(for: .event)
        if #available(iOS 17.0, *) {
            switch status {
            case .fullAccess, .writeOnly, .authorized:
                calendarPermissionStatus = "Sistem Takvim Alarmı Aktif"
            case .denied, .restricted:
                calendarPermissionStatus = "Reddedildi"
            default:
                calendarPermissionStatus = "İzin Bekleniyor"
            }
        } else {
            switch status {
            case .authorized:
                calendarPermissionStatus = "Sistem Takvim Alarmı Aktif"
            case .denied, .restricted:
                calendarPermissionStatus = "Reddedildi"
            default:
                calendarPermissionStatus = "İzin Bekleniyor"
            }
        }
    }

    private func hasCalendarAccess() -> Bool {
        let status = EKEventStore.authorizationStatus(for: .event)
        if #available(iOS 17.0, *) {
            return status == .fullAccess || status == .writeOnly || status == .authorized
        }
        return status == .authorized
    }

    func addAlarm(hour: Int, minute: Int, label: String) {
        let item = CustomAlarm(
            id: UUID().uuidString,
            hour: hour,
            minute: minute,
            label: label.isEmpty ? "Vardiya Alarmı" : label,
            enabled: true,
            isAppManaged: true,
            ekEventIdentifier: nil,
            syncedToSystem: false
        )
        alarms.insert(item, at: 0)
        syncSingleAlarmToSystemCalendar(index: 0)
        savePrefs()
        scheduleAllAlarms()
    }

    func updateAlarm(_ id: String, hour: Int, minute: Int, label: String) {
        guard let idx = alarms.firstIndex(where: { $0.id == id && $0.isAppManaged }) else { return }
        alarms[idx].hour = hour
        alarms[idx].minute = minute
        alarms[idx].label = label.isEmpty ? "Vardiya Alarmı" : label
        syncSingleAlarmToSystemCalendar(index: idx)
        savePrefs()
        scheduleAllAlarms()
    }

    func toggleAlarm(_ id: String) {
        guard let idx = alarms.firstIndex(where: { $0.id == id && $0.isAppManaged }) else { return }
        alarms[idx].enabled.toggle()
        syncSingleAlarmToSystemCalendar(index: idx)
        savePrefs()
        scheduleAllAlarms()
    }

    func deleteAlarm(_ id: String) {
        guard let idx = alarms.firstIndex(where: { $0.id == id && $0.isAppManaged }) else { return }
        removeSystemCalendarEvent(for: alarms[idx])
        alarms.remove(at: idx)
        savePrefs()
        scheduleAllAlarms()
    }

    private func removeSystemCalendarEvent(for alarm: CustomAlarm) {
        guard alarm.isAppManaged, hasCalendarAccess(), let eventId = alarm.ekEventIdentifier,
              let ev = eventStore.event(withIdentifier: eventId) else { return }
        try? eventStore.remove(ev, span: .futureEvents, commit: true)
    }

    private func syncSingleAlarmToSystemCalendar(index: Int) {
        guard index >= 0 && index < alarms.count, alarms[index].isAppManaged else { return }
        guard hasCalendarAccess(), let defaultCal = eventStore.defaultCalendarForNewEvents else {
            alarms[index].syncedToSystem = false
            return
        }

        // Eski kaydı kaldır
        removeSystemCalendarEvent(for: alarms[index])

        guard alarms[index].enabled else {
            alarms[index].ekEventIdentifier = nil
            alarms[index].syncedToSystem = false
            return
        }

        let cal = Calendar.current
        var comps = cal.dateComponents([.year, .month, .day], from: Date())
        comps.hour = alarms[index].hour
        comps.minute = alarms[index].minute
        var fireDate = cal.date(from: comps) ?? Date()
        if fireDate < Date() {
            fireDate = cal.date(byAdding: .day, value: 1, to: fireDate) ?? fireDate
        }

        let ev = EKEvent(eventStore: eventStore)
        ev.calendar = defaultCal
        ev.title = "⏰ Bakımevi Vardiya: \(alarms[index].label)"
        ev.notes = "Bakımevi Vardiya uygulaması tarafından kurulan sistem alarmı [bv_alarm:\(alarms[index].id)]"
        ev.startDate = fireDate
        ev.endDate = fireDate.addingTimeInterval(900)
        ev.addAlarm(EKAlarm(relativeOffset: 0))
        ev.addRecurrenceRule(EKRecurrenceRule(recurrenceWith: .daily, interval: 1, end: nil))

        do {
            try eventStore.save(ev, span: .futureEvents, commit: true)
            alarms[index].ekEventIdentifier = ev.eventIdentifier
            alarms[index].syncedToSystem = true
        } catch {
            alarms[index].syncedToSystem = false
        }
    }

    func syncAllAlarmsToSystemCalendar() {
        for i in alarms.indices {
            syncSingleAlarmToSystemCalendar(index: i)
        }
        savePrefs()
    }

    func scheduleAllAlarms() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        for alarm in alarms where alarm.enabled && alarm.isAppManaged {
            let content = UNMutableNotificationContent()
            content.title = "⏰ Bakımevi Vardiya Alarmı"
            content.body = "\(alarm.formattedTime) — \(alarm.label)"
            content.sound = .default
            content.interruptionLevel = .timeSensitive
            var comps = DateComponents()
            comps.hour = alarm.hour
            comps.minute = alarm.minute
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            let req = UNNotificationRequest(identifier: "bv_alarm_\(alarm.id)", content: content, trigger: trigger)
            center.add(req)
        }
    }

    // MARK: - Madde 8: URL Kilidi & Kaydetme
    func saveAndLockUrls(sheetUrl: String, scriptUrl: String) -> String {
        let s = sheetUrl.trimmingCharacters(in: .whitespacesAndNewlines)
        let g = scriptUrl.trimmingCharacters(in: .whitespacesAndNewlines)
        if !s.isEmpty && !isAllowedSyncUrl(s, isGas: false) {
            return "Yalnızca docs.google.com HTTPS E-Tablo linkine izin verilir."
        }
        if !g.isEmpty && !isAllowedSyncUrl(g, isGas: true) {
            return "Yalnızca script.google.com HTTPS Apps Script adresine izin verilir."
        }
        excelUrl = s
        gasUrl = g
        urlsLocked = true
        savePrefs()
        notifyViaPet("Linkler kaydedildi ve kilitlendi! Artık silinmeyecek.")
        return "Linkler kaydedildi ve kilitlendi."
    }

    // MARK: - Madde 12 & 13: Asistan Soru-Cevap & Bildirim Motoru
    func notifyViaPet(_ text: String) {
        petNotificationText = text
    }

    func petQuickSummary(period: String) -> String {
        let user = selectedUser
        let today = ShiftClassifier.todayIso()
        guard let sh = activeSheet else { return "Aktif vardiya tablosu yüklenmedi." }
        let person = sh.staff.first(where: { $0.name == user })

        if period == "daily" {
            let raw = person?.shifts[today] ?? person?.shifts[selectedDate]
            let info = ShiftClassifier.classify(raw)
            let icap = sh.icapci[today] ?? sh.icapci[selectedDate] ?? "Atanmamış"
            return "📅 Günlük Özet (\(ShiftClassifier.shortDate(today))):\n• \(user): \(info.label)\n• İcapçı Hekim: \(icap)"
        } else if period == "weekly" {
            let slice = Array(sh.dates.dropFirst(weekStartIdx).prefix(7))
            var work = 0, off = 0, hrs = 0.0
            var lines: [String] = []
            for d in slice {
                let inf = ShiftClassifier.classify(person?.shifts[d.date])
                if inf.category == .day || inf.category == .night || inf.category == .field {
                    work += 1; hrs += inf.hours
                } else if inf.category == .leave || inf.category == .report {
                    off += 1
                }
                lines.append("• \(ShiftClassifier.shortDate(d.date)) \(ShiftClassifier.shortDay(d.dayName)): \(inf.short)")
            }
            return "📆 Haftalık Çalışma Özeti:\n\(work) çalışma günü (\(Int(hrs.rounded())) sa) • \(off) izin\n" + lines.joined(separator: "\n")
        } else {
            let st = computeStats(yearly: false)
            return "🗓️ Aylık Özet (\(sh.title)):\n• Çalışma: \(st.workDays) gün (\(st.dayDays) gündüz, \(st.nightDays) gece)\n• Toplam Saat: \(Int(st.totalHours.rounded())) saat\n• İzinli / Yok: \(st.leaveDays + st.reportDays) gün"
        }
    }

    func answerPetQuestion(_ rawQuery: String) -> String {
        let q = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(with: Locale(identifier: "tr_TR"))
        if q.isEmpty { return "Bana günlük, haftalık, aylık çalışma günlerini, yarınki vardiyanı, izinlerini veya icapçıyı sorabilirsin!" }
        if q.contains("güncelle") || q.contains("senkron") || q.contains("yenile") {
            Task { await syncNow() }
            return "E-Tablo güncellemesini başlattım! Yeni veri gelirse hemen haber vereceğim."
        }
        if q.contains("günlük") || q.contains("bugün") {
            return petQuickSummary(period: "daily")
        }
        if q.contains("hafta") {
            return petQuickSummary(period: "weekly")
        }
        if q.contains("aylık") || q.contains("bu ay") || q.contains("kaç gün") || q.contains("saat") {
            return petQuickSummary(period: "monthly")
        }
        if q.contains("yarın") {
            let tmr = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
            let iso = ShiftClassifier.dateToIso(tmr)
            for sh in sheets.values {
                if let p = sh.staff.first(where: { $0.name == selectedUser }), let val = p.shifts[iso] {
                    let inf = ShiftClassifier.classify(val)
                    return "➡️ Yarın (\(ShiftClassifier.shortDate(iso))): \(inf.label)\nİcapçı: \(sh.icapci[iso] ?? "Atanmamış")"
                }
            }
            return "Yarın (\(ShiftClassifier.shortDate(iso))) için kayıt bulunamadı."
        }
        if q.contains("izin") || q.contains("tatil") || q.contains("rapor") {
            let st = computeStats(yearly: false)
            return "🌿 Bu ay toplam \(st.leaveDays + st.reportDays) izinli/yok günün var."
        }
        if q.contains("gece") || q.contains("nöbet") {
            let st = computeStats(yearly: false)
            return "🌙 Bu ay toplam \(st.nightDays) gece nöbetin görünüyor."
        }
        if q.contains("icap") || q.contains("hekim") {
            let today = ShiftClassifier.todayIso()
            let icap = activeSheet?.icapci[today] ?? activeSheet?.icapci[selectedDate] ?? "Atanmamış"
            return "🩺 İcapçı Hekim (\(ShiftClassifier.shortDate(selectedDate))): \(icap)"
        }
        if q.contains("yıllık") || q.contains("toplam") {
            let st = computeStats(yearly: true)
            return "📊 Yıllık Toplam: \(st.workDays) çalışma günü, \(Int(st.totalHours.rounded())) saat, \(st.leaveDays) izin."
        }
        return "\(selectedPet.name): Günlük, haftalık veya aylık çalışma günlerini, yarınki vardiyanı, gece nöbetlerini ya da icapçı hekimi sorabilirsin!"
    }

    // MARK: - Persistence
    func savePrefs() {
        defaults.set(themePalette.rawValue, forKey: "bv_theme_palette")
        defaults.set(themeMode.rawValue, forKey: "bv_theme_mode")
        defaults.set(selectedUser, forKey: "bv_user")
        defaults.set(excelUrl, forKey: "bv_url")
        defaults.set(gasUrl, forKey: "bv_gas")
        defaults.set(urlsLocked, forKey: "bv_urls_locked")
        defaults.set(selectedPet.rawValue, forKey: "bv_pet_id")
        defaults.set(selectedLogo.rawValue, forKey: "bv_app_logo")
        defaults.set(calendarTheme, forKey: "bv_cal_theme")
        defaults.set(petEnabled, forKey: "bv_pet_enabled")
        defaults.set(autoSyncEnabled, forKey: "bv_autosync")
        defaults.set(syncInterval.rawValue, forKey: "bv_interval")
        defaults.set(autoShiftAlarm, forKey: "bv_autoalarm")
        defaults.set(autoAlarmLeadMinutes, forKey: "bv_lead")
        defaults.set(syncHealth.rawValue, forKey: "bv_sync_health")
        defaults.set(lastSyncError, forKey: "bv_sync_err")
        defaults.set(lastAppliedFingerprint, forKey: "bv_sync_fp")
        if let d = lastSyncDate {
            defaults.set(d.timeIntervalSince1970, forKey: "bv_last_sync_ts")
        }
        if let encoded = try? JSONEncoder().encode(alarms) {
            defaults.set(encoded, forKey: "bv_alarms")
        }
    }

    private func loadPrefs() {
        if let p = defaults.string(forKey: "bv_theme_palette"), let parsed = AppThemePalette(rawValue: p) { themePalette = parsed }
        if let m = defaults.string(forKey: "bv_theme_mode"), let parsed = AppThemeMode(rawValue: m) { themeMode = parsed }
        if let u = defaults.string(forKey: "bv_user"), !u.isEmpty { selectedUser = u }
        if let url = defaults.string(forKey: "bv_url"), !url.isEmpty { excelUrl = url }
        if let g = defaults.string(forKey: "bv_gas") { gasUrl = g }
        if defaults.object(forKey: "bv_urls_locked") != nil { urlsLocked = defaults.bool(forKey: "bv_urls_locked") }
        if let pid = defaults.string(forKey: "bv_pet_id"), let parsed = PetAssistantId(rawValue: pid) { selectedPet = parsed }
        if let lid = defaults.string(forKey: "bv_app_logo"), let parsed = AppLogoChoice(rawValue: lid) { selectedLogo = parsed }
        if let ct = defaults.string(forKey: "bv_cal_theme"), (ct == "classic" || ct == "guard_dogs") { calendarTheme = ct }
        if defaults.object(forKey: "bv_pet_enabled") != nil { petEnabled = defaults.bool(forKey: "bv_pet_enabled") }
        if defaults.object(forKey: "bv_autosync") != nil { autoSyncEnabled = defaults.bool(forKey: "bv_autosync") }
        if let iv = defaults.string(forKey: "bv_interval"), let parsed = SyncIntervalOption(rawValue: iv) { syncInterval = parsed }
        if defaults.object(forKey: "bv_autoalarm") != nil { autoShiftAlarm = defaults.bool(forKey: "bv_autoalarm") }
        let lead = defaults.integer(forKey: "bv_lead")
        if lead > 0 { autoAlarmLeadMinutes = lead }
        if let h = defaults.string(forKey: "bv_sync_health"), let parsed = SyncHealthState(rawValue: h) { syncHealth = parsed }
        if let err = defaults.string(forKey: "bv_sync_err") { lastSyncError = err }
        if let fp = defaults.string(forKey: "bv_sync_fp") { lastAppliedFingerprint = fp }
        let ts = defaults.double(forKey: "bv_last_sync_ts")
        if ts > 0 { lastSyncDate = Date(timeIntervalSince1970: ts) }
        if let data = defaults.data(forKey: "bv_alarms"), let decoded = try? JSONDecoder().decode([CustomAlarm].self, from: data) {
            alarms = decoded
        }
    }
}
