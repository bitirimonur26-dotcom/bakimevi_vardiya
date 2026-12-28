import SwiftUI
import Combine
import UIKit

struct ContentView: View {
    @EnvironmentObject var store: AppStore
    @State private var selectedTab: Int = 0

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                HomeTabView()
                    .tabItem { Label("Ana Sayfa", systemImage: "house.fill") }
                    .tag(0)

                ExcelTabView()
                    .tabItem { Label("Excel", systemImage: "tablecells.fill") }
                    .tag(1)

                CalendarAlarmTabView()
                    .tabItem { Label("Geniş Takvim", systemImage: "calendar") }
                    .tag(2)

                SettingsTabView()
                    .tabItem { Label("Profil / Ayarlar", systemImage: "person.crop.circle.fill") }
                    .tag(3)
            }
            .tint(store.theme.accent)

            PetAssistantOverlay()
        }
        .preferredColorScheme(store.theme.isDark ? .dark : .light)
        .sheet(isPresented: $store.showPetChatSheet) {
            PetAssistantChatSheet()
        }
    }
}

// MARK: - Madde 10: Belirgin, Göz Alıcı Bölüm Başlığı
struct SectionHeadingRow: View {
    let title: String
    let icon: String
    let headingColor: Color

    var body: some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 3)
                .fill(headingColor)
                .frame(width: 5, height: 22)
            Image(systemName: icon)
                .font(.system(size: 17, weight: .heavy))
                .foregroundColor(headingColor)
            Text(title)
                .font(.system(size: 17, weight: .black))
                .foregroundColor(headingColor)
                .lineLimit(1)
        }
    }
}

// MARK: - Madde 7: Düzenli, Şık Kapsül Ay & Tarih Çubuğu
struct MonthNavigatorBar: View {
    @EnvironmentObject var store: AppStore
    var showMonthTabs: Bool = true

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                HStack(spacing: 0) {
                    Button {
                        store.stepMonth(by: -1)
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .heavy))
                            .frame(width: 34, height: 34)
                            .foregroundColor(store.canStepMonth(by: -1) ? store.theme.heading : store.theme.muted.opacity(0.3))
                    }
                    .buttonStyle(.plain)
                    .disabled(!store.canStepMonth(by: -1))

                    Divider().frame(height: 18)

                    Menu {
                        ForEach(store.chronologicalSheets, id: \.self) { key in
                            Button {
                                store.selectSheet(key)
                            } label: {
                                if key == store.activeSheetKey {
                                    Label(key, systemImage: "checkmark")
                                } else {
                                    Text(key)
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Text(store.activeSheetKey)
                                .font(.system(size: 14, weight: .heavy))
                                .foregroundColor(store.theme.text)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                            Image(systemName: "chevron.down")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(store.theme.heading)
                        }
                        .frame(maxWidth: .infinity, minHeight: 34)
                        .padding(.horizontal, 6)
                    }
                    .buttonStyle(.plain)

                    Divider().frame(height: 18)

                    Button {
                        store.stepMonth(by: 1)
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .heavy))
                            .frame(width: 34, height: 34)
                            .foregroundColor(store.canStepMonth(by: 1) ? store.theme.heading : store.theme.muted.opacity(0.3))
                    }
                    .buttonStyle(.plain)
                    .disabled(!store.canStepMonth(by: 1))
                }
                .background(store.theme.soft)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(store.theme.cardBorder, lineWidth: 1))

                Button {
                    store.jumpToToday()
                } label: {
                    Text("Bugün")
                        .font(.system(size: 12.5, weight: .heavy))
                        .padding(.horizontal, 12)
                        .frame(height: 34)
                        .background(store.theme.accent)
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            if showMonthTabs && store.chronologicalSheets.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(store.chronologicalSheets, id: \.self) { key in
                            let isCurrent = key == store.activeSheetKey
                            let shortLabel = ShiftClassifier.shortMonthTabLabel(for: key, sheet: store.sheets[key])
                            Button {
                                store.selectSheet(key)
                            } label: {
                                Text(shortLabel)
                                    .font(.system(size: 12, weight: .bold))
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .background(isCurrent ? store.theme.accent : store.theme.soft)
                                    .foregroundColor(isCurrent ? .white : store.theme.text)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(store.theme.card.opacity(0.95))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(store.theme.cardBorder, lineWidth: 1))
        .cornerRadius(16)
    }
}

// MARK: - 1. ANA SAYFA (Madde 1, 10, 11, 13)
struct HomeTabView: View {
    @EnvironmentObject var store: AppStore
    @State private var yearlyStats = false
    @State private var quickPetOutput: String? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    activeWeekCard
                    homePetQuickCard
                    dutyInfoCard
                    workStatsCard
                }
                .padding(.horizontal, 14)
                .padding(.top, 2)
                .padding(.bottom, 84)
            }
            .background(PetWallpaperBackground(theme: store.theme))
            .navigationTitle("Bakımevi Vardiya")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                if store.lastSyncDate != nil || !store.gasUrl.isEmpty {
                    await store.checkForRemoteUpdates()
                }
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Menu {
                        ForEach(store.chronologicalSheets, id: \.self) { key in
                            Button(key) { store.selectSheet(key) }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            if let uiImg = UIImage(named: store.selectedLogo.assetName) ?? UIImage(named: "AppLogo") {
                                Image(uiImage: uiImg)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 24, height: 24)
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                            } else {
                                Image(systemName: "pawprint.fill")
                            }
                            Text(store.selectedUser.split(separator: " ").first.map(String.init) ?? "Profil")
                                .font(.subheadline.bold())
                        }
                        .foregroundColor(store.theme.accent)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 6) {
                        minimalSyncBadge
                        Button {
                            Task {
                                await store.syncNow()
                                store.notifyViaPet("E-Tablo güncellendi: \(store.syncStatusText)")
                            }
                        } label: {
                            if store.isSyncing {
                                ProgressView().scaleEffect(0.8)
                            } else {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 14, weight: .bold))
                            }
                        }
                        .foregroundColor(store.theme.accent)
                    }
                }
            }
        }
    }

    // Madde 1: Sağ üstte yenile butonu yanında minimal güncelleme bilgisi
    private var minimalSyncBadge: some View {
        let dotColor: Color = {
            switch store.syncHealth {
            case .upToDate: return Color(hex: "16A34A")
            case .updateAvailable: return Color(hex: "EAB308")
            case .failed: return .red
            }
        }()
        let shortText: String = {
            switch store.syncHealth {
            case .upToDate:
                if let d = store.lastSyncDate {
                    let df = DateFormatter()
                    df.dateFormat = "HH:mm"
                    return df.string(from: d)
                }
                return "Güncel"
            case .updateAvailable: return "Yeni"
            case .failed: return "Hata"
            }
        }()
        return HStack(spacing: 4) {
            Circle().fill(dotColor).frame(width: 7, height: 7)
            Text(shortText)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(store.theme.muted)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(store.theme.soft)
        .clipShape(Capsule())
    }

    // Madde 1: Aktif Hafta — üstten 0 boşlukla başlar, tam okunabilir gün/saat ve çalışma/izin ayrı renk
    private var activeWeekCard: some View {
        let sh = store.activeSheet
        let slice = Array((sh?.dates ?? []).dropFirst(store.weekStartIdx).prefix(7))
        let userRec = sh?.staff.first(where: { $0.name == store.selectedUser })
        let myShift = ShiftClassifier.classify(userRec?.shifts[store.selectedDate])
        let today = ShiftClassifier.todayIso()

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                SectionHeadingRow(title: "AKTİF HAFTA", icon: "calendar.day.timeline.left", headingColor: store.theme.heading)
                Spacer()
                Button {
                    store.jumpToToday()
                } label: {
                    Text("Bugün")
                        .font(.caption.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(store.theme.todayBg)
                        .foregroundColor(store.theme.todayFg)
                        .overlay(Capsule().stroke(store.theme.todayBorder, lineWidth: 1))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                HStack(spacing: 4) {
                    Button { store.shiftWeek(by: -7) } label: {
                        Image(systemName: "chevron.left").font(.caption.bold()).padding(7).background(store.theme.soft).clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    Button { store.shiftWeek(by: 7) } label: {
                        Image(systemName: "chevron.right").font(.caption.bold()).padding(7).background(store.theme.soft).clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
                .foregroundColor(store.theme.text)
            }

            HStack {
                if let f = slice.first, let l = slice.last {
                    Text("\(ShiftClassifier.shortDate(f.date)) – \(ShiftClassifier.shortDate(l.date))")
                        .font(.subheadline.bold())
                        .foregroundColor(store.theme.text)
                }
                Spacer()
                HStack(spacing: 8) {
                    legendDot(color: store.theme.workDayFg, label: "Çalışma")
                    legendDot(color: store.theme.leaveDayFg, label: "İzin")
                    legendDot(color: store.theme.todayBorder, label: "Bugün")
                }
            }

            HStack(spacing: 3) {
                ForEach(slice) { d in
                    let info = ShiftClassifier.classify(userRec?.shifts[d.date])
                    let isSel = d.date == store.selectedDate
                    let isToday = d.date == today
                    let isHol = sh != nil ? ShiftClassifier.isOfficialHoliday(d, in: sh!) : false
                    let isWorking = info.category == .day || info.category == .night || info.category == .field
                    let isOff = info.category == .leave || info.category == .report || isHol
                    let colors = store.theme.pillColors(for: info.category)

                    let cellBg: Color = {
                        if isToday { return store.theme.todayBg }
                        if isHol { return store.theme.holidayDayBg }
                        if info.category == .leave || info.category == .report { return store.theme.leaveDayBg }
                        if info.category == .night { return store.theme.nightWorkBg }
                        if isWorking { return store.theme.workDayBg }
                        return store.theme.soft
                    }()

                    let headerFg: Color = {
                        if isToday { return store.theme.todayFg }
                        if isHol { return store.theme.holidayDayFg }
                        if isOff { return store.theme.leaveDayFg }
                        if info.category == .night { return store.theme.nightWorkFg }
                        return store.theme.workDayFg
                    }()

                    Button {
                        store.selectedDate = d.date
                    } label: {
                        VStack(spacing: 4) {
                            Text(isToday ? "BUGÜN" : ShiftClassifier.shortDay(d.dayName).uppercased(with: Locale(identifier: "tr_TR")))
                                .font(.system(size: isToday ? 8.5 : 9.5, weight: .black))
                                .foregroundColor(headerFg)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)

                            Text(String(d.date.suffix(2)))
                                .font(.system(size: 16.5, weight: .black, design: .rounded))
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .foregroundColor(isToday ? store.theme.todayFg : store.theme.text)

                            VStack(spacing: 1) {
                                Text(info.line1)
                                    .font(.system(size: 9.5, weight: .black))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.68)
                                if !info.line2.isEmpty {
                                    Text(info.line2)
                                        .font(.system(size: 8.5, weight: .bold))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.68)
                                }
                            }
                            .frame(maxWidth: .infinity, minHeight: 28)
                            .padding(.vertical, 2)
                            .padding(.horizontal, 1)
                            .background(colors.bg)
                            .foregroundColor(colors.fg)
                            .cornerRadius(6)
                        }
                        .frame(maxWidth: .infinity, minHeight: 92)
                        .padding(.vertical, 6)
                        .padding(.horizontal, 2)
                        .background(cellBg)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(isSel ? store.theme.accent : (isToday ? store.theme.todayBorder : headerFg.opacity(0.32)), lineWidth: isSel ? 2.4 : 1.2)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(ShiftClassifier.shortDate(store.selectedDate)) • \(store.selectedUser)")
                        .font(.caption.bold())
                        .foregroundColor(store.theme.muted)
                    Text(myShift.label)
                        .font(.subheadline.bold())
                        .foregroundColor(store.theme.text)
                }
                Spacer()
                if let startMin = myShift.startMinutes {
                    let targetMin = ((startMin - store.autoAlarmLeadMinutes) % 1440 + 1440) % 1440
                    Button {
                        store.addAlarm(hour: targetMin / 60, minute: targetMin % 60, label: "\(ShiftClassifier.shortDate(store.selectedDate)) \(myShift.label)")
                        store.notifyViaPet("Alarm kuruldu: \(ShiftClassifier.formatMinutes(targetMin))")
                    } label: {
                        Label(ShiftClassifier.formatMinutes(targetMin), systemImage: "alarm.fill")
                            .font(.caption.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(store.theme.accent.opacity(0.18))
                            .foregroundColor(store.theme.accent)
                            .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(10)
            .background(store.theme.soft)
            .cornerRadius(12)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 10)
        .background(store.theme.card.opacity(0.95))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(store.theme.cardBorder, lineWidth: store.theme.isNeon ? 1.5 : 1))
        .cornerRadius(18)
    }

    // Madde 13: Ana sayfada doğrudan asistan hızlı çalışma günü raporu
    private var homePetQuickCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                if let img = UIImage(named: store.selectedPet.assetName) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 36, height: 36)
                        .background(store.theme.soft)
                        .clipShape(Circle())
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(store.selectedPet.name) Asistan")
                        .font(.subheadline.bold())
                        .foregroundColor(store.theme.heading)
                    Text("Çalışma günlerini tek dokunuşla çıkar")
                        .font(.caption)
                        .foregroundColor(store.theme.muted)
                }
                Spacer()
                Button {
                    store.showPetChatSheet = true
                } label: {
                    Label("Sor", systemImage: "bubble.left.and.bubble.right.fill")
                        .font(.caption.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(store.theme.accent)
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 6) {
                petQuickBtn("Günlük") { quickPetOutput = store.petQuickSummary(period: "daily") }
                petQuickBtn("Haftalık") { quickPetOutput = store.petQuickSummary(period: "weekly") }
                petQuickBtn("Aylık") { quickPetOutput = store.petQuickSummary(period: "monthly") }
            }

            if let out = quickPetOutput {
                Text(out)
                    .font(.caption)
                    .foregroundColor(store.theme.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(store.theme.soft)
                    .cornerRadius(10)
            }
        }
        .padding(12)
        .background(store.theme.card.opacity(0.95))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(store.theme.cardBorder, lineWidth: 1))
        .cornerRadius(16)
    }

    private func petQuickBtn(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(store.theme.soft)
                .foregroundColor(store.theme.heading)
                .cornerRadius(9)
        }
        .buttonStyle(.plain)
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 3) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).font(.system(size: 10.5, weight: .bold)).foregroundColor(store.theme.muted)
        }
    }

    private var dutyInfoCard: some View {
        let sh = store.activeSheet
        let icapci = sh?.icapci[store.selectedDate] ?? "Atanmamış"
        let staff = sh?.staff ?? []
        let geceToplama = staff.filter { p in
            let inf = ShiftClassifier.classify(p.shifts[store.selectedDate])
            return inf.category == .night && p.role.uppercased().contains("TOPLAMA")
        }
        let gecePersoneli = staff.filter { p in
            let inf = ShiftClassifier.classify(p.shifts[store.selectedDate])
            return inf.category == .night && !p.role.uppercased().contains("TOPLAMA")
        }
        let gunduzEkibi = staff.filter { p in
            let inf = ShiftClassifier.classify(p.shifts[store.selectedDate])
            return inf.category == .day || inf.category == .field
        }

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionHeadingRow(title: "NÖBET & EKİP (\(ShiftClassifier.shortDate(store.selectedDate)))", icon: "person.3.fill", headingColor: store.theme.heading)
                Spacer()
                Text("\(gunduzEkibi.count) G • \(geceToplama.count + gecePersoneli.count) N")
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(store.theme.accent.opacity(0.16))
                    .foregroundColor(store.theme.heading)
                    .cornerRadius(8)
            }

            HStack {
                Image(systemName: "stethoscope").foregroundColor(.red)
                VStack(alignment: .leading, spacing: 2) {
                    Text("İCAPÇI HEKİM").font(.caption.bold()).foregroundColor(store.theme.heading)
                    Text(icapci).font(.subheadline.bold()).foregroundColor(store.theme.text)
                }
                Spacer()
            }
            .padding(10)
            .background(store.theme.soft)
            .cornerRadius(12)

            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Gece Toplama (\(geceToplama.count))").font(.caption.bold()).foregroundColor(store.theme.heading)
                    if geceToplama.isEmpty {
                        Text("Kayıt yok").font(.caption).foregroundColor(store.theme.muted)
                    } else {
                        ForEach(geceToplama) { p in
                            Text("• \(p.name)").font(.caption).foregroundColor(store.theme.text)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(store.theme.soft)
                .cornerRadius(12)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Gece Personeli (\(gecePersoneli.count))").font(.caption.bold()).foregroundColor(store.theme.heading)
                    if gecePersoneli.isEmpty {
                        Text("Kayıt yok").font(.caption).foregroundColor(store.theme.muted)
                    } else {
                        ForEach(gecePersoneli) { p in
                            Text("• \(p.name)").font(.caption).foregroundColor(store.theme.text)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(store.theme.soft)
                .cornerRadius(12)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Gündüz Çalışanlar (\(gunduzEkibi.count) kişi)")
                    .font(.caption.bold())
                    .foregroundColor(store.theme.heading)
                if gunduzEkibi.isEmpty {
                    Text("Bu gün için gündüz çalışan kaydı yok").font(.caption).foregroundColor(store.theme.muted)
                } else {
                    ForEach(gunduzEkibi) { p in
                        let inf = ShiftClassifier.classify(p.shifts[store.selectedDate])
                        let pill = store.theme.pillColors(for: inf.category)
                        HStack {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(p.name).font(.subheadline.bold()).foregroundColor(store.theme.text)
                                Text(p.role).font(.caption).foregroundColor(store.theme.muted)
                            }
                            Spacer()
                            Text("\(inf.line1)–\(inf.line2)")
                                .font(.caption.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(pill.bg)
                                .foregroundColor(pill.fg)
                                .cornerRadius(7)
                        }
                    }
                }
            }
            .padding(10)
            .background(store.theme.soft)
            .cornerRadius(12)
        }
        .padding(14)
        .background(store.theme.card.opacity(0.95))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(store.theme.cardBorder, lineWidth: store.theme.isNeon ? 1.5 : 1))
        .cornerRadius(18)
    }

    private var workStatsCard: some View {
        let stats = store.computeStats(yearly: yearlyStats)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionHeadingRow(title: "ÇALIŞMA GÜNÜ", icon: "chart.bar.fill", headingColor: store.theme.heading)
                Spacer()
                Picker("", selection: $yearlyStats) {
                    Text("Aylık").tag(false)
                    Text("Yıllık").tag(true)
                }
                .pickerStyle(.segmented)
                .frame(width: 130)
            }

            HStack(spacing: 8) {
                statBox(title: "Çalışma", value: "\(stats.workDays) gün", sub: "\(stats.dayDays)G • \(stats.nightDays)N")
                statBox(title: "Toplam Saat", value: "\(Int(stats.totalHours.rounded())) sa", sub: yearlyStats ? "\(stats.perMonth.count) ay" : "Bu ay")
                statBox(title: "İzinli / Yok", value: "\(stats.leaveDays + stats.reportDays)", sub: "Toplam izin")
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(yearlyStats ? "Aylara Göre Yıllık Döküm" : "Geçmiş Çalışma Günleri")
                    .font(.caption.bold())
                    .foregroundColor(store.theme.heading)
                if yearlyStats {
                    ForEach(stats.perMonth, id: \.title) { row in
                        HStack {
                            Text(row.title).font(.caption).foregroundColor(store.theme.text)
                            Spacer()
                            Text("\(row.workDays) gün • \(Int(row.hours.rounded())) sa")
                                .font(.caption.bold())
                                .foregroundColor(store.theme.heading)
                        }
                    }
                } else {
                    ForEach(Array(stats.pastDays.suffix(8).reversed()), id: \.date) { item in
                        HStack {
                            Text("\(ShiftClassifier.shortDate(item.date)) (\(ShiftClassifier.shortDay(item.dayName)))")
                                .font(.caption)
                                .foregroundColor(store.theme.text)
                            Spacer()
                            Text("\(item.info.label) (\(Int(item.info.hours)) sa)")
                                .font(.caption.bold())
                                .foregroundColor(store.theme.accent)
                        }
                    }
                }
            }
            .padding(10)
            .background(store.theme.soft)
            .cornerRadius(12)
        }
        .padding(14)
        .background(store.theme.card.opacity(0.95))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(store.theme.cardBorder, lineWidth: store.theme.isNeon ? 1.5 : 1))
        .cornerRadius(18)
    }

    private func statBox(title: String, value: String, sub: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption.bold()).foregroundColor(store.theme.heading)
            Text(value).font(.headline.bold()).foregroundColor(store.theme.text)
            Text(sub).font(.caption2).foregroundColor(store.theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(store.theme.soft)
        .cornerRadius(12)
    }
}

// MARK: - 2. EXCEL MATRİSİ (Madde 2, 3, 4, 7, 11)
struct ExcelTabView: View {
    @EnvironmentObject var store: AppStore
    @State private var searchText = ""
    @State private var selectedRoleFilter = "TÜMÜ"
    @State private var selectedStaffNames: Set<String> = []
    @State private var selectedDates: Set<String> = []
    @State private var dayShiftFilter: ExcelDayShiftFilter = .all
    @State private var highlightHolidays = true
    @State private var showUnifiedFilter = false
    @State private var showExcelExport = false

    private var activeFilterCount: Int {
        var c = 0
        if !searchText.isEmpty { c += 1 }
        if selectedRoleFilter != "TÜMÜ" { c += 1 }
        if !selectedStaffNames.isEmpty { c += 1 }
        if !selectedDates.isEmpty { c += 1 }
        if dayShiftFilter != .all { c += 1 }
        return c
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                MonthNavigatorBar(showMonthTabs: true)
                    .padding(.horizontal, 12)

                // Madde 2 & 4: Tek tuşlu kompakt Filtrele + PNG Çıktı çubuğu
                HStack(spacing: 8) {
                    Button {
                        showUnifiedFilter = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "line.3.horizontal.decrease.circle.fill")
                            Text(activeFilterCount > 0 ? "Filtrele (\(activeFilterCount))" : "Filtrele")
                        }
                        .font(.subheadline.bold())
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(activeFilterCount > 0 ? store.theme.accent : store.theme.card)
                        .foregroundColor(activeFilterCount > 0 ? .white : store.theme.heading)
                        .overlay(Capsule().stroke(store.theme.cardBorder, lineWidth: 1))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    if activeFilterCount > 0 {
                        Button {
                            searchText = ""
                            selectedRoleFilter = "TÜMÜ"
                            selectedStaffNames.removeAll()
                            selectedDates.removeAll()
                            dayShiftFilter = .all
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title3)
                                .foregroundColor(.red)
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    Button {
                        highlightHolidays.toggle()
                    } label: {
                        Image(systemName: "flag.fill")
                            .font(.subheadline.bold())
                            .padding(9)
                            .background(highlightHolidays ? Color.red.opacity(0.2) : store.theme.card)
                            .foregroundColor(highlightHolidays ? .red : store.theme.muted)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)

                    Button {
                        showExcelExport = true
                    } label: {
                        Label("PNG Çıktı", systemImage: "square.and.arrow.up")
                            .font(.subheadline.bold())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(store.theme.accent)
                            .foregroundColor(.white)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 12)

                if let sh = store.activeSheet {
                    let displayedDates: [DateEntry] = selectedDates.isEmpty
                        ? sh.dates
                        : sh.dates.filter { selectedDates.contains($0.date) }

                    let filteredStaff = sh.staff.filter { p in
                        let grp = ShiftClassifier.normalizeRoleGroup(p.role)
                        if selectedRoleFilter != "TÜMÜ" && grp != selectedRoleFilter { return false }
                        if !selectedStaffNames.isEmpty && !selectedStaffNames.contains(p.name) { return false }
                        if !searchText.isEmpty {
                            let match = p.name.localizedCaseInsensitiveContains(searchText) ||
                                        p.role.localizedCaseInsensitiveContains(searchText) ||
                                        grp.localizedCaseInsensitiveContains(searchText)
                            if !match { return false }
                        }
                        if !selectedDates.isEmpty && dayShiftFilter != .all {
                            let matchesDay = displayedDates.contains { d in
                                let cat = ShiftClassifier.classify(p.shifts[d.date]).category
                                switch dayShiftFilter {
                                case .all: return true
                                case .working: return cat == .day || cat == .night || cat == .field
                                case .day: return cat == .day || cat == .field
                                case .night: return cat == .night
                                case .off: return cat == .leave || cat == .report
                                }
                            }
                            if !matchesDay { return false }
                        }
                        return true
                    }

                    ScrollView([.horizontal, .vertical]) {
                        LazyVStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 4) {
                                Text("PERSONEL (\(filteredStaff.count))")
                                    .font(.caption.bold())
                                    .foregroundColor(store.theme.heading)
                                    .frame(width: 152, alignment: .leading)
                                ForEach(displayedDates) { d in
                                    let isHol = ShiftClassifier.isOfficialHoliday(d, in: sh)
                                    let isWknd = ShiftClassifier.isWeekend(d)
                                    let isPicked = selectedDates.contains(d.date)
                                    let hBg: Color = isPicked
                                        ? store.theme.accent
                                        : ((highlightHolidays && isHol)
                                           ? Color.red.opacity(store.theme.isDark ? 0.36 : 0.24)
                                           : ((highlightHolidays && isWknd) ? Color.orange.opacity(store.theme.isDark ? 0.30 : 0.22) : Color.clear))
                                    let hFg: Color = isPicked
                                        ? .white
                                        : ((highlightHolidays && isHol) ? .red : ((highlightHolidays && isWknd) ? .orange : store.theme.text))

                                    Button {
                                        if selectedDates.contains(d.date) {
                                            selectedDates.remove(d.date)
                                        } else {
                                            selectedDates.insert(d.date)
                                        }
                                    } label: {
                                        VStack(spacing: 1) {
                                            Text(String(d.date.suffix(2)))
                                                .font(.caption.bold())
                                                .foregroundColor(hFg)
                                            Text(highlightHolidays && isHol ? "R.T" : ShiftClassifier.shortDay(d.dayName))
                                                .font(.system(size: 9, weight: .bold))
                                                .foregroundColor(isPicked ? .white.opacity(0.9) : (hBg == .clear ? store.theme.muted : hFg))
                                        }
                                        .frame(width: 48, height: 34)
                                        .background(hBg)
                                        .cornerRadius(6)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)

                            // Madde 3: Her personel için sabit, benzersiz deterministik renk
                            ForEach(filteredStaff) { p in
                                let grp = ShiftClassifier.normalizeRoleGroup(p.role)
                                let sc = ShiftClassifier.staffColor(for: p.name, isDark: store.theme.isDark)

                                HStack(spacing: 4) {
                                    HStack(spacing: 6) {
                                        RoundedRectangle(cornerRadius: 2)
                                            .fill(sc.bar)
                                            .frame(width: 5, height: 30)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(p.name)
                                                .font(.caption.bold())
                                                .lineLimit(1)
                                                .foregroundColor(sc.fg)
                                            Text(grp)
                                                .font(.system(size: 9, weight: .semibold))
                                                .lineLimit(1)
                                                .foregroundColor(sc.bar)
                                        }
                                    }
                                    .frame(width: 152, alignment: .leading)

                                    ForEach(displayedDates) { d in
                                        let info = ShiftClassifier.classify(p.shifts[d.date])
                                        let col = store.theme.pillColors(for: info.category)
                                        let isHol = ShiftClassifier.isOfficialHoliday(d, in: sh)
                                        let isWknd = ShiftClassifier.isWeekend(d)
                                        let overlay: Color = (highlightHolidays && isHol)
                                            ? Color.red.opacity(store.theme.isDark ? 0.24 : 0.16)
                                            : ((highlightHolidays && isWknd) ? Color.orange.opacity(store.theme.isDark ? 0.20 : 0.14) : Color.clear)
                                        Text(info.short)
                                            .font(.system(size: 10, weight: .bold))
                                            .frame(width: 44, height: 26)
                                            .background(col.bg)
                                            .foregroundColor(col.fg)
                                            .cornerRadius(5)
                                            .padding(2)
                                            .background(overlay)
                                            .cornerRadius(6)
                                    }
                                }
                                .padding(.vertical, 3)
                                .padding(.horizontal, 5)
                                .background(sc.bg)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(sc.bar.opacity(0.35), lineWidth: 1))
                                .cornerRadius(8)
                            }
                        }
                        .padding(10)
                    }
                    .background(store.theme.card.opacity(0.95))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(store.theme.cardBorder, lineWidth: 1))
                    .cornerRadius(16)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 6)
                    .sheet(isPresented: $showUnifiedFilter) {
                        ExcelUnifiedFilterSheet(
                            sheet: sh,
                            searchText: $searchText,
                            selectedRoleFilter: $selectedRoleFilter,
                            selectedStaffNames: $selectedStaffNames,
                            selectedDates: $selectedDates,
                            dayShiftFilter: $dayShiftFilter
                        )
                    }
                    .sheet(isPresented: $showExcelExport) {
                        ExcelExportSheet(filteredStaff: filteredStaff)
                    }
                }
            }
            .padding(.top, 4)
            .background(PetWallpaperBackground(theme: store.theme))
            .navigationTitle("Excel Çizelgesi")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: store.activeSheetKey) { _ in
                selectedRoleFilter = "TÜMÜ"
                selectedDates.removeAll()
                dayShiftFilter = .all
            }
        }
    }
}

// Madde 2: Birleşik Tek Tuşlu Excel Filtre Ekranı
struct ExcelUnifiedFilterSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let sheet: SheetData
    @Binding var searchText: String
    @Binding var selectedRoleFilter: String
    @Binding var selectedStaffNames: Set<String>
    @Binding var selectedDates: Set<String>
    @Binding var dayShiftFilter: ExcelDayShiftFilter

    private var roles: [String] {
        var list: [String] = ["TÜMÜ"]
        for p in sheet.staff {
            let g = ShiftClassifier.normalizeRoleGroup(p.role)
            if !list.contains(g) { list.append(g) }
        }
        return list
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Hızlı Arama") {
                    TextField("Personel adı veya görev ara...", text: $searchText)
                }

                Section("Görev Grubu") {
                    Picker("Görev", selection: $selectedRoleFilter) {
                        ForEach(roles, id: \.self) { r in
                            Text(r).tag(r)
                        }
                    }
                }

                Section("Vardiya Durumu (Seçili Günlerde)") {
                    Picker("Durum", selection: $dayShiftFilter) {
                        ForEach(ExcelDayShiftFilter.allCases) { f in
                            Text(f.rawValue).tag(f)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Gün Seçimi (\(selectedDates.count) gün)") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 7), spacing: 5) {
                        ForEach(sheet.dates) { d in
                            let on = selectedDates.contains(d.date)
                            Button {
                                if on { selectedDates.remove(d.date) } else { selectedDates.insert(d.date) }
                            } label: {
                                Text(String(d.date.suffix(2)))
                                    .font(.caption.bold())
                                    .frame(maxWidth: .infinity, minHeight: 30)
                                    .background(on ? store.theme.accent : store.theme.soft)
                                    .foregroundColor(on ? .white : store.theme.text)
                                    .cornerRadius(7)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Section("Personel Seçimi (\(selectedStaffNames.count) kişi)") {
                    ForEach(sheet.staff) { p in
                        let on = selectedStaffNames.contains(p.name)
                        let sc = ShiftClassifier.staffColor(for: p.name, isDark: store.theme.isDark)
                        Button {
                            if on { selectedStaffNames.remove(p.name) } else { selectedStaffNames.insert(p.name) }
                        } label: {
                            HStack(spacing: 8) {
                                Circle().fill(sc.bar).frame(width: 10, height: 10)
                                Text(p.name).font(.subheadline.bold()).foregroundColor(store.theme.text)
                                Spacer()
                                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(on ? store.theme.accent : store.theme.muted)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Excel Filtreleri")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Temizle") {
                        searchText = ""
                        selectedRoleFilter = "TÜMÜ"
                        selectedStaffNames.removeAll()
                        selectedDates.removeAll()
                        dayShiftFilter = .all
                    }
                    .foregroundColor(.red)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Uygula") { dismiss() }
                        .bold()
                }
            }
        }
    }
}

// MARK: - 3. GENİŞ TAKVİM (RETRO YAPRAK MODELİ) & SİSTEM ALARMI (Madde 5, 6, 7, 10, 11)
struct CalendarAlarmTabView: View {
    @EnvironmentObject var store: AppStore
    @State private var newAlarmDate = Date()
    @State private var newAlarmLabel = ""
    @State private var showShareSheet = false
    @State private var editingAlarm: CustomAlarm? = nil

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 3), count: 7)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    MonthNavigatorBar(showMonthTabs: true)

                    if let sh = store.activeSheet, !sh.staff.isEmpty {
                        let staffNames = sh.staff.map { $0.name }
                        let activeCalUser = staffNames.contains(store.calendarUser)
                            ? store.calendarUser
                            : (staffNames.contains(store.selectedUser) ? store.selectedUser : staffNames[0])
                        let person = sh.staff.first(where: { $0.name == activeCalUser }) ?? sh.staff[0]
                        let today = ShiftClassifier.todayIso()
                        let retro = RetroMonthPalette.forIsoDate(sh.dates.first?.date ?? today)
                        let selEntry = sh.dates.first(where: { $0.date == store.selectedDate }) ?? sh.dates.first
                        let selInfo = selEntry != nil ? ShiftClassifier.classify(person.shifts[selEntry!.date]) : nil

                        let isGuard = store.calendarTheme == "guard_dogs"
                        let calBorder = isGuard ? Color(hex: "D97706") : retro.border
                        let calPaper = isGuard ? Color(hex: "1E1715") : retro.paperBg
                        let calAccent = isGuard ? Color(hex: "F59E0B") : retro.accent

                        // Madde 5: Geniş Takvim — Sert Koruma Köpekleri veya Klasik Retro
                        VStack(alignment: .leading, spacing: 0) {
                            if isGuard {
                                ZStack(alignment: .bottomLeading) {
                                    if let img = UIImage(named: "cal_guard_dogs") {
                                        Image(uiImage: img)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(height: 158)
                                            .clipped()
                                    } else {
                                        Color(hex: "181210").frame(height: 158)
                                    }
                                    LinearGradient(
                                        colors: [Color.black.opacity(0.10), Color.black.opacity(0.86)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                    .frame(height: 158)

                                    VStack(alignment: .leading, spacing: 6) {
                                        HStack(spacing: 6) {
                                            Text("🐾 SERT KORUMA KÖPEKLERİ")
                                                .font(.system(size: 10, weight: .black))
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 3)
                                                .background(Color(hex: "D97706").opacity(0.92))
                                                .foregroundColor(.black)
                                                .clipShape(Capsule())
                                            Spacer()
                                            Button {
                                                store.calendarTheme = "classic"
                                                store.savePrefs()
                                            } label: {
                                                Text("Klasik")
                                                    .font(.system(size: 10.5, weight: .bold))
                                                    .padding(.horizontal, 9)
                                                    .padding(.vertical, 5)
                                                    .background(Color.black.opacity(0.55))
                                                    .foregroundColor(.white)
                                                    .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 1))
                                                    .clipShape(Capsule())
                                            }
                                            .buttonStyle(.plain)

                                            Button {
                                                showShareSheet = true
                                            } label: {
                                                Label("PNG", systemImage: "square.and.arrow.up")
                                                    .font(.system(size: 11, weight: .bold))
                                                    .padding(.horizontal, 10)
                                                    .padding(.vertical, 5)
                                                    .background(Color(hex: "B91C1C"))
                                                    .foregroundColor(.white)
                                                    .clipShape(Capsule())
                                            }
                                            .buttonStyle(.plain)
                                        }
                                        Spacer()
                                        Text(sh.title)
                                            .font(.system(size: 19, weight: .black))
                                            .foregroundColor(.white)
                                        Text("Pitbull • Dogo Argentino • Cane Corso • Rottweiler • Doberman • Kangal")
                                            .font(.system(size: 9.5, weight: .bold))
                                            .foregroundColor(Color(hex: "FDE68A"))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.75)
                                    }
                                    .padding(12)
                                    .frame(height: 158)
                                }
                            } else {
                                // Retro Spiral Üst Şerit
                                VStack(spacing: 8) {
                                    HStack(spacing: 18) {
                                        ForEach(0..<9, id: \.self) { _ in
                                            Circle()
                                                .fill(Color.white.opacity(0.9))
                                                .frame(width: 9, height: 9)
                                                .overlay(Circle().stroke(Color.black.opacity(0.3), lineWidth: 1))
                                        }
                                    }
                                    HStack(spacing: 6) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("RETRO TAKVİM YAPRAĞI")
                                                .font(.system(size: 10.5, weight: .black))
                                                .foregroundColor(retro.headerFg.opacity(0.85))
                                            Text(sh.title)
                                                .font(.system(size: 17, weight: .black))
                                                .foregroundColor(retro.headerFg)
                                        }
                                        Spacer()
                                        Button {
                                            store.calendarTheme = "guard_dogs"
                                            store.savePrefs()
                                        } label: {
                                            Text("🐾 Köpek Teması")
                                                .font(.system(size: 10, weight: .bold))
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 6)
                                                .background(Color.black.opacity(0.28))
                                                .foregroundColor(.white)
                                                .clipShape(Capsule())
                                        }
                                        .buttonStyle(.plain)

                                        Button {
                                            showShareSheet = true
                                        } label: {
                                            Label("PNG", systemImage: "square.and.arrow.up")
                                                .font(.caption.bold())
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                                .background(Color.white.opacity(0.22))
                                                .foregroundColor(.white)
                                                .clipShape(Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity)
                                .background(retro.headerBg)
                            }

                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Image(systemName: "person.fill").foregroundColor(calAccent)
                                    Picker("Personel", selection: $store.calendarUser) {
                                        ForEach(sh.staff) { p in
                                            Text("\(p.name) (\(ShiftClassifier.normalizeRoleGroup(p.role)))").tag(p.name)
                                        }
                                    }
                                    .labelsHidden()
                                    .tint(isGuard ? Color(hex: "FDE68A") : retro.accent)
                                    Spacer()
                                    if activeCalUser != store.selectedUser && staffNames.contains(store.selectedUser) {
                                        Button("Ben") { store.calendarUser = store.selectedUser }
                                            .font(.caption.bold())
                                            .foregroundColor(calAccent)
                                            .buttonStyle(.plain)
                                    }
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(isGuard ? Color(hex: "2B211E") : Color.white)
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(calBorder.opacity(0.45), lineWidth: 1))
                                .cornerRadius(10)

                                LazyVGrid(columns: columns, spacing: 5) {
                                    ForEach(sh.dates) { d in
                                        let info = ShiftClassifier.classify(person.shifts[d.date])
                                        let col = ResolvedTheme(palette: store.themePalette, mode: .light).pillColors(for: info.category)
                                        let isSel = d.date == store.selectedDate
                                        let isToday = d.date == today
                                        let isHol = ShiftClassifier.isOfficialHoliday(d, in: sh)
                                        let isWknd = ShiftClassifier.isWeekend(d)
                                        let leafTop = isToday ? Color(hex: "CA8A04") : (isHol ? Color(hex: "B91C1C") : (isWknd ? Color(hex: "C2410C") : (isGuard ? Color(hex: "7F1D1D") : retro.headerBg)))

                                        Button {
                                            store.selectedDate = d.date
                                        } label: {
                                            VStack(spacing: 0) {
                                                Text(ShiftClassifier.shortDay(d.dayName).uppercased(with: Locale(identifier: "tr_TR")))
                                                    .font(.system(size: 8.5, weight: .black))
                                                    .lineLimit(1)
                                                    .minimumScaleFactor(0.75)
                                                    .foregroundColor(.white)
                                                    .frame(maxWidth: .infinity)
                                                    .padding(.vertical, 3)
                                                    .background(leafTop)

                                                VStack(spacing: 2) {
                                                    Text(String(d.date.suffix(2)))
                                                        .font(.system(size: 15.5, weight: .black, design: .rounded))
                                                        .lineLimit(1)
                                                        .fixedSize(horizontal: true, vertical: false)
                                                        .foregroundColor(isHol ? Color(hex: "EF4444") : (isToday ? Color(hex: "111827") : (isGuard ? Color.white : Color(hex: "111827"))))

                                                    VStack(spacing: 0) {
                                                        Text(info.line1)
                                                            .font(.system(size: 9.5, weight: .black))
                                                            .lineLimit(1)
                                                            .minimumScaleFactor(0.68)
                                                        if !info.line2.isEmpty {
                                                            Text(info.line2)
                                                                .font(.system(size: 8.5, weight: .bold))
                                                                .lineLimit(1)
                                                                .minimumScaleFactor(0.68)
                                                        }
                                                    }
                                                    .frame(maxWidth: .infinity, minHeight: 26)
                                                    .padding(.horizontal, 1)
                                                    .padding(.vertical, 2)
                                                    .background(col.bg)
                                                    .foregroundColor(col.fg)
                                                    .cornerRadius(5)
                                                }
                                                .padding(.horizontal, 2)
                                                .padding(.vertical, 4)
                                                .frame(maxWidth: .infinity)
                                                .background(isToday ? Color(hex: "FEF9C3") : (isGuard ? Color(hex: "2B211E") : Color.white))
                                            }
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8)
                                                    .stroke(isSel ? calAccent : calBorder.opacity(0.65), lineWidth: isSel ? 2.4 : 1.1)
                                            )
                                            .shadow(color: Color.black.opacity(0.12), radius: 2, y: 1)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }

                                if let entry = selEntry, let info = selInfo {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("\(ShiftClassifier.shortDate(entry.date)) (\(entry.dayName)) • \(person.name)")
                                                .font(.subheadline.bold())
                                                .foregroundColor(calAccent)
                                            Text("Vardiya: \(info.label) • İcapçı: \(sh.icapci[entry.date] ?? "Atanmamış")")
                                                .font(.caption.bold())
                                                .foregroundColor(isGuard ? Color.white : Color(hex: "1F2937"))
                                            if let hName = ShiftClassifier.holidayName(for: entry.date, in: sh) {
                                                Text("🇹🇷 \(hName)")
                                                    .font(.caption.bold())
                                                    .foregroundColor(.red)
                                            }
                                        }
                                        Spacer()
                                        if let startMin = info.startMinutes {
                                            let targetMin = ((startMin - store.autoAlarmLeadMinutes) % 1440 + 1440) % 1440
                                            Button {
                                                store.addAlarm(hour: targetMin / 60, minute: targetMin % 60, label: "\(ShiftClassifier.shortDate(entry.date)) \(info.label)")
                                                store.notifyViaPet("Takvim alarmı eklendi: \(ShiftClassifier.formatMinutes(targetMin))")
                                            } label: {
                                                Image(systemName: "alarm.fill")
                                                    .padding(9)
                                                    .background(isGuard ? Color(hex: "B91C1C") : retro.headerBg)
                                                    .foregroundColor(.white)
                                                    .cornerRadius(9)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                    .padding(11)
                                    .background(isGuard ? Color(hex: "2B211E") : Color.white)
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(calBorder.opacity(0.45), lineWidth: 1))
                                    .cornerRadius(12)
                                }
                            }
                            .padding(12)
                            .background(calPaper)
                        }
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(calBorder, lineWidth: 2))
                        .cornerRadius(18)
                        .sheet(isPresented: $showShareSheet) {
                            ShareScheduleSheet(userName: activeCalUser)
                        }
                    }

                    // Sistem Alarmları (Okunabilir orta boy tipografi)
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            SectionHeadingRow(title: "VARDİYA ALARMLARI", icon: "alarm.fill", headingColor: store.theme.heading)
                            Spacer()
                            Text("Uygulama içi")
                                .font(.caption2.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(store.theme.accent.opacity(0.16))
                                .foregroundColor(store.theme.heading)
                                .clipShape(Capsule())
                        }

                        HStack {
                            DatePicker("Saat", selection: $newAlarmDate, displayedComponents: .hourAndMinute)
                                .labelsHidden()
                            TextField("Alarm notu...", text: $newAlarmLabel)
                                .font(.subheadline)
                                .padding(9)
                                .background(store.theme.soft)
                                .cornerRadius(10)
                            Button("Kur") {
                                let comps = Calendar.current.dateComponents([.hour, .minute], from: newAlarmDate)
                                store.addAlarm(hour: comps.hour ?? 7, minute: comps.minute ?? 0, label: newAlarmLabel)
                                newAlarmLabel = ""
                                store.notifyViaPet("Yeni vardiya alarmı kuruldu!")
                            }
                            .font(.subheadline.bold())
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(store.theme.accent)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                        }

                        ForEach(store.alarms) { alarm in
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(alarm.formattedTime).font(.title3.bold()).foregroundColor(store.theme.text)
                                        if alarm.syncedToSystem {
                                            Text("Sistem")
                                                .font(.caption2.bold())
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.green.opacity(0.20))
                                                .foregroundColor(.green)
                                                .cornerRadius(5)
                                        }
                                    }
                                    Text(alarm.label).font(.subheadline).foregroundColor(store.theme.muted)
                                }
                                Spacer()
                                if alarm.isAppManaged {
                                    Button { editingAlarm = alarm } label: {
                                        Image(systemName: "pencil")
                                            .font(.subheadline.bold())
                                            .padding(7)
                                            .background(store.theme.accent.opacity(0.15))
                                            .foregroundColor(store.theme.accent)
                                            .cornerRadius(8)
                                    }
                                    Toggle("", isOn: Binding(get: { alarm.enabled }, set: { _ in store.toggleAlarm(alarm.id) }))
                                        .labelsHidden()
                                    Button { store.deleteAlarm(alarm.id) } label: {
                                        Image(systemName: "trash").foregroundColor(.red)
                                    }
                                }
                            }
                            .padding(11)
                            .background(store.theme.soft)
                            .cornerRadius(12)
                        }
                    }
                    .padding(14)
                    .background(store.theme.card.opacity(0.95))
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(store.theme.cardBorder, lineWidth: 1))
                    .cornerRadius(18)
                }
                .padding(.horizontal, 14)
                .padding(.top, 6)
                .padding(.bottom, 84)
            }
            .background(PetWallpaperBackground(theme: store.theme))
            .navigationTitle("Geniş Takvim & Alarm")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $editingAlarm) { alarm in
                EditAlarmSheet(alarm: alarm)
            }
        }
    }
}

// MARK: - 4. PROFİL VE AYARLAR (Madde 8, 9, 10, 11, 12, 13)
struct SettingsTabView: View {
    @EnvironmentObject var store: AppStore
    @State private var draftSheetUrl: String = ""
    @State private var draftGasUrl: String = ""
    @State private var urlFeedback: String = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    // Profil
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            if let uiImg = UIImage(named: store.selectedLogo.assetName) ?? UIImage(named: "AppLogo") {
                                Image(uiImage: uiImg)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 48, height: 48)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Bakımevi Vardiya v3.0")
                                    .font(.headline.bold())
                                    .foregroundColor(store.theme.heading)
                                Text("Profil, kilitli bağlantılar, temalar ve asistan")
                                    .font(.caption)
                                    .foregroundColor(store.theme.muted)
                            }
                        }

                        SectionHeadingRow(title: "KULLANICI PROFİLİ", icon: "person.fill", headingColor: store.theme.heading)
                        Picker("Personel", selection: $store.selectedUser) {
                            ForEach(store.allUsers, id: \.self) { name in
                                Text(name).tag(name)
                            }
                        }
                        .onChange(of: store.selectedUser) { newVal in
                            store.calendarUser = newVal
                            store.savePrefs()
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(store.theme.card.opacity(0.95))
                    .cornerRadius(18)

                    // Uygulama Logosu Seçici (3 Seçenek)
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeadingRow(title: "UYGULAMA LOGOSU (3 SEÇENEK)", icon: "app.badge.fill", headingColor: store.theme.heading)
                        HStack(spacing: 10) {
                            ForEach(AppLogoChoice.allCases) { choice in
                                let active = store.selectedLogo == choice
                                Button {
                                    store.selectedLogo = choice
                                    store.savePrefs()
                                } label: {
                                    VStack(spacing: 6) {
                                        ZStack(alignment: .topTrailing) {
                                            if let img = UIImage(named: choice.assetName) {
                                                Image(uiImage: img)
                                                    .resizable()
                                                    .scaledToFill()
                                                    .frame(width: 64, height: 64)
                                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                                            }
                                            if active {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .font(.system(size: 16))
                                                    .foregroundColor(store.theme.accent)
                                                    .background(Circle().fill(Color.white))
                                                    .offset(x: 4, y: -4)
                                            }
                                        }
                                        Text(choice.name)
                                            .font(.caption2.bold())
                                            .foregroundColor(active ? store.theme.accent : store.theme.text)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.8)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .padding(.horizontal, 6)
                                    .background(active ? store.theme.accent.opacity(0.14) : store.theme.soft)
                                    .cornerRadius(14)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14)
                                            .stroke(active ? store.theme.accent : store.theme.cardBorder, lineWidth: active ? 2 : 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(store.theme.card.opacity(0.95))
                    .cornerRadius(18)

                    // Madde 9: Minimal Tema Seçici + 7. Tema Eskişehirspor (Aydınlık & Koyu)
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            SectionHeadingRow(title: "TEMALAR (7 PALET)", icon: "paintpalette.fill", headingColor: store.theme.heading)
                            Spacer()
                            Picker("Mod", selection: Binding(get: { store.themeMode }, set: { store.setThemeMode($0) })) {
                                Image(systemName: "sun.max.fill").tag(AppThemeMode.light)
                                Image(systemName: "moon.stars.fill").tag(AppThemeMode.dark)
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 96)
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(AppThemePalette.allCases) { pal in
                                    let preview = pal.resolved(mode: store.themeMode)
                                    let active = store.themePalette == pal
                                    Button {
                                        store.setTheme(palette: pal, mode: store.themeMode)
                                    } label: {
                                        VStack(spacing: 5) {
                                            HStack(spacing: 3) {
                                                Circle().fill(preview.accent).frame(width: 14, height: 14)
                                                Circle().fill(preview.secondaryAccent).frame(width: 14, height: 14)
                                            }
                                            Text(pal.name)
                                                .font(.system(size: 11.5, weight: .bold))
                                                .foregroundColor(active ? .white : store.theme.text)
                                                .lineLimit(1)
                                        }
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 8)
                                        .background(active ? store.theme.accent : store.theme.soft)
                                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(active ? store.theme.accent : store.theme.cardBorder, lineWidth: active ? 2 : 1))
                                        .cornerRadius(12)
                                    }
                                }
                            }
                        }
                    }
                    .padding(14)
                    .background(store.theme.card.opacity(0.95))
                    .cornerRadius(18)

                    // Madde 12 & 13: 4 Evcil Hayvan Asistanı Seçici (Korsan, Rio, Büyük Tekir, Beyazlı Yavru)
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            SectionHeadingRow(title: "2D HAYVAN ASİSTANI", icon: "pawprint.fill", headingColor: store.theme.heading)
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { store.petEnabled },
                                set: { store.petEnabled = $0; store.savePrefs() }
                            ))
                            .labelsHidden()
                        }

                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                            ForEach(PetAssistantId.allCases) { pet in
                                let active = store.selectedPet == pet
                                Button {
                                    store.selectedPet = pet
                                    store.savePrefs()
                                    store.notifyViaPet("Merhaba! Artık asistanın \(pet.name)!")
                                } label: {
                                    HStack(spacing: 8) {
                                        if let img = UIImage(named: pet.assetName) {
                                            Image(uiImage: img)
                                                .resizable()
                                                .scaledToFit()
                                                .frame(width: 44, height: 44)
                                                .background(store.theme.card)
                                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                        }
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(pet.name)
                                                .font(.subheadline.bold())
                                                .foregroundColor(active ? .white : store.theme.text)
                                                .lineLimit(1)
                                            Text(pet.isDog ? "Köpek" : "Kedi")
                                                .font(.caption2.bold())
                                                .foregroundColor(active ? .white.opacity(0.85) : store.theme.muted)
                                        }
                                        Spacer(minLength: 0)
                                    }
                                    .padding(8)
                                    .background(active ? store.theme.accent : store.theme.soft)
                                    .cornerRadius(12)
                                }
                            }
                        }

                        Button {
                            store.showPetChatSheet = true
                        } label: {
                            Label("Asistana Soru Sor / Rapor Al", systemImage: "bubble.left.and.bubble.right.fill")
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(store.theme.accent.opacity(0.16))
                                .foregroundColor(store.theme.heading)
                                .cornerRadius(11)
                        }
                    }
                    .padding(14)
                    .background(store.theme.card.opacity(0.95))
                    .cornerRadius(18)

                    // Madde 8: Kilitli E-Tablo & Apps Script URL Bağlantıları
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            SectionHeadingRow(title: "E-TABLO BAĞLANTISI", icon: "link.circle.fill", headingColor: store.theme.heading)
                            Spacer()
                            Label(store.urlsLocked ? "Kilitli" : "Düzenlenebilir", systemImage: store.urlsLocked ? "lock.fill" : "lock.open.fill")
                                .font(.caption2.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(store.urlsLocked ? Color.green.opacity(0.18) : Color.orange.opacity(0.2))
                                .foregroundColor(store.urlsLocked ? .green : .orange)
                                .clipShape(Capsule())
                        }

                        TextField("Google E-Tablo Linki", text: $draftSheetUrl)
                            .font(.subheadline)
                            .padding(10)
                            .background(store.theme.soft)
                            .cornerRadius(10)
                            .disabled(store.urlsLocked)
                            .opacity(store.urlsLocked ? 0.72 : 1.0)

                        TextField("Apps Script URL", text: $draftGasUrl)
                            .font(.subheadline)
                            .padding(10)
                            .background(store.theme.soft)
                            .cornerRadius(10)
                            .disabled(store.urlsLocked)
                            .opacity(store.urlsLocked ? 0.72 : 1.0)

                        if !urlFeedback.isEmpty {
                            Text(urlFeedback)
                                .font(.caption.bold())
                                .foregroundColor(store.theme.accent)
                        }

                        HStack(spacing: 8) {
                            if store.urlsLocked {
                                Button {
                                    store.urlsLocked = false
                                    store.savePrefs()
                                } label: {
                                    Label("Kilidi Aç / Düzenle", systemImage: "lock.open.fill")
                                        .font(.caption.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(store.theme.soft)
                                        .foregroundColor(store.theme.heading)
                                        .cornerRadius(10)
                                }
                            } else {
                                Button {
                                    urlFeedback = store.saveAndLockUrls(sheetUrl: draftSheetUrl, scriptUrl: draftGasUrl)
                                } label: {
                                    Label("Kaydet ve Kilitle", systemImage: "lock.fill")
                                        .font(.caption.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(Color.green)
                                        .foregroundColor(.white)
                                        .cornerRadius(10)
                                }
                            }

                            Button {
                                Task {
                                    await store.syncNow()
                                    store.notifyViaPet("Güncelleme tamam: \(store.syncStatusText)")
                                }
                            } label: {
                                Label("Güncelle", systemImage: "arrow.clockwise")
                                    .font(.caption.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(store.theme.accent)
                                    .foregroundColor(.white)
                                    .cornerRadius(10)
                            }
                        }

                        HStack(spacing: 8) {
                            ForEach(SyncIntervalOption.allCases) { opt in
                                Button {
                                    store.syncInterval = opt
                                    store.savePrefs()
                                    store.startAutoSyncTimer()
                                } label: {
                                    Text(opt.title)
                                        .font(.caption.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(store.syncInterval == opt ? store.theme.accent : store.theme.soft)
                                        .foregroundColor(store.syncInterval == opt ? .white : store.theme.text)
                                        .cornerRadius(9)
                                }
                            }
                        }
                    }
                    .padding(14)
                    .background(store.theme.card.opacity(0.95))
                    .cornerRadius(18)

                    // İzinler
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHeadingRow(title: "BİLDİRİM & TAKVİM İZNİ", icon: "bell.badge.fill", headingColor: store.theme.heading)

                        HStack {
                            VStack(alignment: .leading) {
                                Text("Bildirim Alarmı").font(.subheadline.bold()).foregroundColor(store.theme.text)
                                Text(store.notificationStatus).font(.caption).foregroundColor(store.theme.muted)
                            }
                            Spacer()
                            Button("İzin Ver") { store.requestNotificationPermission() }
                                .font(.caption.bold())
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(store.theme.accent.opacity(0.18))
                                .foregroundColor(store.theme.accent)
                                .cornerRadius(8)
                        }
                        .padding(10)
                        .background(store.theme.soft)
                        .cornerRadius(12)

                        HStack {
                            VStack(alignment: .leading) {
                                Text("Sistem Takvim Alarmı").font(.subheadline.bold()).foregroundColor(store.theme.text)
                                Text(store.calendarPermissionStatus).font(.caption).foregroundColor(store.theme.muted)
                            }
                            Spacer()
                            Button("Bağla") { store.requestCalendarPermission() }
                                .font(.caption.bold())
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(store.theme.accent.opacity(0.18))
                                .foregroundColor(store.theme.accent)
                                .cornerRadius(8)
                        }
                        .padding(10)
                        .background(store.theme.soft)
                        .cornerRadius(12)
                    }
                    .padding(14)
                    .background(store.theme.card.opacity(0.95))
                    .cornerRadius(18)
                }
                .padding(.horizontal, 14)
                .padding(.top, 6)
                .padding(.bottom, 84)
            }
            .background(PetWallpaperBackground(theme: store.theme))
            .navigationTitle("Profil ve Ayarlar")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                draftSheetUrl = store.excelUrl
                draftGasUrl = store.gasUrl
            }
        }
    }
}
