import SwiftUI
import Combine
import UIKit

// MARK: - Madde 11: Evcil Hayvan Temalı Arka Plan Duvar Deseni (Pati, Kulübe, Mama/Su Kabı, Kedi/Köpek)
struct PetWallpaperBackground: View {
    let theme: ResolvedTheme

    var body: some View {
        ZStack {
            theme.bg.ignoresSafeArea()
            GeometryReader { geo in
                let cols = max(4, Int(geo.size.width / 82))
                let rows = max(8, Int(geo.size.height / 92))
                let opacity = theme.isDark ? 0.065 : 0.055
                Canvas { context, size in
                    let cellW = size.width / CGFloat(cols)
                    let cellH = size.height / CGFloat(rows)
                    for r in 0..<rows {
                        for c in 0..<cols {
                            let idx = (r * 7 + c * 3) % 5
                            let cx = CGFloat(c) * cellW + (r % 2 == 0 ? cellW * 0.35 : cellW * 0.65)
                            let cy = CGFloat(r) * cellH + cellH * 0.45
                            let tint = (r + c) % 2 == 0 ? theme.accent.opacity(opacity) : theme.heading.opacity(opacity)
                            drawMotif(in: context, kind: idx, center: CGPoint(x: cx, y: cy), color: tint)
                        }
                    }
                }
                .allowsHitTesting(false)
            }
            .ignoresSafeArea()
        }
    }

    private func drawMotif(in ctx: GraphicsContext, kind: Int, center: CGPoint, color: Color) {
        switch kind {
        case 0: // Pati izi
            let mainPad = Path(ellipseIn: CGRect(x: center.x - 8, y: center.y - 4, width: 16, height: 13))
            ctx.fill(mainPad, with: .color(color))
            let toes: [(CGFloat, CGFloat)] = [(-10, -10), (-3.5, -13), (3.5, -13), (10, -10)]
            for t in toes {
                ctx.fill(Path(ellipseIn: CGRect(x: center.x + t.0 - 3, y: center.y + t.1 - 3.5, width: 6, height: 7)), with: .color(color))
            }
        case 1: // Kulübe
            var roof = Path()
            roof.move(to: CGPoint(x: center.x - 13, y: center.y - 2))
            roof.addLine(to: CGPoint(x: center.x, y: center.y - 13))
            roof.addLine(to: CGPoint(x: center.x + 13, y: center.y - 2))
            roof.closeSubpath()
            ctx.fill(roof, with: .color(color))
            let body = Path(roundedRect: CGRect(x: center.x - 10, y: center.y - 2, width: 20, height: 14), cornerRadius: 2)
            ctx.stroke(body, with: .color(color), lineWidth: 2)
        case 2: // Mama / Su Kabı
            var bowl = Path()
            bowl.move(to: CGPoint(x: center.x - 11, y: center.y))
            bowl.addLine(to: CGPoint(x: center.x + 11, y: center.y))
            bowl.addLine(to: CGPoint(x: center.x + 14, y: center.y + 9))
            bowl.addLine(to: CGPoint(x: center.x - 14, y: center.y + 9))
            bowl.closeSubpath()
            ctx.fill(bowl, with: .color(color))
            ctx.fill(Path(ellipseIn: CGRect(x: center.x - 8, y: center.y - 4, width: 16, height: 6)), with: .color(color))
        case 3: // Kedi Silueti (kulaklar + baş)
            let head = Path(ellipseIn: CGRect(x: center.x - 9, y: center.y - 7, width: 18, height: 16))
            ctx.fill(head, with: .color(color))
            var earL = Path()
            earL.move(to: CGPoint(x: center.x - 8, y: center.y - 3))
            earL.addLine(to: CGPoint(x: center.x - 9, y: center.y - 13))
            earL.addLine(to: CGPoint(x: center.x - 2, y: center.y - 7))
            earL.closeSubpath()
            ctx.fill(earL, with: .color(color))
            var earR = Path()
            earR.move(to: CGPoint(x: center.x + 8, y: center.y - 3))
            earR.addLine(to: CGPoint(x: center.x + 9, y: center.y - 13))
            earR.addLine(to: CGPoint(x: center.x + 2, y: center.y - 7))
            earR.closeSubpath()
            ctx.fill(earR, with: .color(color))
        default: // Kemik
            let bar = Path(roundedRect: CGRect(x: center.x - 10, y: center.y - 3, width: 20, height: 6), cornerRadius: 3)
            ctx.fill(bar, with: .color(color))
            let ends: [(CGFloat, CGFloat)] = [(-11, -4), (-11, 1), (8, -4), (8, 1)]
            for e in ends {
                ctx.fill(Path(ellipseIn: CGRect(x: center.x + e.0, y: center.y + e.1, width: 6, height: 6)), with: .color(color))
            }
        }
    }
}

// MARK: - Madde 13: 2D Gerçekçi Fizikli Canlı Evcil Hayvan Asistanı + Mini Yuva (50 FPS)
enum PetBehaviorState: String {
    case walk, idle, sniff, stalk, stretch, pounce, groom, eat, drink, poop, sleep, play, flee
}

enum PetStationTarget {
    case none, food, water, bed, toilet
}

struct PetPawPrint: Identifiable {
    let id = UUID()
    let x: CGFloat
    let y: CGFloat
    let angle: Double
    var life: Double
}

struct PetParticle: Identifiable {
    let id = UUID()
    let emoji: String
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var life: Double
    let size: CGFloat
}

struct PetAssistantOverlay: View {
    @EnvironmentObject var store: AppStore

    // Fizik & Lokomosyon
    @State private var posX: CGFloat = 140
    @State private var posY: CGFloat = 540
    @State private var velX: CGFloat = 0
    @State private var velY: CGFloat = 0
    @State private var targetX: CGFloat = 220
    @State private var targetY: CGFloat = 500
    @State private var facingRight: Bool = true
    @State private var behavior: PetBehaviorState = .walk
    @State private var pendingStation: PetStationTarget = .none
    @State private var stateTimer: Double = 2.5
    @State private var simTime: Double = 0
    @State private var stridePhase: Double = 0
    @State private var jumpHeight: CGFloat = 0
    @State private var jumpVel: CGFloat = 0
    @State private var particleAccum: Double = 0

    // İhtiyaçlar & Mini Yuva (Pati Köşesi) Durumu
    @State private var cornerExpanded: Bool = true
    @State private var foodBowl: Double = 75     // 0...100
    @State private var waterBowl: Double = 80    // 0...100
    @State private var hunger: Double = 76       // 0...100
    @State private var thirst: Double = 80       // 0...100
    @State private var energy: Double = 86       // 0...100
    @State private var bladder: Double = 24      // 0...100 (yüksek = tuvalet ihtiyacı)
    @State private var hygiene: Double = 88      // 0...100
    @State private var padHasPoop: Bool = false

    // Görsel Efektler
    @State private var bubbleText: String? = nil
    @State private var bubbleTimer: Double = 0
    @State private var showHeart: Bool = false
    @State private var pawPrints: [PetPawPrint] = []
    @State private var particles: [PetParticle] = []
    @State private var pawStepAccum: CGFloat = 0
    @State private var didInitPos: Bool = false

    private let dt: Double = 0.02 // 50 FPS akıcı fizik adımı
    private let ticker = Timer.publish(every: 0.02, on: .main, in: .common).autoconnect()

    // Mini Yuva koordinatları (sol-alt, alt sekme çubuğunun hemen üstü, mevcut tasarıma dokunmaz)
    private func stationPoint(_ station: PetStationTarget, in size: CGSize) -> CGPoint {
        let baseY = max(180, size.height - 134)
        switch station {
        case .food:   return CGPoint(x: 42, y: baseY)
        case .water:  return CGPoint(x: 94, y: baseY)
        case .bed:    return CGPoint(x: 146, y: baseY)
        case .toilet: return CGPoint(x: 198, y: baseY)
        case .none:   return CGPoint(x: posX, y: posY)
        }
    }

    private var needsAttention: Bool {
        foodBowl < 20 || waterBowl < 20 || padHasPoop || hunger < 35 || thirst < 35
    }

    var body: some View {
        GeometryReader { geo in
            if store.petEnabled {
                ZStack {
                    // 1) Yumuşak kaybolan pati izleri
                    ForEach(pawPrints) { paw in
                        Text("🐾")
                            .font(.system(size: 10))
                            .rotationEffect(.degrees(paw.angle))
                            .opacity(max(0, paw.life * 0.42))
                            .position(x: paw.x, y: paw.y)
                            .allowsHitTesting(false)
                    }

                    // 2) Mini Yuva (Pati Köşesi) — Mevcut tasarıma dokunmayan kompakt yüzer alan
                    VStack {
                        Spacer()
                        HStack {
                            petCornerDock(in: geo.size)
                            Spacer()
                        }
                        .padding(.leading, 10)
                        .padding(.bottom, 76)
                    }

                    // 3) Hayvan Asistanı (50 FPS Organik Fizik)
                    VStack(spacing: 2) {
                        if let msg = bubbleText {
                            Text(msg)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(store.theme.text)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(store.theme.card)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(store.theme.accent, lineWidth: 1.4)
                                )
                                .cornerRadius(10)
                                .shadow(color: Color.black.opacity(0.15), radius: 4, y: 2)
                                .frame(maxWidth: 196)
                                .multilineTextAlignment(.center)
                        }

                        ZStack(alignment: .bottom) {
                            // Dinamik zemin gölgesi (zıplarken küçülür, uyurken/gerinirken yayılır)
                            Ellipse()
                                .fill(Color.black.opacity(shadowOpacity))
                                .frame(width: shadowWidth, height: 11)
                                .blur(radius: 2.5)
                                .offset(y: 3)

                            ZStack(alignment: .topTrailing) {
                                HStack(spacing: 2) {
                                    if behavior == .eat && !cornerExpanded {
                                        Text("🥣").font(.system(size: 17)).offset(y: 12)
                                    } else if behavior == .drink && !cornerExpanded {
                                        Text("💧").font(.system(size: 16)).offset(y: 12)
                                    }

                                    petSpriteView
                                        .scaleEffect(x: (facingRight ? 1 : -1) * bodyScaleX, y: bodyScaleY, anchor: .bottom)
                                        .rotationEffect(.degrees(bodyTiltAngle), anchor: .bottom)
                                        .offset(y: -jumpHeight + gaitBobOffset)
                                }

                                if showHeart {
                                    Text(store.selectedPet.isDog ? "❤️" : "💕")
                                        .font(.system(size: 16))
                                        .offset(x: 4, y: -14 - jumpHeight * 0.4)
                                } else if behavior == .sleep {
                                    Text("💤")
                                        .font(.system(size: 14))
                                        .offset(x: 6, y: -8 + CGFloat(sin(simTime * 2.0) * 3.0))
                                } else if behavior == .groom {
                                    Text("👅")
                                        .font(.system(size: 13))
                                        .offset(x: 4, y: -6)
                                } else if behavior == .sniff {
                                    Text("👃")
                                        .font(.system(size: 12))
                                        .offset(x: 6, y: 4)
                                }
                            }
                        }
                    }
                    .position(x: posX, y: posY)
                    .onTapGesture(count: 2) {
                        store.showPetChatSheet = true
                    }
                    .onTapGesture(count: 1) {
                        handleSingleTap(in: geo.size)
                    }

                    // 4) Canlı İhtiyaç Partikülleri (🍖, 💧, 💦, 💤, ✨, 💨, ❤️, 🧹)
                    ForEach(particles) { pt in
                        Text(pt.emoji)
                            .font(.system(size: pt.size))
                            .opacity(max(0, min(1, pt.life * 1.4)))
                            .scaleEffect(0.75 + CGFloat(1.0 - pt.life) * 0.4)
                            .position(x: pt.x, y: pt.y)
                            .allowsHitTesting(false)
                    }
                }
                .onAppear {
                    if !didInitPos {
                        posX = min(max(56, geo.size.width * 0.72), geo.size.width - 56)
                        posY = max(160, geo.size.height - 150)
                        pickTarget(in: geo.size)
                        didInitPos = true
                    }
                    if store.syncHealth == .updateAvailable {
                        showBubble("🔔 Yeni E-Tablo güncellemesi var! Çift tıkla.")
                    }
                }
                .onReceive(ticker) { _ in
                    stepSimulation(in: geo.size)
                }
                .onChange(of: store.petNotificationText) { newMsg in
                    if let m = newMsg, !m.isEmpty {
                        showBubble("🔔 \(m)")
                        behavior = .play
                        jumpVel = 240
                        stateTimer = 2.4
                        store.petNotificationText = nil
                    }
                }
            }
        }
        .ignoresSafeArea(.keyboard)
    }

    // MARK: - Kompakt Mini Yuva (Pati Köşesi) Tasarımı
    @ViewBuilder
    private func petCornerDock(in size: CGSize) -> some View {
        if !cornerExpanded {
            Button {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                    cornerExpanded = true
                }
            } label: {
                ZStack(alignment: .topTrailing) {
                    HStack(spacing: 4) {
                        Text("🏠").font(.system(size: 14))
                        Text("Yuva")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundColor(store.theme.heading)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(store.theme.card.opacity(0.94))
                    .overlay(
                        Capsule().stroke(store.theme.accent.opacity(0.55), lineWidth: 1.2)
                    )
                    .clipShape(Capsule())
                    .shadow(color: Color.black.opacity(0.14), radius: 5, y: 2)

                    if needsAttention {
                        Circle()
                            .fill(Color.orange)
                            .frame(width: 8, height: 8)
                            .offset(x: 2, y: -2)
                    }
                }
            }
            .buttonStyle(.plain)
        } else {
            HStack(spacing: 6) {
                // 1) Mama Kabı
                stationButton(
                    icon: "🥣",
                    label: "Mama",
                    fill: foodBowl / 100.0,
                    barColor: foodBowl > 35 ? Color(red: 0.85, green: 0.52, blue: 0.16) : Color.red,
                    badge: foodBowl < 20 ? "!" : nil
                ) {
                    refillFood(in: size)
                }

                // 2) Su Kabı
                stationButton(
                    icon: "💧",
                    label: "Su",
                    fill: waterBowl / 100.0,
                    barColor: waterBowl > 35 ? Color(red: 0.16, green: 0.58, blue: 0.92) : Color.red,
                    badge: waterBowl < 20 ? "!" : nil
                ) {
                    refillWater(in: size)
                }

                // 3) Minder / Yatak
                stationButton(
                    icon: "🛏️",
                    label: "Uyku",
                    fill: energy / 100.0,
                    barColor: Color.purple,
                    badge: behavior == .sleep ? "z" : nil
                ) {
                    callToBed(in: size)
                }

                // 4) Kum / Çim Alanı (Temizleme & Tımar)
                stationButton(
                    icon: padHasPoop ? "💩" : (store.selectedPet.isDog ? "🌿" : "🪣"),
                    label: padHasPoop ? "Temizle" : "Bakım",
                    fill: hygiene / 100.0,
                    barColor: padHasPoop ? Color.orange : Color.green,
                    badge: padHasPoop ? "!" : nil
                ) {
                    handlePadTap(in: size)
                }

                // Küçült butonu
                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.82)) {
                        cornerExpanded = false
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(store.theme.muted)
                        .frame(width: 18, height: 42)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(store.theme.card.opacity(0.93))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(store.theme.accent.opacity(0.45), lineWidth: 1.2)
            )
            .shadow(color: Color.black.opacity(0.14), radius: 7, y: 3)
        }
    }

    private func stationButton(icon: String, label: String, fill: Double, barColor: Color, badge: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 2) {
                    Text(icon).font(.system(size: 16))
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.gray.opacity(0.22))
                            Capsule()
                                .fill(barColor)
                                .frame(width: max(3, g.size.width * CGFloat(min(1, max(0, fill)))))
                        }
                    }
                    .frame(width: 34, height: 4)
                    Text(label)
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundColor(store.theme.muted)
                        .lineLimit(1)
                }
                .frame(width: 42, height: 44)
                .background(store.theme.soft.opacity(0.65))
                .cornerRadius(10)

                if let b = badge {
                    Text(b)
                        .font(.system(size: 8, weight: .black))
                        .foregroundColor(.white)
                        .frame(width: 13, height: 13)
                        .background(b == "z" ? Color.purple : Color.red)
                        .clipShape(Circle())
                        .offset(x: 3, y: -3)
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Mini Yuva Etkileşimleri
    private func spawnBurst(_ emojis: [String], at pt: CGPoint, count: Int = 3) {
        for i in 0..<count {
            let emoji = emojis[i % emojis.count]
            let p = PetParticle(
                emoji: emoji,
                x: pt.x + CGFloat.random(in: -14...14),
                y: pt.y + CGFloat.random(in: -8...6),
                vx: CGFloat.random(in: -18...18),
                vy: CGFloat.random(in: -44 ... -22),
                life: 1.0,
                size: CGFloat.random(in: 12...16)
            )
            particles.append(p)
        }
        if particles.count > 18 {
            particles.removeFirst(particles.count - 18)
        }
    }

    private func sendPet(to station: PetStationTarget, in size: CGSize) {
        let dest = stationPoint(station, in: size)
        pendingStation = station
        targetX = dest.x
        targetY = dest.y
        behavior = .walk
        stateTimer = 8.0
    }

    private func refillFood(in size: CGSize) {
        foodBowl = 100
        let pt = stationPoint(.food, in: size)
        spawnBurst(["🍖", "✨", "🥣"], at: CGPoint(x: pt.x, y: pt.y + 18), count: 4)
        showBubble(store.selectedPet.isDog ? "Yaşasın taze mama! Geliyorum! 🍖" : "Mama sesi duydum, geliyorum! 🥣", duration: 3.2)
        sendPet(to: .food, in: size)
    }

    private func refillWater(in size: CGSize) {
        waterBowl = 100
        let pt = stationPoint(.water, in: size)
        spawnBurst(["💧", "💦", "✨"], at: CGPoint(x: pt.x, y: pt.y + 18), count: 4)
        showBubble("Taze su konuldu, hemen içeyim! 💧", duration: 3.0)
        sendPet(to: .water, in: size)
    }

    private func callToBed(in size: CGSize) {
        let pt = stationPoint(.bed, in: size)
        spawnBurst(["💤", "✨"], at: CGPoint(x: pt.x, y: pt.y + 16), count: 3)
        showBubble("Minderime geçip biraz kestireyim... 🛏️", duration: 3.0)
        sendPet(to: .bed, in: size)
    }

    private func handlePadTap(in size: CGSize) {
        let pt = stationPoint(.toilet, in: size)
        if padHasPoop {
            padHasPoop = false
            hygiene = min(100, hygiene + 25)
            spawnBurst(["🧹", "✨", "💚"], at: CGPoint(x: pt.x, y: pt.y + 16), count: 5)
            showBubble("Alanım tertemiz oldu, teşekkürler! ✨", duration: 3.0)
            behavior = .play
            jumpVel = 240
            stateTimer = 2.0
        } else {
            hygiene = 100
            spawnBurst(["✨", "👅", "❤️"], at: CGPoint(x: posX, y: posY - 12), count: 4)
            showBubble(store.selectedPet.isDog ? "Tüylerim parladı! ✨" : "Mırrr... Tımar vakti! ✨", duration: 2.8)
            behavior = .groom
            pendingStation = .none
            stateTimer = 3.2
        }
    }

    private var petSpriteView: some View {
        Group {
            if let img = UIImage(named: store.selectedPet.assetName) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 68, height: 68)
                    .shadow(color: Color.black.opacity(0.18), radius: 3, y: 2)
            } else {
                Text(store.selectedPet.isDog ? "🐕" : "🐱")
                    .font(.system(size: 46))
            }
        }
    }

    private var currentSpeed: CGFloat {
        hypot(velX, velY)
    }

    private var shadowWidth: CGFloat {
        if behavior == .sleep { return 54 }
        if behavior == .stretch { return 56 }
        if behavior == .poop { return 48 }
        let airFactor = max(0.45, 1.0 - jumpHeight / 75.0)
        return 44 * airFactor
    }

    private var shadowOpacity: Double {
        max(0.08, 0.24 - Double(jumpHeight) * 0.003)
    }

    // Tüm ihtiyaçlara özel gerçekçi squash & stretch + nefes fiziği
    private var bodyScaleX: CGFloat {
        let breath = CGFloat(sin(simTime * (behavior == .sleep ? 1.8 : 3.2)))
        switch behavior {
        case .stretch:
            return 1.20 + CGFloat(sin(simTime * 2.2) * 0.05)
        case .sleep:
            return 1.12 + breath * 0.035
        case .stalk:
            return 1.10
        case .poop:
            return 1.08 + CGFloat(sin(simTime * 16.0) * 0.025)
        case .eat:
            return 1.04 + CGFloat(abs(sin(simTime * 8.5)) * 0.04)
        case .drink:
            return 1.03 + CGFloat(abs(sin(simTime * 11.5)) * 0.03)
        case .groom:
            return 0.96 + CGFloat(sin(simTime * 6.5) * 0.04)
        case .pounce, .flee, .play:
            return jumpHeight > 4 ? 0.90 : 1.08
        case .walk:
            return 1.0 + CGFloat(cos(stridePhase * 2.0) * 0.035)
        default:
            return 1.0 - breath * 0.015
        }
    }

    private var bodyScaleY: CGFloat {
        let breath = CGFloat(sin(simTime * (behavior == .sleep ? 1.8 : 3.2)))
        switch behavior {
        case .stretch:
            return 0.82 - CGFloat(sin(simTime * 2.2) * 0.04)
        case .sleep:
            return 0.80 - breath * 0.04
        case .stalk:
            return 0.86
        case .poop:
            return 0.86 - CGFloat(abs(sin(simTime * 16.0)) * 0.025)
        case .eat:
            return 0.92 + CGFloat(sin(simTime * 8.5) * 0.05)
        case .drink:
            return 0.93 + CGFloat(sin(simTime * 11.5) * 0.04)
        case .groom:
            return 0.95 + CGFloat(cos(simTime * 6.5) * 0.035)
        case .pounce, .flee, .play:
            return jumpHeight > 4 ? 1.13 : 0.92
        case .walk:
            return 1.0 - CGFloat(cos(stridePhase * 2.0) * 0.04)
        default:
            return 1.0 + breath * 0.025
        }
    }

    private var gaitBobOffset: CGFloat {
        switch behavior {
        case .walk:
            return CGFloat(-abs(sin(stridePhase)) * min(6.0, Double(currentSpeed) * 0.045))
        case .stalk:
            return CGFloat(-abs(sin(stridePhase * 0.7)) * 1.8)
        case .eat:
            return CGFloat(sin(simTime * 8.5) * 3.2 + 3.0)
        case .drink:
            return CGFloat(sin(simTime * 11.5) * 2.4 + 3.5)
        case .sleep:
            return 6.0
        case .poop:
            return 5.5
        case .groom:
            return CGFloat(sin(simTime * 6.5) * 1.5 + 1.5)
        default:
            return 0
        }
    }

    private var bodyTiltAngle: Double {
        let dirSign: Double = facingRight ? 1.0 : -1.0
        switch behavior {
        case .walk:
            let lean = min(7.0, Double(currentSpeed) * 0.04) * dirSign
            let stepRock = sin(stridePhase * 2.0) * 3.5
            let rioWag = store.selectedPet == .rio ? sin(simTime * 14.0) * 4.5 : 0
            return lean + stepRock + rioWag
        case .flee, .pounce:
            return (11.0 * dirSign) + sin(simTime * 18.0) * 5.0
        case .sniff:
            return 14.0 * dirSign + sin(simTime * 10.5) * 3.0
        case .eat:
            return 14.0 * dirSign + sin(simTime * 8.5) * 5.5
        case .drink:
            return 15.0 * dirSign + sin(simTime * 11.5) * 4.0
        case .groom:
            return sin(simTime * 6.5) * 10.5
        case .poop:
            return -6.0 * dirSign + sin(simTime * 20.0) * 2.2
        case .play:
            return sin(simTime * 15.0) * 9.5
        case .stalk:
            return 6.0 * dirSign + sin(simTime * 12.0) * 2.0
        case .stretch:
            return -8.0 * dirSign * sin(simTime * 2.2)
        case .idle:
            return store.selectedPet == .rio ? sin(simTime * 11.0) * 4.0 : sin(simTime * 2.5) * 1.2
        default:
            return 0
        }
    }

    private func showBubble(_ text: String, duration: Double = 3.8) {
        bubbleText = text
        bubbleTimer = duration
    }

    private func pickTarget(in size: CGSize, farFromCurrent: Bool = false) {
        let minX: CGFloat = 50
        let maxX: CGFloat = max(90, size.width - 50)
        let minY: CGFloat = 135
        let maxY: CGFloat = max(220, size.height - 155)
        if farFromCurrent {
            targetX = posX < size.width * 0.5 ? CGFloat.random(in: (size.width * 0.6)...maxX) : CGFloat.random(in: minX...(size.width * 0.4))
            targetY = CGFloat.random(in: minY...maxY)
        } else {
            targetX = CGFloat.random(in: minX...maxX)
            targetY = CGFloat.random(in: minY...maxY)
        }
    }

    private func handleSingleTap(in size: CGSize) {
        let pet = store.selectedPet
        let line = pet.tapLines.randomElement() ?? "Merhaba!"
        showBubble(line, duration: 3.6)
        showHeart = true
        pendingStation = .none
        spawnBurst(pet.isDog ? ["❤️", "✨"] : ["💕", "🐾"], at: CGPoint(x: posX, y: posY - 14), count: 3)

        if !pet.isDog && Int.random(in: 0...2) == 0 {
            behavior = .flee
            stateTimer = pet == .yavru ? 1.8 : 1.5
            pickTarget(in: size, farFromCurrent: true)
            jumpVel = pet == .yavru ? 270 : 190
        } else if !pet.isDog && pet == .tekir && Int.random(in: 0...1) == 0 {
            behavior = .stretch
            stateTimer = 2.4
        } else {
            behavior = .play
            stateTimer = 2.0
            jumpVel = pet.isDog ? 250 : 285
        }
    }

    private func stepSimulation(in size: CGSize) {
        simTime += dt

        // Doğal yavaş ihtiyaç değişimi
        hunger = max(0, hunger - dt * 0.35)
        thirst = max(0, thirst - dt * 0.42)
        energy = max(0, energy - dt * (behavior == .walk || behavior == .play ? 0.38 : 0.14))
        hygiene = max(0, hygiene - dt * 0.12)
        bladder = min(100, bladder + dt * 0.28)

        // Aktif ihtiyaç animasyonu sırasında metreleri doldur ve özel partiküller üret
        particleAccum += dt
        if behavior == .eat {
            hunger = min(100, hunger + dt * 16.0)
            foodBowl = max(0, foodBowl - dt * 7.5)
            bladder = min(100, bladder + dt * 4.5)
            if particleAccum >= 0.55 {
                particleAccum = 0
                spawnBurst(["🍖", "✨"], at: CGPoint(x: posX + (facingRight ? 18 : -18), y: posY + 6), count: 1)
            }
        } else if behavior == .drink {
            thirst = min(100, thirst + dt * 18.0)
            waterBowl = max(0, waterBowl - dt * 8.5)
            bladder = min(100, bladder + dt * 6.0)
            if particleAccum >= 0.48 {
                particleAccum = 0
                spawnBurst(["💧", "💦"], at: CGPoint(x: posX + (facingRight ? 18 : -18), y: posY + 6), count: 1)
            }
        } else if behavior == .sleep {
            energy = min(100, energy + dt * 14.0)
            if particleAccum >= 1.1 {
                particleAccum = 0
                spawnBurst(["💤"], at: CGPoint(x: posX + 10, y: posY - 18), count: 1)
            }
        } else if behavior == .groom {
            hygiene = min(100, hygiene + dt * 15.0)
            if particleAccum >= 0.65 {
                particleAccum = 0
                spawnBurst(["✨", "👅"], at: CGPoint(x: posX, y: posY - 10), count: 1)
            }
        } else if behavior == .poop {
            if particleAccum >= 0.7 {
                particleAccum = 0
                spawnBurst(["💨"], at: CGPoint(x: posX + (facingRight ? -16 : 16), y: posY + 14), count: 1)
            }
        }

        if bubbleTimer > 0 {
            bubbleTimer -= dt
            if bubbleTimer <= 0 {
                bubbleText = nil
                showHeart = false
            }
        }

        if !pawPrints.isEmpty {
            pawPrints = pawPrints.compactMap { p in
                var np = p
                np.life -= dt * 0.55
                return np.life > 0 ? np : nil
            }
        }

        if !particles.isEmpty {
            particles = particles.compactMap { p in
                var np = p
                np.x += np.vx * CGFloat(dt)
                np.y += np.vy * CGFloat(dt)
                np.life -= dt * 0.9
                return np.life > 0 ? np : nil
            }
        }

        // Dikey zıplama yerçekimi fiziği
        if jumpHeight > 0 || jumpVel != 0 {
            jumpHeight += jumpVel * CGFloat(dt)
            jumpVel -= 920 * CGFloat(dt)
            if jumpHeight <= 0 {
                jumpHeight = 0
                jumpVel = 0
            }
        }

        let minX: CGFloat = 34
        let maxX: CGFloat = max(88, size.width - 42)
        let minY: CGFloat = 130
        let maxY: CGFloat = max(210, size.height - 118)

        let pet = store.selectedPet
        let isMovingState = behavior == .walk || behavior == .flee || behavior == .stalk || behavior == .pounce

        if isMovingState {
            let dx = targetX - posX
            let dy = targetY - posY
            let dist = hypot(dx, dy)

            let maxSpeed: CGFloat = {
                switch behavior {
                case .flee: return pet == .yavru ? 245 : 190
                case .pounce: return 230
                case .stalk: return 46
                default:
                    if pendingStation != .none { return 128 } // Mama/su/yatak çağrısına hevesli yürüyüş
                    if pet == .yavru { return 118 }
                    if pet == .tekir { return 62 }
                    if pet == .rio { return 96 }
                    return 90
                }
            }()

            let arriveRadius: CGFloat = 56
            let desiredSpeed = dist < arriveRadius ? maxSpeed * max(0.18, dist / arriveRadius) : maxSpeed
            let wander = CGFloat(sin(simTime * 2.4)) * (behavior == .walk && pendingStation == .none ? 14.0 : 3.0)
            let desiredVX = dist > 2 ? (dx / dist) * desiredSpeed : 0
            let desiredVY = dist > 2 ? (dy / dist) * desiredSpeed + wander : 0

            let accel: CGFloat = behavior == .flee || behavior == .pounce ? 8.5 : 4.8
            velX += (desiredVX - velX) * min(1, accel * CGFloat(dt))
            velY += (desiredVY - velY) * min(1, accel * CGFloat(dt))

            posX = min(max(minX, posX + velX * CGFloat(dt)), maxX)
            posY = min(max(minY, posY + velY * CGFloat(dt)), maxY)

            if abs(velX) > 6 {
                facingRight = velX >= 0
            }

            let spd = hypot(velX, velY)
            stridePhase += Double(spd) * dt * 0.14

            if jumpHeight < 2 && spd > 28 {
                pawStepAccum += spd * CGFloat(dt)
                if pawStepAccum >= 32 {
                    pawStepAccum = 0
                    let ang = atan2(Double(velY), Double(velX)) * 180.0 / .pi + 90.0
                    pawPrints.append(PetPawPrint(x: posX, y: posY + 26, angle: ang, life: 1.0))
                    if pawPrints.count > 6 { pawPrints.removeFirst() }
                }
            }

            // Hedefe varış kontrolü
            if dist < 16 {
                if pendingStation != .none {
                    arriveAtStation(pendingStation, in: size)
                    return
                } else {
                    stateTimer = min(stateTimer, 0.05)
                }
            }
        } else {
            velX *= 0.84
            velY *= 0.84
            if behavior == .play && jumpHeight == 0 && Int.random(in: 0...14) == 0 {
                jumpVel = pet.isDog ? 195 : 230
            }
        }

        stateTimer -= dt
        if stateTimer <= 0 {
            if behavior == .poop {
                bladder = 0
                padHasPoop = true
                spawnBurst(["💨", "✨"], at: CGPoint(x: posX, y: posY + 14), count: 3)
            }
            pickNextBehavior(in: size)
        }
    }

    private func arriveAtStation(_ station: PetStationTarget, in size: CGSize) {
        let pet = store.selectedPet
        pendingStation = .none
        particleAccum = 0
        switch station {
        case .food:
            if foodBowl > 5 {
                behavior = .eat
                stateTimer = 3.8
                showBubble(pet.isDog ? "Ham hum! Mama nefis! 🥣" : "Kıtır kıtır mama keyfi! 🥣", duration: 3.4)
            } else {
                behavior = .idle
                stateTimer = 2.6
                showBubble("Mama kabım boşalmış, doldurur musun? 🥣", duration: 3.6)
            }
        case .water:
            if waterBowl > 5 {
                behavior = .drink
                stateTimer = 3.2
                showBubble("Lıkır lıkır serin su! 💧", duration: 3.0)
            } else {
                behavior = .idle
                stateTimer = 2.6
                showBubble("Su kabım boş, su koyar mısın? 💧", duration: 3.6)
            }
        case .bed:
            behavior = .sleep
            stateTimer = pet == .tekir ? 6.5 : 5.0
            showBubble("Minderim çok rahat... İyi uykular 💤", duration: 2.8)
        case .toilet:
            behavior = .poop
            stateTimer = 2.6
            showBubble(pet.isDog ? "Çim alanıma uğradım 🌿" : "Kum kabına girdim 🪣", duration: 2.5)
        case .none:
            behavior = .idle
            stateTimer = 2.0
        }
    }

    private func pickNextBehavior(in size: CGSize) {
        let pet = store.selectedPet

        // 1) İhtiyaç öncelikli otonom karar mekanizması
        if bladder >= 78 && !padHasPoop {
            sendPet(to: .toilet, in: size)
            return
        }
        if hunger < 42 {
            sendPet(to: .food, in: size)
            return
        }
        if thirst < 42 {
            sendPet(to: .water, in: size)
            return
        }
        if energy < 34 {
            sendPet(to: .bed, in: size)
            return
        }
        if hygiene < 52 {
            behavior = .groom
            stateTimer = 3.2
            showBubble("Tüylerimi temizliyorum... ✨", duration: 2.8)
            return
        }

        // 2) Doğal günlük davranış havuzu
        let r = Int.random(in: 0..<100)
        if r < 40 {
            behavior = .walk
            pendingStation = .none
            pickTarget(in: size)
            stateTimer = Double.random(in: 3.0...5.8)
        } else if r < 54 {
            if pet.isDog {
                behavior = .sniff
                stateTimer = Double.random(in: 2.2...3.5)
                if Int.random(in: 0...2) == 0 {
                    showBubble(pet == .korsan ? "İz sürüyorum... 👃" : "Burada güzel koku var! 👃", duration: 2.6)
                }
            } else {
                behavior = pet == .yavru ? .pounce : .stalk
                pickTarget(in: size)
                if behavior == .pounce { jumpVel = 245 }
                stateTimer = Double.random(in: 1.8...3.0)
            }
        } else if r < 66 {
            behavior = pet.isDog ? .play : .groom
            stateTimer = 2.6
            if behavior == .play { jumpVel = 220 }
        } else if r < 76 {
            behavior = .stretch
            stateTimer = 2.4
            if Int.random(in: 0...2) == 0 {
                showBubble(pet.isDog ? "Esneyip açıldım! ✨" : "Mırrr... Güzel gerindim ✨", duration: 2.4)
            }
        } else if r < 84 {
            sendPet(to: .food, in: size)
        } else if r < 92 {
            sendPet(to: .water, in: size)
        } else {
            sendPet(to: .bed, in: size)
        }
    }
}

// MARK: - Madde 12 & 13: Asistan Soru-Cevap & Hızlı Rapor Ekranı
struct PetChatMessage: Identifiable {
    let id = UUID()
    let isUser: Bool
    let text: String
}

struct PetAssistantChatSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var inputText: String = ""
    @State private var messages: [PetChatMessage] = []

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                HStack(spacing: 12) {
                    if let img = UIImage(named: store.selectedPet.assetName) {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 54, height: 54)
                            .background(store.theme.soft)
                            .clipShape(Circle())
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(store.selectedPet.name) — Vardiya Asistanı")
                            .font(.headline.bold())
                            .foregroundColor(store.theme.heading)
                        Text(store.selectedPet.subtitle)
                            .font(.caption)
                            .foregroundColor(store.theme.muted)
                    }
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.top, 8)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        quickChip("Günlük", query: "Bugün vardiyam ne?")
                        quickChip("Haftalık", query: "Bu hafta çalışma günlerim")
                        quickChip("Aylık", query: "Bu ay kaç gün çalışıyorum?")
                        quickChip("Yarın", query: "Yarın vardiyam ne?")
                        quickChip("İzinler", query: "Bu ay kaç izin günüm var?")
                        quickChip("İcapçı", query: "İcapçı hekim kim?")
                        quickChip("Güncelle", query: "E-tabloyu güncelle")
                    }
                    .padding(.horizontal, 14)
                }

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(messages) { msg in
                            HStack {
                                if msg.isUser { Spacer(minLength: 36) }
                                Text(msg.text)
                                    .font(.subheadline)
                                    .padding(11)
                                    .background(msg.isUser ? store.theme.accent : store.theme.card)
                                    .foregroundColor(msg.isUser ? .white : store.theme.text)
                                    .cornerRadius(14)
                                if !msg.isUser { Spacer(minLength: 36) }
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                }

                HStack(spacing: 8) {
                    TextField("Asistana soru sor...", text: $inputText)
                        .font(.subheadline)
                        .padding(11)
                        .background(store.theme.card)
                        .cornerRadius(12)
                        .onSubmit { sendCurrent() }

                    Button {
                        sendCurrent()
                    } label: {
                        Image(systemName: "paperplane.fill")
                            .font(.subheadline.bold())
                            .padding(12)
                            .background(store.theme.accent)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 12)
            }
            .background(PetWallpaperBackground(theme: store.theme))
            .navigationTitle("Asistan Soru-Cevap")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") { dismiss() }
                        .foregroundColor(store.theme.accent)
                }
            }
            .onAppear {
                if messages.isEmpty {
                    messages.append(PetChatMessage(
                        isUser: false,
                        text: "Merhaba \(store.selectedUser)! Ben \(store.selectedPet.name). Günlük, haftalık veya aylık çalışma günlerini hemen çıkarabilirim. Aşağıdaki tuşlara bas veya sor!"
                    ))
                }
            }
        }
    }

    private func quickChip(_ title: String, query: String) -> some View {
        Button {
            ask(query)
        } label: {
            Text(title)
                .font(.caption.bold())
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(store.theme.accent.opacity(0.16))
                .foregroundColor(store.theme.heading)
                .cornerRadius(10)
        }
    }

    private func sendCurrent() {
        let q = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        inputText = ""
        ask(q)
    }

    private func ask(_ query: String) {
        messages.append(PetChatMessage(isUser: true, text: query))
        let ans = store.answerPetQuestion(query)
        messages.append(PetChatMessage(isUser: false, text: ans))
    }
}
