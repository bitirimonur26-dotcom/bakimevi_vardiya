import SwiftUI
import UIKit

// MARK: - iOS Sistem Paylaşım Penceresi (UIActivityViewController)
struct SharePngPayload: Identifiable {
    let id = UUID()
    let fileURL: URL
    let image: UIImage
}

func saveExportPngToTemp(_ image: UIImage, prefix: String) -> SharePngPayload? {
    guard let data = image.pngData() else { return nil }
    let fname = "\(prefix)_\(Int(Date().timeIntervalSince1970)).png"
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(fname)
    do {
        try data.write(to: url, options: .atomic)
        return SharePngPayload(fileURL: url, image: image)
    } catch {
        return nil
    }
}

struct ActivityShareView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Madde 5 & 6: Retro & Sert Koruma Köpekleri Takvim Yaprağı PNG Kartı (ImageRenderer Eager Grid)
struct ScheduleExportCardView: View {
    let userName: String
    let roleName: String
    let rangeTitle: String
    let items: [ShareScheduleDayItem]
    let theme: ResolvedTheme
    var logoAssetName: String = "logo_pastel"
    var isGuardDogsTheme: Bool = false

    private var retro: RetroMonthPalette {
        RetroMonthPalette.forIsoDate(items.first?.date ?? ShiftClassifier.todayIso())
    }

    private var workCount: Int {
        items.filter { $0.info.category == .day || $0.info.category == .night || $0.info.category == .field }.count
    }

    private var totalHours: Int {
        Int(items.reduce(0.0) { $0 + $1.info.hours }.rounded())
    }

    private var leaveCount: Int {
        items.filter { $0.info.category == .leave || $0.info.category == .report }.count
    }

    // Eager 7'li satır bölme (LazyVGrid yerine VStack/HStack -> ImageRenderer'da sıfır eksik hücre)
    private var itemRows: [[ShareScheduleDayItem]] {
        var rows: [[ShareScheduleDayItem]] = []
        var idx = 0
        while idx < items.count {
            let end = min(idx + 7, items.count)
            rows.append(Array(items[idx..<end]))
            idx = end
        }
        return rows
    }

    var body: some View {
        let headerBg = isGuardDogsTheme ? Color(hex: "181210") : retro.headerBg
        let paperBg = isGuardDogsTheme ? Color(hex: "221B18") : retro.paperBg
        let borderCol = isGuardDogsTheme ? Color(hex: "D97706") : retro.border
        let accentCol = isGuardDogsTheme ? Color(hex: "F59E0B") : retro.accent

        VStack(alignment: .leading, spacing: 0) {
            if isGuardDogsTheme {
                ZStack(alignment: .bottomLeading) {
                    if let banner = UIImage(named: "cal_guard_dogs") {
                        Image(uiImage: banner)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 440, height: 150)
                            .clipped()
                    } else {
                        headerBg.frame(width: 440, height: 150)
                    }
                    LinearGradient(
                        colors: [Color.black.opacity(0.08), Color.black.opacity(0.86)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(width: 440, height: 150)

                    HStack(spacing: 10) {
                        if let uiImg = UIImage(named: logoAssetName) ?? UIImage(named: "AppLogo") {
                            Image(uiImage: uiImg)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 40, height: 40)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(hex: "F59E0B"), lineWidth: 1.5))
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("SERT KORUMA KÖPEKLERİ • TAKVİM")
                                .font(.system(size: 10, weight: .black))
                                .foregroundColor(Color(hex: "FBBF24"))
                            Text(userName)
                                .font(.system(size: 18, weight: .heavy))
                                .foregroundColor(.white)
                            Text("\(roleName) • \(rangeTitle)")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(Color.white.opacity(0.88))
                        }
                        Spacer()
                    }
                    .padding(14)
                }
            } else {
                VStack(spacing: 8) {
                    HStack(spacing: 22) {
                        ForEach(0..<10, id: \.self) { _ in
                            Circle()
                                .fill(Color.white.opacity(0.85))
                                .frame(width: 9, height: 9)
                                .overlay(Circle().stroke(Color.black.opacity(0.25), lineWidth: 1))
                        }
                    }
                    .padding(.top, 8)

                    HStack(spacing: 10) {
                        if let uiImg = UIImage(named: logoAssetName) ?? UIImage(named: "AppLogo") {
                            Image(uiImage: uiImg)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 40, height: 40)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("BAKIMEVİ VARDİYA • RETRO TAKVİM")
                                .font(.system(size: 10.5, weight: .black))
                                .foregroundColor(retro.headerFg.opacity(0.9))
                            Text(userName)
                                .font(.system(size: 18, weight: .heavy))
                                .foregroundColor(retro.headerFg)
                            Text("\(roleName) • \(rangeTitle)")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(retro.headerFg.opacity(0.88))
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }
                .frame(maxWidth: .infinity)
                .background(headerBg)
            }

            // Takvim gövdesi
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    summaryChip(title: "Çalışma", value: "\(workCount) gün", color: isGuardDogsTheme ? Color(hex: "FDE68A") : retro.accent, bg: isGuardDogsTheme ? Color(hex: "2D221D") : retro.badgeBg, borderCol: borderCol)
                    summaryChip(title: "Toplam Saat", value: "\(totalHours) sa", color: isGuardDogsTheme ? Color.white : Color(hex: "1E293B"), bg: isGuardDogsTheme ? Color(hex: "2D221D") : Color.white, borderCol: borderCol)
                    summaryChip(title: "İzin / Tatil", value: "\(leaveCount) gün", color: isGuardDogsTheme ? Color(hex: "6EE7B7") : Color(hex: "065F46"), bg: isGuardDogsTheme ? Color(hex: "1B2E26") : Color(hex: "D1FAE5"), borderCol: borderCol)
                }

                VStack(spacing: 6) {
                    ForEach(Array(itemRows.enumerated()), id: \.offset) { _, row in
                        HStack(spacing: 5) {
                            ForEach(row) { item in
                                let pill = ResolvedTheme(palette: theme.palette, mode: .light).pillColors(for: item.info.category)
                                let topBg = item.holidayName != nil
                                    ? Color(hex: "B91C1C")
                                    : (item.isWeekend ? Color(hex: "C2410C") : (isGuardDogsTheme ? Color(hex: "7F1D1D") : retro.headerBg))
                                VStack(spacing: 0) {
                                    Text(ShiftClassifier.shortDay(item.dayName).uppercased())
                                        .font(.system(size: 8.5, weight: .black))
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 3)
                                        .background(topBg)

                                    VStack(spacing: 2) {
                                        Text(String(item.date.suffix(2)))
                                            .font(.system(size: 14.5, weight: .black))
                                            .foregroundColor(isGuardDogsTheme ? Color(hex: "F8FAFC") : Color(hex: "111827"))
                                        Text(item.info.line1)
                                            .font(.system(size: 8.5, weight: .heavy))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.65)
                                            .padding(.horizontal, 2)
                                            .padding(.vertical, 2)
                                            .frame(maxWidth: .infinity)
                                            .background(pill.bg)
                                            .foregroundColor(pill.fg)
                                            .cornerRadius(4)
                                    }
                                    .padding(4)
                                }
                                .frame(maxWidth: .infinity)
                                .background(isGuardDogsTheme ? Color(hex: "2C231F") : Color.white)
                                .overlay(RoundedRectangle(cornerRadius: 7).stroke(borderCol.opacity(0.65), lineWidth: 1.2))
                                .cornerRadius(7)
                            }
                            if row.count < 7 {
                                ForEach(0..<(7 - row.count), id: \.self) { _ in
                                    Color.clear.frame(maxWidth: .infinity)
                                }
                            }
                        }
                    }
                }

                HStack {
                    Text("Bakımevi Vardiya • \(ShiftClassifier.formatSyncTimestamp(Date()))")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundColor(isGuardDogsTheme ? Color(hex: "CBD5E1") : Color(hex: "475569"))
                    Spacer()
                    Text(isGuardDogsTheme ? "🐾 Sert Koruma • \(items.count) gün" : "\(items.count) gün • Ay #\(retro.month)")
                        .font(.system(size: 9.5, weight: .black))
                        .foregroundColor(accentCol)
                }
            }
            .padding(14)
            .background(paperBg)
        }
        .frame(width: 440)
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(borderCol, lineWidth: 2))
        .cornerRadius(18)
    }

    private func summaryChip(title: String, value: String, color: Color, bg: Color, borderCol: Color) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title).font(.system(size: 9.5, weight: .bold)).foregroundColor(color.opacity(0.85))
            Text(value).font(.system(size: 13.5, weight: .heavy)).foregroundColor(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(bg)
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(borderCol.opacity(0.35), lineWidth: 1))
        .cornerRadius(9)
    }
}

// MARK: - Madde 4: Excel Tablosu PNG Dışa Aktarma Kartı & Ekranı
struct ExcelExportTableView: View {
    let title: String
    let dates: [DateEntry]
    let staff: [StaffMember]
    let sheet: SheetData
    let theme: ResolvedTheme

    var body: some View {
        let lightTheme = ResolvedTheme(palette: theme.palette, mode: .light)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("BAKIMEVİ VARDİYA • EXCEL TABLOSU")
                        .font(.system(size: 11, weight: .black))
                        .foregroundColor(lightTheme.heading)
                    Text("\(title) • \(staff.count) Personel • \(dates.count) Gün")
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundColor(lightTheme.text)
                }
                Spacer()
                Text(ShiftClassifier.formatSyncTimestamp(Date()))
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(lightTheme.muted)
            }
            .padding(.bottom, 4)

            // Başlık satırı
            HStack(spacing: 3) {
                Text("PERSONEL")
                    .font(.system(size: 10, weight: .black))
                    .foregroundColor(.white)
                    .frame(width: 140, height: 28, alignment: .leading)
                    .padding(.horizontal, 6)
                    .background(lightTheme.heading)
                    .cornerRadius(5)

                ForEach(dates) { d in
                    let isHol = ShiftClassifier.isOfficialHoliday(d, in: sheet)
                    let isWknd = ShiftClassifier.isWeekend(d)
                    VStack(spacing: 0) {
                        Text(String(d.date.suffix(2)))
                            .font(.system(size: 10, weight: .black))
                        Text(isHol ? "R.T" : ShiftClassifier.shortDay(d.dayName))
                            .font(.system(size: 7.5, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(width: 38, height: 28)
                    .background(isHol ? Color(hex: "B91C1C") : (isWknd ? Color(hex: "C2410C") : lightTheme.heading))
                    .cornerRadius(5)
                }
            }

            // Personel satırları (her personel sabit benzersiz renkte)
            ForEach(staff) { p in
                let sc = ShiftClassifier.staffColor(for: p.name, isDark: false)
                HStack(spacing: 3) {
                    HStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 2).fill(sc.bar).frame(width: 4, height: 20)
                        Text(p.name)
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundColor(sc.fg)
                            .lineLimit(1)
                    }
                    .frame(width: 140, height: 24, alignment: .leading)
                    .padding(.horizontal, 6)
                    .background(sc.bg)
                    .cornerRadius(5)

                    ForEach(dates) { d in
                        let inf = ShiftClassifier.classify(p.shifts[d.date])
                        let pill = lightTheme.pillColors(for: inf.category)
                        Text(inf.short)
                            .font(.system(size: 8.5, weight: .heavy))
                            .foregroundColor(pill.fg)
                            .frame(width: 38, height: 24)
                            .background(pill.bg)
                            .cornerRadius(4)
                    }
                }
            }
        }
        .padding(14)
        .background(Color.white)
    }
}

struct ExcelExportSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let filteredStaff: [StaffMember]
    @State private var selectedSheetKey: String = ""
    @State private var startDate: Date = Date()
    @State private var endDate: Date = Date()
    @State private var useFullMonth: Bool = true
    @State private var sharePayload: SharePngPayload? = nil
    @State private var previewImage: UIImage? = nil
    @State private var statusMessage: String? = nil

    private var targetSheet: SheetData? {
        store.sheets[selectedSheetKey] ?? store.activeSheet
    }

    private var exportDates: [DateEntry] {
        guard let sh = targetSheet else { return [] }
        if useFullMonth { return sh.dates }
        let sIso = ShiftClassifier.dateToIso(min(startDate, endDate))
        let eIso = ShiftClassifier.dateToIso(max(startDate, endDate))
        return sh.dates.filter { $0.date >= sIso && $0.date <= eIso }
    }

    private var exportStaff: [StaffMember] {
        guard let sh = targetSheet else { return [] }
        if filteredStaff.isEmpty || selectedSheetKey != store.activeSheetKey {
            return sh.staff
        }
        return filteredStaff
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Ay Seçimi") {
                    Picker("Ay", selection: $selectedSheetKey) {
                        ForEach(store.chronologicalSheets, id: \.self) { key in
                            Text(key).tag(key)
                        }
                    }
                    Toggle("Tüm Ayı Dışa Aktar", isOn: $useFullMonth)
                }

                if !useFullMonth {
                    Section("Özel Tarih Aralığı") {
                        DatePicker("Başlangıç", selection: $startDate, displayedComponents: .date)
                            .environment(\.locale, Locale(identifier: "tr_TR"))
                        DatePicker("Bitiş", selection: $endDate, displayedComponents: .date)
                            .environment(\.locale, Locale(identifier: "tr_TR"))
                    }
                }

                Section("PNG Çıktısı") {
                    Text("\(exportStaff.count) personel • \(exportDates.count) gün yüksek çözünürlüklü PNG olarak hazırlanacak.")
                        .font(.subheadline)
                        .foregroundColor(store.theme.muted)

                    if let msg = statusMessage {
                        Text(msg)
                            .font(.caption.bold())
                            .foregroundColor(store.theme.accent)
                    }

                    if let img = previewImage {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 160)
                            .cornerRadius(10)
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(store.theme.cardBorder, lineWidth: 1))
                    }

                    Button {
                        exportPng()
                    } label: {
                        Label("Excel Tablosunu PNG Olarak Paylaş", systemImage: "photo.on.rectangle.angled")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(store.theme.accent)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }
                    .buttonStyle(.plain)
                    .disabled(exportDates.isEmpty || exportStaff.isEmpty)
                }
            }
            .navigationTitle("Excel PNG Çıktısı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") { dismiss() }
                }
            }
            .onAppear {
                selectedSheetKey = store.activeSheetKey
                if let sh = store.activeSheet {
                    startDate = sh.dates.first.flatMap { ShiftClassifier.isoToDate($0.date) } ?? Date()
                    endDate = sh.dates.last.flatMap { ShiftClassifier.isoToDate($0.date) } ?? Date()
                }
            }
            .sheet(item: $sharePayload) { payload in
                ActivityShareView(items: [payload.fileURL])
            }
        }
    }

    @MainActor
    private func exportPng() {
        guard let sh = targetSheet, !exportDates.isEmpty, !exportStaff.isEmpty else {
            statusMessage = "Dışa aktarılacak veri bulunamadı."
            return
        }
        let view = ExcelExportTableView(
            title: sh.title,
            dates: exportDates,
            staff: exportStaff,
            sheet: sh,
            theme: store.theme
        )
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2.0
        guard let uiImage = renderer.uiImage,
              let payload = saveExportPngToTemp(uiImage, prefix: "bakimevi_excel") else {
            statusMessage = "PNG oluşturulamadı, lütfen tekrar deneyin."
            return
        }
        previewImage = uiImage
        statusMessage = "PNG hazır (\(Int(uiImage.size.width))×\(Int(uiImage.size.height)) px)"
        sharePayload = payload
    }
}

// MARK: - Vardiya Görseli Paylaşım Ekranı (Madde 6)
struct ShareScheduleSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let userName: String

    @State private var preset: ShareRangePreset = .month
    @State private var startDate: Date = Date()
    @State private var endDate: Date = Date()
    @State private var sharePayload: SharePngPayload? = nil
    @State private var statusMessage: String? = nil

    private var scheduleItems: [ShareScheduleDayItem] {
        store.collectShifts(for: userName, from: startDate, to: endDate)
    }

    private var rangeTitle: String {
        let s = ShiftClassifier.dateToIso(min(startDate, endDate))
        let e = ShiftClassifier.dateToIso(max(startDate, endDate))
        return "\(ShiftClassifier.shortDate(s)) – \(ShiftClassifier.shortDate(e))"
    }

    private var isGuardDogs: Bool {
        store.calendarTheme == "guard_dogs"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Picker("Paylaşım Aralığı", selection: $preset) {
                        ForEach(ShareRangePreset.allCases) { opt in
                            Text(opt.rawValue).tag(opt)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: preset) { newPreset in
                        applyPreset(newPreset)
                    }

                    VStack(spacing: 10) {
                        HStack {
                            Text("Başlangıç")
                                .font(.subheadline.bold())
                                .foregroundColor(store.theme.heading)
                            Spacer()
                            DatePicker("", selection: $startDate, displayedComponents: .date)
                                .labelsHidden()
                                .environment(\.locale, Locale(identifier: "tr_TR"))
                        }
                        Divider()
                        HStack {
                            Text("Bitiş")
                                .font(.subheadline.bold())
                                .foregroundColor(store.theme.heading)
                            Spacer()
                            DatePicker("", selection: $endDate, displayedComponents: .date)
                                .labelsHidden()
                                .environment(\.locale, Locale(identifier: "tr_TR"))
                        }
                    }
                    .padding(12)
                    .background(store.theme.card)
                    .cornerRadius(14)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(isGuardDogs ? "SERT KORUMA TAKVİMİ" : "RETRO TAKVİM") ÖNİZLEME (\(scheduleItems.count) GÜN)")
                            .font(.caption.bold())
                            .foregroundColor(store.theme.heading)

                        ScrollView(.horizontal, showsIndicators: false) {
                            ScheduleExportCardView(
                                userName: userName,
                                roleName: store.roleForUser(userName),
                                rangeTitle: rangeTitle,
                                items: scheduleItems,
                                theme: store.theme,
                                logoAssetName: store.selectedLogo.assetName,
                                isGuardDogsTheme: isGuardDogs
                            )
                            .scaleEffect(0.82, anchor: .topLeading)
                            .frame(width: 368, alignment: .topLeading)
                        }
                    }

                    if let msg = statusMessage {
                        Text(msg)
                            .font(.caption.bold())
                            .foregroundColor(store.theme.accent)
                    }

                    Button {
                        renderAndShare()
                    } label: {
                        Label("Takvimi PNG Olarak Paylaş", systemImage: "square.and.arrow.up.fill")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(store.theme.accent)
                            .foregroundColor(.white)
                            .cornerRadius(14)
                    }
                    .buttonStyle(.plain)
                    .disabled(scheduleItems.isEmpty)
                }
                .padding(14)
            }
            .background(PetWallpaperBackground(theme: store.theme))
            .navigationTitle("Takvim PNG Çıktısı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") { dismiss() }
                        .foregroundColor(store.theme.accent)
                }
            }
            .onAppear {
                applyPreset(.month)
            }
            .sheet(item: $sharePayload) { payload in
                ActivityShareView(items: [payload.fileURL])
            }
        }
    }

    private func applyPreset(_ p: ShareRangePreset) {
        let cal = Calendar.current
        let baseDate = ShiftClassifier.isoToDate(store.selectedDate) ?? Date()
        switch p {
        case .week:
            if let sh = store.activeSheet, !sh.dates.isEmpty {
                let slice = Array(sh.dates.dropFirst(store.weekStartIdx).prefix(7))
                if let f = slice.first.flatMap({ ShiftClassifier.isoToDate($0.date) }),
                   let l = slice.last.flatMap({ ShiftClassifier.isoToDate($0.date) }) {
                    startDate = f
                    endDate = l
                    return
                }
            }
            startDate = baseDate
            endDate = cal.date(byAdding: .day, value: 6, to: baseDate) ?? baseDate
        case .month:
            if let sh = store.activeSheet,
               let f = sh.dates.first.flatMap({ ShiftClassifier.isoToDate($0.date) }),
               let l = sh.dates.last.flatMap({ ShiftClassifier.isoToDate($0.date) }) {
                startDate = f
                endDate = l
            } else {
                startDate = baseDate
                endDate = cal.date(byAdding: .day, value: 29, to: baseDate) ?? baseDate
            }
        case .custom:
            break
        }
    }

    @MainActor
    private func renderAndShare() {
        guard !scheduleItems.isEmpty else {
            statusMessage = "Seçili aralıkta gün bulunamadı."
            return
        }
        let card = ScheduleExportCardView(
            userName: userName,
            roleName: store.roleForUser(userName),
            rangeTitle: rangeTitle,
            items: scheduleItems,
            theme: store.theme,
            logoAssetName: store.selectedLogo.assetName,
            isGuardDogsTheme: isGuardDogs
        )
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3.0
        guard let uiImage = renderer.uiImage,
              let payload = saveExportPngToTemp(uiImage, prefix: "bakimevi_takvim") else {
            statusMessage = "PNG oluşturulamadı, tekrar deneyin."
            return
        }
        statusMessage = "Takvim PNG hazır!"
        sharePayload = payload
    }
}

// MARK: - Uygulama İçi Vardiya Alarmı Düzenleme Sayfası
struct EditAlarmSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let alarm: CustomAlarm
    @State private var alarmTime: Date = Date()
    @State private var label: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Vardiya Alarmı Saati") {
                    DatePicker("Saat", selection: $alarmTime, displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                }
                Section("Alarm Notu") {
                    TextField("Örn: Gece Nöbeti Hazırlık", text: $label)
                }
                Section {
                    HStack {
                        Image(systemName: "lock.shield.fill").foregroundColor(store.theme.accent)
                        Text("Yalnızca Bakımevi Vardiya içinden oluşturulan alarmlar düzenlenebilir ve iPhone sistem alarmına aktarılır.")
                            .font(.caption)
                            .foregroundColor(store.theme.muted)
                    }
                }
            }
            .navigationTitle("Vardiya Alarmını Düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kaydet") {
                        let comps = Calendar.current.dateComponents([.hour, .minute], from: alarmTime)
                        store.updateAlarm(alarm.id, hour: comps.hour ?? alarm.hour, minute: comps.minute ?? alarm.minute, label: label)
                        dismiss()
                    }
                    .bold()
                }
            }
            .onAppear {
                label = alarm.label
                var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
                comps.hour = alarm.hour
                comps.minute = alarm.minute
                alarmTime = Calendar.current.date(from: comps) ?? Date()
            }
        }
    }
}
