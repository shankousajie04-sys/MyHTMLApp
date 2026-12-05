import SwiftUI
import Combine

// ============================================================================
// MARK: - 1. 制限パンダ ルートエントリーポイント
// ============================================================================

@main
struct SeigenPandaApp: App {
    @StateObject private var pandaStore = SeigenPandaStore()

    var body: some Scene {
        WindowGroup {
            SeigenPandaRootView()
                .environmentObject(pandaStore)
        }
    }
}

// ============================================================================
// MARK: - 2. データモデル & 制限状態管理 (SeigenPandaStore)
// ============================================================================

/// 制限対象となるアプリを表すモデル
struct RestrictedTargetApp: Identifiable, Equatable, Hashable, Codable {
    let id: UUID
    let name: String
    let category: String
    let iconName: String
    let badgeText: String
    let accentRed: Double
    let accentGreen: Double
    let accentBlue: Double

    var accentColor: Color {
        Color(red: accentRed, green: accentGreen, blue: accentBlue)
    }

    init(
        id: UUID = UUID(),
        name: String,
        category: String,
        iconName: String,
        badgeText: String,
        accentRed: Double,
        accentGreen: Double,
        accentBlue: Double
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.iconName = iconName
        self.badgeText = badgeText
        self.accentRed = accentRed
        self.accentGreen = accentGreen
        self.accentBlue = accentBlue
    }

    static let sampleApps: [RestrictedTargetApp] = [
        RestrictedTargetApp(
            name: "TikTok",
            category: "ショート動画・無限スクロール",
            iconName: "play.rectangle.fill",
            badgeText: "時間泥棒Lv.MAX",
            accentRed: 0.96,
            accentGreen: 0.16,
            accentBlue: 0.38
        ),
        RestrictedTargetApp(
            name: "YouTube",
            category: "動画・関連動画沼",
            iconName: "play.tv.fill",
            badgeText: "気づいたら深夜",
            accentRed: 0.95,
            accentGreen: 0.15,
            accentBlue: 0.15
        ),
        RestrictedTargetApp(
            name: "X (旧Twitter)",
            category: "タイムライン・トレンド",
            iconName: "bubble.left.and.bubble.right.fill",
            badgeText: "リロード中毒",
            accentRed: 0.14,
            accentGreen: 0.16,
            accentBlue: 0.22
        ),
        RestrictedTargetApp(
            name: "Instagram",
            category: "リール・ストーリー",
            iconName: "camera.aperture",
            badgeText: "スクロール止まらん",
            accentRed: 0.80,
            accentGreen: 0.22,
            accentBlue: 0.58
        ),
        RestrictedTargetApp(
            name: "ゲームアプリ",
            category: "対戦・ランクマッチ",
            iconName: "gamecontroller.fill",
            badgeText: "あと1戦だけ",
            accentRed: 0.35,
            accentGreen: 0.30,
            accentBlue: 0.92
        ),
        RestrictedTargetApp(
            name: "マンガアプリ",
            category: "一気読み・課金誘惑",
            iconName: "book.closed.fill",
            badgeText: "全話無料トラップ",
            accentRed: 0.98,
            accentGreen: 0.52,
            accentBlue: 0.08
        )
    ]
}

/// 制限パンダの表情・ポーズ状態
enum PandaExpressionMood: Equatable {
    case cheering     // 選択画面：ワクワク＆煽り気味
    case menacing     // 警告画面：本気モード・ニヤリ
    case smugSitting  // ブロック画面：ニヤニヤ笑いながら「10分だけ待とうぜwww」の上に座る
}

/// 画面遷移ルート
enum SeigenRoute: Equatable {
    case selection              // 制限対象アプリ複数選択画面
    case activeHub              // 制限中ハブ画面（アプリをタップして起動テスト）
    case blocked(RestrictedTargetApp) // 制限中アプリを開こうとしたときのブロック画面
}

/// 制限パンダ全体の状態とタイマーを管理するストア
final class SeigenPandaStore: ObservableObject {
    @Published var availableApps: [RestrictedTargetApp] = RestrictedTargetApp.sampleApps
    @Published var selectedAppIDs: Set<UUID> = []
    @Published var lockedApps: [RestrictedTargetApp] = []
    @Published var lockStartedAt: Date? = nil
    @Published var lockDuration: TimeInterval = 600 // 10分 = 600秒
    @Published var route: SeigenRoute = .selection
    @Published var showFinalWarningSheet: Bool = false
    @Published var now: Date = Date()

    private var clockCancellable: AnyCancellable?

    init() {
        startClock()
    }

    private func startClock() {
        clockCancellable = Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] currentDate in
                Task { @MainActor in
                    self?.now = currentDate
                }
            }
    }

    var selectedApps: [RestrictedTargetApp] {
        availableApps.filter { selectedAppIDs.contains($0.id) }
    }

    var isLockActive: Bool {
        guard let startedAt = lockStartedAt else { return false }
        return startedAt.addingTimeInterval(lockDuration).timeIntervalSince(now) > 0
    }

    var remainingSeconds: Int {
        guard let startedAt = lockStartedAt else { return 0 }
        let diff = Int(startedAt.addingTimeInterval(lockDuration).timeIntervalSince(now))
        return max(0, diff)
    }

    var formattedCountdown: String {
        let total = remainingSeconds
        let mins = total / 60
        let secs = total % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    func toggleAppSelection(_ id: UUID) {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.68)) {
            if selectedAppIDs.contains(id) {
                selectedAppIDs.remove(id)
            } else {
                selectedAppIDs.insert(id)
            }
        }
    }

    func clearSelection() {
        withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
            selectedAppIDs.removeAll()
        }
    }

    func openFinalWarning() {
        guard !selectedAppIDs.isEmpty else { return }
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        showFinalWarningSheet = true
    }

    func cancelFinalWarning() {
        showFinalWarningSheet = false
    }

    /// 「この操作は元に戻せません。」を確認したうえで制限を開始する
    func confirmPermanentLock() {
        guard !selectedAppIDs.isEmpty else { return }
        let targets = selectedApps
        showFinalWarningSheet = false

        let notifier = UINotificationFeedbackGenerator()
        notifier.notificationOccurred(.warning)

        withAnimation(.spring(response: 0.4, dampingFraction: 0.76)) {
            lockedApps = targets
            lockStartedAt = Date()
            lockDuration = 600
            route = .activeHub
        }
    }

    /// 制限中のアプリを起動しようとしたときのブロック画面へ遷移
    func attemptLaunchApp(_ app: RestrictedTargetApp) {
        let generator = UIImpactFeedbackGenerator(style: .rigid)
        generator.impactOccurred()
        withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
            route = .blocked(app)
        }
    }

    func returnToActiveHub() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            route = .activeHub
        }
    }

    /// 検証・デモ用のリセット処理（本番仕様では制限中に解除不可）
    func resetDemoState() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            lockStartedAt = nil
            lockedApps.removeAll()
            selectedAppIDs.removeAll()
            route = .selection
        }
    }
}

// ============================================================================
// MARK: - 3. デュオリンゴ風カラー＆3D押し込みボタン
// ============================================================================

enum PandaTheme {
    static let canvasTop = Color(red: 0.97, green: 0.99, blue: 0.96)
    static let canvasBottom = Color(red: 0.92, green: 0.97, blue: 0.91)
    static let cardSurface = Color.white
    static let cardBorder = Color(red: 0.86, green: 0.90, blue: 0.85)
    static let cardShadow = Color(red: 0.76, green: 0.81, blue: 0.75)

    static let duoGreen = Color(red: 0.35, green: 0.80, blue: 0.01)
    static let duoGreenDark = Color(red: 0.24, green: 0.58, blue: 0.00)

    static let duoRed = Color(red: 1.00, green: 0.29, blue: 0.29)
    static let duoRedDark = Color(red: 0.76, green: 0.14, blue: 0.17)

    static let duoYellow = Color(red: 1.00, green: 0.78, blue: 0.00)
    static let duoYellowDark = Color(red: 0.80, green: 0.54, blue: 0.00)

    static let duoBlue = Color(red: 0.11, green: 0.69, blue: 0.98)
    static let duoBlueDark = Color(red: 0.06, green: 0.48, blue: 0.75)

    static let inkPrimary = Color(red: 0.15, green: 0.17, blue: 0.20)
    static let inkSecondary = Color(red: 0.45, green: 0.49, blue: 0.54)
}

/// デュオリンゴ風の分厚い3D押し込みボタン
struct Duo3DButton: View {
    let title: String
    let subtitle: String?
    let systemImage: String?
    let faceColor: Color
    let shadowColor: Color
    let textColor: Color
    let isDisabled: Bool
    let height: CGFloat
    let action: () -> Void

    private let depth: CGFloat = 6

    init(
        title: String,
        subtitle: String? = nil,
        systemImage: String? = nil,
        faceColor: Color = PandaTheme.duoGreen,
        shadowColor: Color = PandaTheme.duoGreenDark,
        textColor: Color = .white,
        isDisabled: Bool = false,
        height: CGFloat = 58,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.faceColor = faceColor
        self.shadowColor = shadowColor
        self.textColor = textColor
        self.isDisabled = isDisabled
        self.height = height
        self.action = action
    }

    var body: some View {
        Button {
            guard !isDisabled else { return }
            let generator = UIImpactFeedbackGenerator(style: .medium)
            generator.impactOccurred()
            action()
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(isDisabled ? Color.gray.opacity(0.6) : shadowColor)
                    .frame(height: height)
                    .offset(y: depth)

                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(isDisabled ? Color.gray.opacity(0.42) : faceColor)
                    .frame(height: height)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(Color.white.opacity(0.28), lineWidth: 2)
                            .padding(1)
                    )
                    .overlay(
                        HStack(spacing: 10) {
                            if let systemImage {
                                Image(systemName: systemImage)
                                    .font(.system(size: 20, weight: .black))
                            }
                            VStack(spacing: 1) {
                                Text(title)
                                    .font(.system(size: 18, weight: .black, design: .rounded))
                                if let subtitle {
                                    Text(subtitle)
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .opacity(0.92)
                                }
                            }
                        }
                        .foregroundColor(isDisabled ? Color.white.opacity(0.8) : textColor)
                        .padding(.horizontal, 16)
                    )
            }
            .padding(.bottom, depth)
        }
        .buttonStyle(Duo3DPressStyle(depth: depth, isDisabled: isDisabled))
        .disabled(isDisabled)
    }
}

private struct Duo3DPressStyle: ButtonStyle {
    let depth: CGFloat
    let isDisabled: Bool

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed && !isDisabled
        return configuration.label
            .offset(y: pressed ? depth - 1 : 0)
            .scaleEffect(pressed ? 0.99 : 1.0)
            .animation(.spring(response: 0.16, dampingFraction: 0.65), value: pressed)
    }
}

// ============================================================================
// MARK: - 4. 制限パンダ キャラクタービュー＆アニメーション
// ============================================================================

struct SeigenPandaCharacterView: View {
    let mood: PandaExpressionMood
    var size: CGFloat = 156

    @State private var breathe = false
    @State private var blinkOrWink = false
    @State private var earTwitch = false
    @State private var bounce = false

    var body: some View {
        ZStack {
            // 接地影
            Ellipse()
                .fill(Color.black.opacity(mood == .smugSitting ? 0.24 : 0.12))
                .frame(width: size * 0.72, height: size * 0.15)
                .scaleEffect(breathe ? 0.94 : 1.04)
                .offset(y: size * 0.44)

            // パンダ全身
            ZStack {
                pandaEar(isLeft: true)
                    .rotationEffect(.degrees(earTwitch ? -16 : -6), anchor: .bottomTrailing)
                    .offset(x: -size * 0.30, y: -size * 0.26)

                pandaEar(isLeft: false)
                    .rotationEffect(.degrees(earTwitch ? 14 : 6), anchor: .bottomLeading)
                    .offset(x: size * 0.30, y: -size * 0.26)

                pandaTorso
                pandaArm(isLeft: true)
                pandaArm(isLeft: false)
                pandaFeet
                pandaHead
                    .offset(y: -size * 0.16)
            }
            .scaleEffect(
                x: breathe ? 1.03 : 0.98,
                y: breathe ? 0.97 : 1.03,
                anchor: .bottom
            )
            .offset(y: bounce ? -4 : 2)
        }
        .frame(width: size, height: size)
        .onAppear {
            startLoops()
        }
    }

    private func startLoops() {
        withAnimation(.easeInOut(duration: 1.35).repeatForever(autoreverses: true)) {
            breathe = true
        }
        withAnimation(.easeInOut(duration: mood == .smugSitting ? 0.72 : 1.1).repeatForever(autoreverses: true)) {
            bounce = true
        }
        Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 2_300_000_000)
                guard !Task.isCancelled else { break }
                withAnimation(.easeInOut(duration: 0.12)) {
                    blinkOrWink = true
                }
                try? await Task.sleep(nanoseconds: 240_000_000)
                guard !Task.isCancelled else { break }
                withAnimation(.easeInOut(duration: 0.12)) {
                    blinkOrWink = false
                }
                try? await Task.sleep(nanoseconds: 1_350_000_000)
                guard !Task.isCancelled else { break }
                withAnimation(.easeInOut(duration: 0.14)) {
                    earTwitch = true
                }
                try? await Task.sleep(nanoseconds: 220_000_000)
                guard !Task.isCancelled else { break }
                withAnimation(.easeInOut(duration: 0.14)) {
                    earTwitch = false
                }
            }
        }
    }

    private func pandaEar(isLeft: Bool) -> some View {
        let highlightOffsetX: CGFloat = isLeft ? -size * 0.03 : size * 0.03
        let highlightOffsetY: CGFloat = -size * 0.03
        let earSize = size * 0.25
        let earHeight = size * 0.27
        let dotSize = size * 0.12

        return Ellipse()
            .fill(PandaTheme.inkPrimary)
            .frame(width: earSize, height: earHeight)
            .overlay(
                Ellipse()
                    .fill(Color.white.opacity(0.14))
                    .frame(width: dotSize, height: dotSize)
                    .offset(x: highlightOffsetX, y: highlightOffsetY)
            )
    }

    private var pandaTorso: some View {
        ZStack {
            Capsule()
                .fill(Color.white)
                .frame(width: size * 0.56, height: size * 0.52)
                .overlay(
                    Capsule()
                        .stroke(PandaTheme.inkPrimary, lineWidth: max(2.5, size * 0.022))
                )
                .offset(y: size * 0.14)

            Path { path in
                let w = size * 0.56
                let h = size * 0.22
                path.move(to: CGPoint(x: -w * 0.48, y: 0))
                path.addQuadCurve(to: CGPoint(x: 0, y: h * 0.65), control: CGPoint(x: -w * 0.24, y: h * 0.45))
                path.addQuadCurve(to: CGPoint(x: w * 0.48, y: 0), control: CGPoint(x: w * 0.24, y: h * 0.45))
                path.addLine(to: CGPoint(x: w * 0.44, y: h * 0.85))
                path.addQuadCurve(to: CGPoint(x: 0, y: h * 1.15), control: CGPoint(x: w * 0.22, y: h * 1.05))
                path.addQuadCurve(to: CGPoint(x: -w * 0.44, y: h * 0.85), control: CGPoint(x: -w * 0.22, y: h * 1.05))
                path.closeSubpath()
            }
            .fill(PandaTheme.inkPrimary)
            .frame(width: size * 0.56, height: size * 0.22)
            .offset(y: size * 0.03)
        }
    }

    private func pandaArm(isLeft: Bool) -> some View {
        let angle: Double = {
            switch mood {
            case .cheering: return isLeft ? -38 : 38
            case .menacing: return isLeft ? -18 : 24
            case .smugSitting: return isLeft ? -24 : 26
            }
        }()

        return Capsule()
            .fill(PandaTheme.inkPrimary)
            .frame(width: size * 0.17, height: size * 0.34)
            .offset(y: size * 0.06)
            .rotationEffect(.degrees(angle + (breathe ? (isLeft ? -4 : 4) : 0)), anchor: .top)
            .offset(x: isLeft ? -size * 0.29 : size * 0.29, y: -size * 0.02)
    }

    private var pandaFeet: some View {
        HStack(spacing: size * 0.14) {
            ForEach(0..<2, id: \.self) { idx in
                Ellipse()
                    .fill(PandaTheme.inkPrimary)
                    .frame(width: size * 0.20, height: size * 0.14)
                    .rotationEffect(.degrees(idx == 0 ? -12 : 12))
            }
        }
        .offset(y: mood == .smugSitting ? size * 0.36 : size * 0.35)
    }

    private var pandaHead: some View {
        ZStack {
            Ellipse()
                .fill(Color.white)
                .frame(width: size * 0.66, height: size * 0.56)
                .overlay(
                    Ellipse()
                        .stroke(PandaTheme.inkPrimary, lineWidth: max(2.8, size * 0.024))
                )

            HStack(spacing: size * 0.13) {
                Ellipse()
                    .fill(PandaTheme.inkPrimary)
                    .frame(width: size * 0.18, height: size * 0.22)
                    .rotationEffect(.degrees(-18))
                Ellipse()
                    .fill(PandaTheme.inkPrimary)
                    .frame(width: size * 0.18, height: size * 0.22)
                    .rotationEffect(.degrees(18))
            }
            .offset(y: -size * 0.02)

            HStack(spacing: size * 0.17) {
                pandaEye(isLeft: true)
                pandaEye(isLeft: false)
            }
            .offset(y: -size * 0.02)

            HStack(spacing: size * 0.32) {
                Circle()
                    .fill(Color(red: 1.0, green: 0.45, blue: 0.55).opacity(0.55))
                    .frame(width: size * 0.085, height: size * 0.085)
                Circle()
                    .fill(Color(red: 1.0, green: 0.45, blue: 0.55).opacity(0.55))
                    .frame(width: size * 0.085, height: size * 0.085)
            }
            .offset(y: size * 0.065)

            Ellipse()
                .fill(PandaTheme.inkPrimary)
                .frame(width: size * 0.085, height: size * 0.058)
                .offset(y: size * 0.04)

            smugMouth
                .offset(y: size * 0.125)
        }
    }

    private func pandaEye(isLeft: Bool) -> some View {
        ZStack {
            if blinkOrWink {
                Capsule()
                    .fill(Color.white)
                    .frame(width: size * 0.08, height: size * 0.022)
            } else if mood == .smugSitting && !isLeft {
                Path { path in
                    path.move(to: CGPoint(x: 0, y: size * 0.04))
                    path.addQuadCurve(
                        to: CGPoint(x: size * 0.08, y: size * 0.04),
                        control: CGPoint(x: size * 0.04, y: -size * 0.02)
                    )
                }
                .stroke(Color.white, style: StrokeStyle(lineWidth: size * 0.026, lineCap: .round))
                .frame(width: size * 0.08, height: size * 0.05)
            } else {
                Circle()
                    .fill(Color.white)
                    .frame(width: size * 0.075, height: size * 0.075)
                Circle()
                    .fill(Color.white)
                    .frame(width: size * 0.032, height: size * 0.032)
                    .offset(x: size * 0.015, y: -size * 0.015)
            }
        }
    }

    private var smugMouth: some View {
        switch mood {
        case .smugSitting, .menacing:
            Path { path in
                path.move(to: CGPoint(x: -size * 0.09, y: -size * 0.01))
                path.addQuadCurve(
                    to: CGPoint(x: size * 0.10, y: -size * 0.03),
                    control: CGPoint(x: size * 0.01, y: size * 0.055)
                )
            }
            .stroke(PandaTheme.inkPrimary, style: StrokeStyle(lineWidth: max(2.4, size * 0.02), lineCap: .round))
            .frame(width: size * 0.2, height: size * 0.07)

        case .cheering:
            Path { path in
                path.move(to: CGPoint(x: -size * 0.075, y: -size * 0.01))
                path.addQuadCurve(
                    to: CGPoint(x: size * 0.075, y: -size * 0.01),
                    control: CGPoint(x: 0, y: size * 0.045)
                )
            }
            .stroke(PandaTheme.inkPrimary, style: StrokeStyle(lineWidth: max(2.4, size * 0.02), lineCap: .round))
            .frame(width: size * 0.16, height: size * 0.06)
        }
    }
}

// ============================================================================
// MARK: - 5. ルート画面＆各画面ビュー
// ============================================================================

struct SeigenPandaRootView: View {
    @EnvironmentObject var store: SeigenPandaStore

    var body: some View {
        let baseView = ZStack {
            LinearGradient(
                colors: [PandaTheme.canvasTop, PandaTheme.canvasBottom],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            switch store.route {
            case .selection:
                PandaAppSelectionView()
                    .transition(.asymmetric(
                        insertion: .move(edge: .leading).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))

            case .activeHub:
                PandaActiveHubView()
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .trailing).combined(with: .opacity)
                    ))

            case .blocked(let app):
                PandaBlockedScreenView(targetApp: app)
                    .transition(.scale(scale: 0.96).combined(with: .opacity))
            }
        }

        if #available(iOS 16.0, *) {
            return baseView.sheet(isPresented: $store.showFinalWarningSheet) {
                PandaFinalWarningSheet()
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        } else {
            return baseView.sheet(isPresented: $store.showFinalWarningSheet) {
                PandaFinalWarningSheet()
            }
        }
    }
}

/// 3. 制限中ハブ画面（制限対象アプリをタップして起動テストができる画面）
struct PandaActiveHubView: View {
    @EnvironmentObject var store: SeigenPandaStore

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(PandaTheme.duoRed)
                                .frame(width: 10, height: 10)
                            Text("制限発動中・解除不可")
                                .font(.system(size: 13, weight: .black, design: .rounded))
                                .foregroundColor(PandaTheme.duoRed)
                        }
                        Text("残り \(store.formattedCountdown)")
                            .font(.system(size: 28, weight: .black, design: .monospaced))
                            .foregroundColor(PandaTheme.inkPrimary)
                    }

                    Spacer()

                    SeigenPandaCharacterView(mood: .smugSitting, size: 84)
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(PandaTheme.cardSurface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .stroke(PandaTheme.cardBorder, lineWidth: 2)
                        )
                        .shadow(color: PandaTheme.cardShadow.opacity(0.6), radius: 0, x: 0, y: 4)
                )

                HStack(spacing: 10) {
                    Image(systemName: "hand.tap.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(PandaTheme.duoBlue)
                    Text("下の制限中アプリをタップすると、実際に開こうとしたときのブロック画面を体験できます！")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(PandaTheme.inkPrimary)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(PandaTheme.duoBlue.opacity(0.12))
                )

                VStack(spacing: 12) {
                    ForEach(store.lockedApps) { app in
                        Button {
                            store.attemptLaunchApp(app)
                        } label: {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(app.accentColor.opacity(0.16))
                                        .frame(width: 52, height: 52)
                                    Image(systemName: app.iconName)
                                        .font(.system(size: 24, weight: .bold))
                                        .foregroundColor(app.accentColor)
                                }

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(app.name)
                                        .font(.system(size: 17, weight: .black, design: .rounded))
                                        .foregroundColor(PandaTheme.inkPrimary)
                                    Text("タップしてアプリを開く")
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                        .foregroundColor(PandaTheme.inkSecondary)
                                }

                                Spacer()

                                HStack(spacing: 5) {
                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 12, weight: .black))
                                    Text("制限中")
                                        .font(.system(size: 12, weight: .black, design: .rounded))
                                }
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(PandaTheme.duoRed))
                            }
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(PandaTheme.cardSurface)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                                            .stroke(PandaTheme.cardBorder, lineWidth: 2)
                                    )
                                    .shadow(color: PandaTheme.cardShadow.opacity(0.55), radius: 0, x: 0, y: 4)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                Button {
                    store.resetDemoState()
                } label: {
                    Text("【検証用】制限を終了して選択画面に戻る")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(PandaTheme.inkSecondary)
                        .underline()
                        .padding(.top, 8)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
    }
}

/// 4. 制限中アプリを開こうとしたときのブロック画面
/// 制限パンダがニヤニヤ笑いながら「10分だけ待とうぜwww」の文字の上に座る
struct PandaBlockedScreenView: View {
    let targetApp: RestrictedTargetApp
    @EnvironmentObject var store: SeigenPandaStore

    @State private var pandaSeated = false
    @State private var textCompressed = false
    @State private var wiggleX: CGFloat = 0

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.11, green: 0.13, blue: 0.22),
                    Color(red: 0.18, green: 0.14, blue: 0.30)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 14) {
                HStack(spacing: 8) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 13, weight: .black))
                    Text("\(targetApp.name) を開こうとしたな？")
                        .font(.system(size: 14, weight: .black, design: .rounded))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(PandaTheme.duoRed)
                        .shadow(color: PandaTheme.duoRedDark, radius: 0, x: 0, y: 4)
                )
                .padding(.top, 12)

                Spacer(minLength: 6)

                // 制限パンダが「10分だけ待とうぜwww」の上にドスンと座る合成エリア
                ZStack(alignment: .bottom) {
                    Text("10分だけ待とうぜwww")
                        .font(.system(size: 27, weight: .black, design: .rounded))
                        .foregroundColor(PandaTheme.inkPrimary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(PandaTheme.duoYellow)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                                        .stroke(PandaTheme.inkPrimary, lineWidth: 3)
                                )
                                .shadow(color: PandaTheme.duoYellowDark, radius: 0, x: 0, y: 6)
                        )
                        .scaleEffect(
                            x: textCompressed ? 1.04 : 1.0,
                            y: textCompressed ? 0.88 : 1.0,
                            anchor: .top
                        )
                        .offset(y: 44)
                        .zIndex(1)

                    VStack(spacing: 0) {
                        Text("ニヤニヤ…まだダメだよ〜ん♪")
                            .font(.system(size: 13, weight: .black, design: .rounded))
                            .foregroundColor(PandaTheme.inkPrimary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(
                                Capsule()
                                    .fill(Color.white)
                                    .shadow(color: Color.black.opacity(0.25), radius: 6, x: 0, y: 3)
                            )
                            .offset(y: 8)

                        SeigenPandaCharacterView(mood: .smugSitting, size: 176)
                    }
                    .offset(y: pandaSeated ? -18 : -130)
                    .opacity(pandaSeated ? 1 : 0)
                    .zIndex(2)
                }
                .padding(.bottom, 54)
                .offset(x: wiggleX)

                Spacer(minLength: 10)

                VStack(spacing: 8) {
                    Text("制限解除まで（元には戻せないよ！）")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(.white.opacity(0.75))

                    Text(store.formattedCountdown)
                        .font(.system(size: 36, weight: .black, design: .monospaced))
                        .foregroundColor(PandaTheme.duoYellow)

                    Text("この操作は元に戻せません。素直に10分待とうぜ！")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .padding(.horizontal, 16)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Color.white.opacity(0.10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .stroke(Color.white.opacity(0.18), lineWidth: 1.5)
                        )
                )
                .padding(.horizontal, 20)

                Duo3DButton(
                    title: "ほかのアプリも試す・戻る",
                    systemImage: "arrow.uturn.left.circle.fill",
                    faceColor: PandaTheme.duoBlue,
                    shadowColor: PandaTheme.duoBlueDark,
                    action: {
                        store.returnToActiveHub()
                    }
                )
                .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        .onAppear {
            withAnimation(.spring(response: 0.48, dampingFraction: 0.58)) {
            pandaSeated = true
        }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 240_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.25, dampingFraction: 0.45)) {
                textCompressed = true
            }
            withAnimation(.interpolatingSpring(stiffness: 650, damping: 14)) {
                wiggleX = 7
            }
            try? await Task.sleep(nanoseconds: 140_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                wiggleX = 0
                textCompressed = false
            }
        }
    }

    private func startLoops() {
        withAnimation(.easeInOut(duration: 1.35).repeatForever(autoreverses: true)) {
            breathe = true
        }
        withAnimation(.easeInOut(duration: mood == .smugSitting ? 0.72 : 1.1).repeatForever(autoreverses: true)) {
            bounce = true
        }
        Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 2_300_000_000)
                guard !Task.isCancelled else { break }
                withAnimation(.easeInOut(duration: 0.12)) {
                    blinkOrWink = true
                }
                try? await Task.sleep(nanoseconds: 240_000_000)
                guard !Task.isCancelled else { break }
                withAnimation(.easeInOut(duration: 0.12)) {
                    blinkOrWink = false
                }
                try? await Task.sleep(nanoseconds: 1_350_000_000)
                guard !Task.isCancelled else { break }
                withAnimation(.easeInOut(duration: 0.14)) {
                    earTwitch = true
                }
                try? await Task.sleep(nanoseconds: 220_000_000)
                guard !Task.isCancelled else { break }
                withAnimation(.easeInOut(duration: 0.14)) {
                    earTwitch = false
                }
            }
        }
    }
}

// ============================================================================
// MARK: - 5. ルート画面＆各画面ビュー
// ============================================================================

struct SeigenPandaRootView: View {
    @EnvironmentObject var store: SeigenPandaStore

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [PandaTheme.canvasTop, PandaTheme.canvasBottom],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            switch store.route {
            case .selection:
                PandaAppSelectionView()
                    .transition(.asymmetric(
                        insertion: .move(edge: .leading).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))

            case .activeHub:
                PandaActiveHubView()
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .trailing).combined(with: .opacity)
                    ))

            case .blocked(let app):
                PandaBlockedScreenView(targetApp: app)
                    .transition(.scale(scale: 0.96).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $store.showFinalWarningSheet) {
            if #available(iOS 16.0, *) {
                PandaFinalWarningSheet()
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            } else {
                PandaFinalWarningSheet()
            }
        }
    }
}

/// 3. 制限中ハブ画面（制限対象アプリをタップして起動テストができる画面）
                        .buttonStyle(.plain)
                    }
                }

                VStack(spacing: 12) {
                    ForEach(store.availableApps) { app in
                        let isSelected = store.selectedAppIDs.contains(app.id)

                        Button {
                            store.toggleAppSelection(app.id)
                        } label: {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(app.accentColor.opacity(0.16))
                                        .frame(width: 50, height: 50)
                                    Image(systemName: app.iconName)
                                        .font(.system(size: 22, weight: .bold))
                                        .foregroundColor(app.accentColor)
                                }

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(app.name)
                                        .font(.system(size: 16, weight: .black, design: .rounded))
                                        .foregroundColor(PandaTheme.inkPrimary)
                                    Text("\(app.category) • \(app.badgeText)")
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundColor(PandaTheme.inkSecondary)
                                        .lineLimit(1)
                                }

                                Spacer()

                                ZStack {
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(isSelected ? PandaTheme.duoGreen : Color.gray.opacity(0.15))
                                        .frame(width: 28, height: 28)
                                    if isSelected {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 14, weight: .black))
                                            .foregroundColor(.white)
                                    }
                                }
                            }
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(PandaTheme.cardSurface)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                                            .stroke(isSelected ? PandaTheme.duoGreen : PandaTheme.cardBorder, lineWidth: isSelected ? 2.5 : 2)
                                    )
                                    .shadow(color: PandaTheme.cardShadow.opacity(0.55), radius: 0, x: 0, y: 4)
                            )
                            .scaleEffect(isSelected ? 1.01 : 1.0)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Duo3DButton(
                    title: "制限をする",
                    subtitle: store.selectedAppIDs.isEmpty ? "1つ以上アプリを選択してください" : "\(store.selectedAppIDs.count)個のアプリを10分間ロック",
                    systemImage: "lock.shield.fill",
                    faceColor: PandaTheme.duoGreen,
                    shadowColor: PandaTheme.duoGreenDark,
                    isDisabled: store.selectedAppIDs.isEmpty,
                    action: {
                        store.openFinalWarning()
                    }
                )
                .padding(.top, 6)
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 28)
        }
    }
}

struct PandaFinalWarningSheet: View {
    @EnvironmentObject var store: SeigenPandaStore

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 1.0, green: 0.96, blue: 0.96),
                    Color(red: 1.0, green: 0.91, blue: 0.91)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 16) {
                SeigenPandaCharacterView(mood: .menacing, size: 112)

                Text("この操作は元に戻せません。")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundColor(PandaTheme.duoRed)
                    .multilineTextAlignment(.center)

                Text("一度「本当に制限する」を押すと、10分間は制限を解除できません。選択した \(store.selectedApps.count) 個のアプリを開こうとすると「10分だけ待とうぜwww」になるよ！")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(PandaTheme.inkPrimary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(store.selectedApps) { app in
                            HStack(spacing: 6) {
                                Image(systemName: app.iconName)
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(app.accentColor)
                                Text(app.name)
                                    .font(.system(size: 12, weight: .black, design: .rounded))
                                    .foregroundColor(PandaTheme.inkPrimary)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(Color.white))
                        }
                    }
                    .padding(.horizontal, 4)
                }

                Spacer(minLength: 4)

                Duo3DButton(
                    title: "本当に制限する",
                    subtitle: "この操作は元に戻せません。",
                    systemImage: "exclamationmark.triangle.fill",
                    faceColor: PandaTheme.duoRed,
                    shadowColor: PandaTheme.duoRedDark,
                    action: {
                        store.confirmPermanentLock()
                    }
                )

                Duo3DButton(
                    title: "やめておく",
                    faceColor: Color.white,
                    shadowColor: PandaTheme.cardShadow,
                    textColor: PandaTheme.inkPrimary,
                    height: 50,
                    action: {
                        store.cancelFinalWarning()
                    }
                )
            }
            .padding(20)
        }
    }
}