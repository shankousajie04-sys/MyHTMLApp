import SwiftUI
import Combine

// ============================================================================
// MARK: - 1. 筋トレパンダ ルートエントリーポイント
// ============================================================================

@main
struct KintorePandaApp: App {
    @StateObject private var gymStore = KintorePandaStore()

    var body: some Scene {
        WindowGroup {
            KintorePandaRootView()
                .environmentObject(gymStore)
        }
    }
}

// ============================================================================
// MARK: - 2. 筋肉進化ステージ＆セリフデータ (KintorePandaStore)
// ============================================================================

enum MuscleStage: Int, CaseIterable, Comparable {
    case skinny = 0     // ガリガリ（スタート時）
    case toning = 1     // ちょい引き締まり
    case buffed = 2     // ムキムキ突入！
    case ultraBeast = 3 // 超ムキムキ・筋肉神

    static func < (lhs: MuscleStage, rhs: MuscleStage) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    static func from(musclePower: Int) -> MuscleStage {
        switch musclePower {
        case ..<6:
            return .skinny
        case 6..<15:
            return .toning
        case 15..<28:
            return .buffed
        default:
            return .ultraBeast
        }
    }

    var title: String {
        switch self {
        case .skinny: return "ガリガリパンダ"
        case .toning: return "引き締めパンダ"
        case .buffed: return "ムキムキパンダ"
        case .ultraBeast: return "超ムキパンダ"
        }
    }

    var badgeText: String {
        switch self {
        case .skinny: return "ヒョロヒョロ期"
        case .toning: return "パンプ始動"
        case .buffed: return "筋トレしろ！モード"
        case .ultraBeast: return "鋼鉄の肉体"
        }
    }

    /// 筋肉の太さ倍率（横幅スケール）
    var bodyWidthScale: CGFloat {
        switch self {
        case .skinny: return 0.72
        case .toning: return 0.96
        case .buffed: return 1.24
        case .ultraBeast: return 1.44
        }
    }

    /// 腕の太さ倍率
    var armThicknessScale: CGFloat {
        switch self {
        case .skinny: return 0.65
        case .toning: return 1.05
        case .buffed: return 1.52
        case .ultraBeast: return 1.85
        }
    }

    /// 脚の太さ倍率
    var legThicknessScale: CGFloat {
        switch self {
        case .skinny: return 0.68
        case .toning: return 1.02
        case .buffed: return 1.42
        case .ultraBeast: return 1.68
        }
    }

    var isMuscular: Bool {
        self >= .buffed
    }
}

struct WorkoutExercise: Identifiable {
    let id = UUID()
    let name: String
    let iconName: String
    let powerGain: Int
    let kcalGain: Int
    let dumbbellWeightKg: Int
    let accentColor: Color
    let shadowColor: Color
    let calloutLine: String

    static let catalog: [WorkoutExercise] = [
        WorkoutExercise(
            name: "ダンベルカール",
            iconName: "dumbbell.fill",
            powerGain: 2,
            kcalGain: 18,
            dumbbellWeightKg: 20,
            accentColor: PandaGymTheme.duoGreen,
            shadowColor: PandaGymTheme.duoGreenDark,
            calloutLine: "うぉぉぉ！効いてるぜ！！"
        ),
        WorkoutExercise(
            name: "ヘビープレス",
            iconName: "figure.strengthtraining.traditional",
            powerGain: 4,
            kcalGain: 35,
            dumbbellWeightKg: 40,
            accentColor: PandaGymTheme.duoBlue,
            shadowColor: PandaGymTheme.duoBlueDark,
            calloutLine: "限界の向こう側へ！！"
        ),
        WorkoutExercise(
            name: "プロテイン注入",
            iconName: "bolt.heart.fill",
            powerGain: 3,
            kcalGain: 12,
            dumbbellWeightKg: 25,
            accentColor: PandaGymTheme.duoOrange,
            shadowColor: PandaGymTheme.duoOrangeDark,
            calloutLine: "筋肉に栄養ブチ込み完了！！"
        )
    ]
}

final class KintorePandaStore: ObservableObject {
    @Published var musclePower: Int = 0
    @Published var totalReps: Int = 0
    @Published var totalKcal: Int = 0
    @Published var currentWeightKg: Int = 10

    @Published var isLiftingNow: Bool = false
    @Published var liftCycleTick: Int = 0
    @Published var speechBubbleText: String = "うぅ…俺、まだガリガリだ…タップしてダンベル持ち上げてくれ！"
    @Published var screamBannerText: String? = nil
    @Published var showMuscleShowcaseSheet: Bool = false
    @Published var showEvoFlash: Bool = false

    private var liftResetTask: Task<Void, Never>?
    private var screamHideTask: Task<Void, Never>?

    var stage: MuscleStage {
        MuscleStage.from(musclePower: musclePower)
    }

    var nextStageThreshold: Int {
        switch stage {
        case .skinny: return 6
        case .toning: return 15
        case .buffed: return 28
        case .ultraBeast: return 45
        }
    }

    var prevStageThreshold: Int {
        switch stage {
        case .skinny: return 0
        case .toning: return 6
        case .buffed: return 15
        case .ultraBeast: return 28
        }
    }

    var stageProgress: Double {
        let span = max(1, nextStageThreshold - prevStageThreshold)
        let current = max(0, musclePower - prevStageThreshold)
        return min(1.0, Double(current) / Double(span))
    }

    private static let skinnyLines = [
        "うぅ…風で吹き飛びそう…タップしてダンベル上げてくれ！",
        "腕が細すぎる…もっとダンベル持ち上げて鍛えたい！",
        "ヨロヨロ…でも気合はある！タップして持ち上げろ！"
    ]

    private static let toningLines = [
        "おっ！ちょっと筋肉が起きてきたぞ！もっと上げろ！",
        "いい感じにパンプしてきた！まだまだいけるぜ！",
        "鏡見てみろ、線が出てきたぞ！タップ続行だ！"
    ]

    private static let muscularScreamLines = [
        "筋トレしろ！！サボってないで今すぐ筋トレしろ！！",
        "筋トレした成果がこれだぞ！！この腕を見ろ！！",
        "筋肉は裏切らない！オマエも限界まで筋トレしろ！！",
        "この大胸筋と上腕二頭筋を見ろ！筋トレした成果がこれだぞ！！",
        "休んでる暇があるなら筋トレしろ！もっと重いの上げろ！！"
    ]

    /// パンダ本体やメインボタンをタップしてダンベルを持ち上げる
    func performDumbbellLift(exercise: WorkoutExercise? = nil) {
        let previousStage = stage

        let gain = exercise?.powerGain ?? (stage.isMuscular ? 2 : 1)
        let kcal = exercise?.kcalGain ?? (stage.isMuscular ? 16 : 10)
        let weight = exercise?.dumbbellWeightKg ?? (10 + musclePower * 2)

        let haptic = UIImpactFeedbackGenerator(style: stage.isMuscular ? .heavy : .medium)
        haptic.impactOccurred()

        musclePower += gain
        totalReps += 1
        totalKcal += kcal
        currentWeightKg = weight
        liftCycleTick += 1

        let newStage = stage
        if newStage > previousStage {
            triggerStageEvolution(to: newStage)
        } else if let customCallout = exercise?.calloutLine, newStage.isMuscular {
            speechBubbleText = "\(customCallout) 筋トレしろ！！"
        } else {
            speechBubbleText = pickSpeechLine(for: newStage)
        }

        withAnimation(.spring(response: 0.22, dampingFraction: 0.55)) {
            isLiftingNow = true
        }

        liftResetTask?.cancel()
        liftResetTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 420_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.68)) {
                isLiftingNow = false
            }
        }
    }

    /// 「筋トレしろ！」の熱い叫びを全力で伝える
    func shoutMuscleWillpower() {
        let haptic = UINotificationFeedbackGenerator()
        haptic.notificationOccurred(.success)

        liftCycleTick += 1
        withAnimation(.spring(response: 0.22, dampingFraction: 0.55)) {
            isLiftingNow = true
        }

        if musclePower < MuscleStage.buffed.rawValue {
            musclePower = MuscleStage.buffed.rawValue
            currentWeightKg = max(currentWeightKg, 30)
            triggerStageEvolution(to: .buffed)
        }

        let shout = Self.muscularScreamLines.randomElement() ?? "筋トレしろ！！"
        speechBubbleText = shout

        withAnimation(.spring(response: 0.32, dampingFraction: 0.62)) {
            screamBannerText = shout
        }

        liftResetTask?.cancel()
        liftResetTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 500_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                isLiftingNow = false
            }
        }

        screamHideTask?.cancel()
        screamHideTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                screamBannerText = nil
            }
        }
    }

    private func triggerStageEvolution(to newStage: MuscleStage) {
        let notifier = UINotificationFeedbackGenerator()
        notifier.notificationOccurred(.success)

        withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
            showEvoFlash = true
        }

        if newStage.isMuscular {
            speechBubbleText = "ムキムキになったぞ！！筋トレした成果がこれだぞ！！さあオマエも筋トレしろ！！"
            screamBannerText = "筋トレしろ！！これが鍛え抜いた筋肉だ！！"
        } else {
            speechBubbleText = "\(newStage.title)に進化したぞ！まだまだ鍛えるぞ！"
        }

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 750_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.3)) {
                showEvoFlash = false
            }
        }
    }

    private func pickSpeechLine(for currentStage: MuscleStage) -> String {
        switch currentStage {
        case .skinny:
            return Self.skinnyLines.randomElement() ?? "うぅ…ダンベル上げてくれ！"
        case .toning:
            return Self.toningLines.randomElement() ?? "いい感じだぞ！"
        case .buffed, .ultraBeast:
            return Self.muscularScreamLines.randomElement() ?? "筋トレしろ！！"
        }
    }

    func resetGym() {
        liftResetTask?.cancel()
        screamHideTask?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
            musclePower = 0
            totalReps = 0
            totalKcal = 0
            currentWeightKg = 10
            isLiftingNow = false
            screamBannerText = nil
            showEvoFlash = false
            speechBubbleText = "うぅ…俺、まだガリガリだ…タップしてダンベル持ち上げてくれ！"
        }
    }
}

// ============================================================================
// MARK: - 3. デュオリンゴ風カラー＆3D押し込みボタン
// ============================================================================

enum PandaGymTheme {
    static let cardSurface = Color.white
    static let cardBorder = Color(red: 0.85, green: 0.90, blue: 0.84)
    static let cardShadow = Color(red: 0.74, green: 0.81, blue: 0.73)

    static let duoGreen = Color(red: 0.35, green: 0.80, blue: 0.01)
    static let duoGreenDark = Color(red: 0.24, green: 0.58, blue: 0.00)

    static let duoRed = Color(red: 1.00, green: 0.29, blue: 0.29)
    static let duoRedDark = Color(red: 0.76, green: 0.14, blue: 0.17)

    static let duoYellow = Color(red: 1.00, green: 0.78, blue: 0.00)
    static let duoYellowDark = Color(red: 0.80, green: 0.54, blue: 0.00)

    static let duoBlue = Color(red: 0.11, green: 0.69, blue: 0.98)
    static let duoBlueDark = Color(red: 0.06, green: 0.48, blue: 0.75)

    static let duoOrange = Color(red: 1.00, green: 0.52, blue: 0.04)
    static let duoOrangeDark = Color(red: 0.75, green: 0.34, blue: 0.00)

    static let inkPrimary = Color(red: 0.14, green: 0.17, blue: 0.20)
    static let inkSecondary = Color(red: 0.44, green: 0.49, blue: 0.54)
}

struct Duo3DButton: View {
    let title: String
    let subtitle: String?
    let systemImage: String?
    let faceColor: Color
    let shadowColor: Color
    let textColor: Color
    let height: CGFloat
    let action: () -> Void

    private let depth: CGFloat = 6

    init(
        title: String,
        subtitle: String? = nil,
        systemImage: String? = nil,
        faceColor: Color = PandaGymTheme.duoGreen,
        shadowColor: Color = PandaGymTheme.duoGreenDark,
        textColor: Color = .white,
        height: CGFloat = 58,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.faceColor = faceColor
        self.shadowColor = shadowColor
        self.textColor = textColor
        self.height = height
        self.action = action
    }

    var body: some View {
        Button {
            action()
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(shadowColor)
                    .frame(height: height)
                    .offset(y: depth)

                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(faceColor)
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
                                    .font(.system(size: 17, weight: .black, design: .rounded))
                                if let subtitle {
                                    Text(subtitle)
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .opacity(0.92)
                                }
                            }
                        }
                        .foregroundColor(textColor)
                        .padding(.horizontal, 14)
                    )
            }
            .padding(.bottom, depth)
        }
        .buttonStyle(Duo3DPressStyle(depth: depth))
    }
}

private struct Duo3DPressStyle: ButtonStyle {
    let depth: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        return configuration.label
            .offset(y: pressed ? depth - 1 : 0)
            .scaleEffect(pressed ? 0.99 : 1.0)
            .animation(.spring(response: 0.15, dampingFraction: 0.65), value: pressed)
    }
}

// ============================================================================
// MARK: - 4. ジム背景＆ダンベルを持ち上げる筋肉進化パンダ
// ============================================================================

struct GymArenaBackgroundView: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.95, green: 0.98, blue: 0.94),
                    Color(red: 0.89, green: 0.95, blue: 0.88)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            // ジム上部の「GYM」バナー＆ミラーライン
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Image(systemName: "dumbbell.fill")
                        .font(.system(size: 14, weight: .black))
                        .foregroundColor(PandaGymTheme.duoOrange)
                    Text("PANDA IRON GYM")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .tracking(1.4)
                        .foregroundColor(PandaGymTheme.inkSecondary)
                    Image(systemName: "dumbbell.fill")
                        .font(.system(size: 14, weight: .black))
                        .foregroundColor(PandaGymTheme.duoOrange)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.85))
                        .overlay(Capsule().stroke(PandaGymTheme.cardBorder, lineWidth: 1.5))
                )
                .padding(.top, 12)

                Spacer()

                // ジム床（木目調＆ゴムマットライン）
                VStack(spacing: 0) {
                    Rectangle()
                        .fill(PandaGymTheme.cardBorder)
                        .frame(height: 3)

                    LinearGradient(
                        colors: [
                            Color(red: 0.87, green: 0.74, blue: 0.56),
                            Color(red: 0.78, green: 0.63, blue: 0.44)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 110)
                    .overlay(
                        HStack(spacing: 28) {
                            ForEach(0..<6, id: \.self) { _ in
                                Rectangle()
                                    .fill(Color.black.opacity(0.06))
                                    .frame(width: 2)
                            }
                        }
                    )
                }
            }
            .ignoresSafeArea(edges: .bottom)
        }
    }
}

struct KintorePandaCharacterView: View {
    let stage: MuscleStage
    let isLifting: Bool
    let liftTick: Int
    var size: CGFloat = 196

    @State private var idleBob = false
    @State private var blink = false

    var body: some View {
        ZStack {
            // 接地影
            Ellipse()
                .fill(Color.black.opacity(0.16))
                .frame(width: size * 0.76 * stage.bodyWidthScale, height: size * 0.14)
                .offset(y: size * 0.45)

            // パンダ全身＋ダンベル
            ZStack {
                // 後ろの脚
                pandaLeg(isLeft: true)
                    .offset(x: -size * 0.16 * stage.legThicknessScale, y: size * 0.30)

                // 前の脚
                pandaLeg(isLeft: false)
                    .offset(x: size * 0.16 * stage.legThicknessScale, y: size * 0.30)

                // 奥の腕（ダンベルを保持）
                pandaArmWithDumbbell(isLeft: true)
                    .offset(x: -size * 0.28 * stage.bodyWidthScale, y: size * 0.03)

                // 胴体（ガリガリ〜ムキムキに変化）
                pandaTorso
                    .offset(y: size * 0.12)

                // 手前の腕（タップでぐいっとダンベルを持ち上げる！）
                pandaArmWithDumbbell(isLeft: false)
                    .offset(x: size * 0.28 * stage.bodyWidthScale, y: size * 0.03)

                // 頭＆表情
                pandaHead
                    .offset(y: -size * 0.21)
            }
            .offset(y: idleBob ? -3 : 3)
            .scaleEffect(
                x: isLifting ? 1.05 : 1.0,
                y: isLifting ? 0.96 : 1.0,
                anchor: .bottom
            )
        }
        .frame(width: size * 1.45, height: size)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.15).repeatForever(autoreverses: true)) {
                idleBob = true
            }
            Task { @MainActor in
                while !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: 2_600_000_000)
                    guard !Task.isCancelled else { break }
                    withAnimation(.easeInOut(duration: 0.12)) { blink = true }
                    try? await Task.sleep(nanoseconds: 200_000_000)
                    guard !Task.isCancelled else { break }
                    withAnimation(.easeInOut(duration: 0.12)) { blink = false }
                }
            }
        }
        .onChange(of: liftTick) { _ in
            // 持ち上げアニメーションは isLifting と armLiftAngle で表現
        }
    }

    private var armLiftAngle: Double {
        if isLifting {
            return stage.isMuscular ? -128 : -96
        }
        return stage.isMuscular ? -48 : -22
    }

    private func pandaLeg(isLeft: Bool) -> some View {
        let legW = size * 0.16 * stage.legThicknessScale
        let legH = size * 0.22
        return Capsule()
            .fill(PandaGymTheme.inkPrimary)
            .frame(width: legW, height: legH)
            .overlay(
                Capsule()
                    .stroke(Color.white.opacity(0.15), lineWidth: 1.5)
            )
            .rotationEffect(.degrees(isLeft ? -8 : 8))
    }

    private var pandaTorso: some View {
        let torsoW = size * 0.52 * stage.bodyWidthScale
        let torsoH = size * 0.44
        return ZStack {
            Capsule()
                .fill(Color.white)
                .frame(width: torsoW, height: torsoH)
                .overlay(
                    Capsule()
                        .stroke(PandaGymTheme.inkPrimary, lineWidth: 3)
                )

            // 黒い腹巻き模様
            Path { path in
                let w = torsoW * 0.92
                let h = torsoH * 0.42
                path.move(to: CGPoint(x: -w * 0.5, y: -h * 0.2))
                path.addQuadCurve(
                    to: CGPoint(x: w * 0.5, y: -h * 0.2),
                    control: CGPoint(x: 0, y: h * 0.35)
                )
                path.addLine(to: CGPoint(x: w * 0.46, y: h * 0.65))
                path.addQuadCurve(
                    to: CGPoint(x: -w * 0.46, y: h * 0.65),
                    control: CGPoint(x: 0, y: h * 0.95)
                )
                path.closeSubpath()
            }
            .fill(PandaGymTheme.inkPrimary)
            .frame(width: torsoW * 0.92, height: torsoH * 0.42)
            .offset(y: torsoH * 0.04)

            // ムキムキ段階では胸筋＆腹筋ラインがクッキリ浮き出る！
            if stage.isMuscular {
                HStack(spacing: torsoW * 0.08) {
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(PandaGymTheme.inkPrimary.opacity(0.65), lineWidth: 2.5)
                        .frame(width: torsoW * 0.30, height: torsoH * 0.22)
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(PandaGymTheme.inkPrimary.opacity(0.65), lineWidth: 2.5)
                        .frame(width: torsoW * 0.30, height: torsoH * 0.22)
                }
                .offset(y: -torsoH * 0.14)
            }
        }
    }

    private func pandaArmWithDumbbell(isLeft: Bool) -> some View {
        let armW = size * 0.16 * stage.armThicknessScale
        let armH = size * 0.34
        let dirSign: Double = isLeft ? -1.0 : 1.0
        let angle = dirSign * armLiftAngle

        return ZStack(alignment: .bottom) {
            Capsule()
                .fill(PandaGymTheme.inkPrimary)
                .frame(width: armW, height: armH)
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.18), lineWidth: 1.5)
                )

            // 手先で握るダンベル
            dumbbellProp
                .offset(y: size * 0.03)
        }
        .frame(width: max(armW, size * 0.32), height: armH + size * 0.06, alignment: .top)
        .rotationEffect(.degrees(angle), anchor: .top)
    }

    private var dumbbellProp: some View {
        let plateScale: CGFloat = stage.isMuscular ? 1.25 : 0.95
        return HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 3)
                .fill(PandaGymTheme.duoBlue)
                .frame(width: 10 * plateScale, height: 26 * plateScale)
                .overlay(RoundedRectangle(cornerRadius: 3).stroke(PandaGymTheme.inkPrimary, lineWidth: 2))

            Rectangle()
                .fill(Color.gray.opacity(0.85))
                .frame(width: 22, height: 7)
                .overlay(Rectangle().stroke(PandaGymTheme.inkPrimary, lineWidth: 1.5))

            RoundedRectangle(cornerRadius: 3)
                .fill(PandaGymTheme.duoBlue)
                .frame(width: 10 * plateScale, height: 26 * plateScale)
                .overlay(RoundedRectangle(cornerRadius: 3).stroke(PandaGymTheme.inkPrimary, lineWidth: 2))
        }
    }

    private var pandaHead: some View {
        let headW = size * 0.56
        let headH = size * 0.46
        return ZStack {
            // 耳
            HStack(spacing: headW * 0.68) {
                Circle()
                    .fill(PandaGymTheme.inkPrimary)
                    .frame(width: size * 0.17, height: size * 0.17)
                Circle()
                    .fill(PandaGymTheme.inkPrimary)
                    .frame(width: size * 0.17, height: size * 0.17)
            }
            .offset(y: -headH * 0.42)

            // 顔輪郭
            Ellipse()
                .fill(Color.white)
                .frame(width: headW, height: headH)
                .overlay(
                    Ellipse()
                        .stroke(PandaGymTheme.inkPrimary, lineWidth: 3)
                )

            // 目の周りの黒パッチ
            HStack(spacing: headW * 0.24) {
                Ellipse()
                    .fill(PandaGymTheme.inkPrimary)
                    .frame(width: headW * 0.26, height: headH * 0.34)
                    .rotationEffect(.degrees(-16))
                Ellipse()
                    .fill(PandaGymTheme.inkPrimary)
                    .frame(width: headW * 0.26, height: headH * 0.34)
                    .rotationEffect(.degrees(16))
            }
            .offset(y: -headH * 0.04)

            // 瞳
            HStack(spacing: headW * 0.28) {
                eyePupil
                eyePupil
            }
            .offset(y: -headH * 0.04)

            // ムキムキ時は気合のハチマキ（赤＆金）
            if stage.isMuscular {
                Capsule()
                    .fill(PandaGymTheme.duoRed)
                    .frame(width: headW * 0.98, height: size * 0.075)
                    .overlay(
                        Capsule()
                            .stroke(PandaGymTheme.inkPrimary, lineWidth: 2)
                    )
                    .offset(y: -headH * 0.26)
            }

            // 鼻
            Ellipse()
                .fill(PandaGymTheme.inkPrimary)
                .frame(width: headW * 0.12, height: headH * 0.09)
                .offset(y: headH * 0.09)

            // 口（ムキムキ時は大きく叫ぶ／鍛え中はニカッと笑う）
            mouthShape
                .offset(y: headH * 0.24)
        }
    }

    private var eyePupil: some View {
        Group {
            if blink {
                Capsule()
                    .fill(Color.white)
                    .frame(width: size * 0.065, height: size * 0.018)
            } else {
                Circle()
                    .fill(Color.white)
                    .frame(width: size * 0.065, height: size * 0.065)
            }
        }
    }

    private var mouthShape: some View {
        Group {
            if isLifting || stage.isMuscular {
                Capsule()
                    .fill(PandaGymTheme.duoRed)
                    .frame(width: size * 0.15, height: size * 0.085)
                    .overlay(
                        Capsule()
                            .stroke(PandaGymTheme.inkPrimary, lineWidth: 2.2)
                    )
            } else {
                Path { path in
                    path.move(to: CGPoint(x: -size * 0.06, y: 0))
                    path.addQuadCurve(
                        to: CGPoint(x: size * 0.06, y: 0),
                        control: CGPoint(x: 0, y: size * 0.04)
                    )
                }
                .stroke(PandaGymTheme.inkPrimary, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .frame(width: size * 0.14, height: size * 0.05)
            }
        }
    }
}

// ============================================================================
// MARK: - 5. 筋トレパンダ メイン画面＆筋肉自慢シート
// ============================================================================

struct KintorePandaRootView: View {
    @EnvironmentObject var store: KintorePandaStore

    var body: some View {
        ZStack {
            GymArenaBackgroundView()

            if store.showEvoFlash {
                Color.yellow.opacity(0.28)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }

            ScrollView {
                VStack(spacing: 16) {
                    headerCard
                    speechBubbleCard
                    gymPandaStageCard
                    workoutActionsSection
                    resetRow
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }

            // 「筋トレしろ！」全力アピールバナー
            if let scream = store.screamBannerText {
                VStack {
                    HStack(spacing: 10) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 20, weight: .black))
                            .foregroundColor(PandaGymTheme.duoYellow)
                        Text(scream)
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.leading)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(PandaGymTheme.duoRed)
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(Color.white.opacity(0.35), lineWidth: 2)
                            )
                            .shadow(color: PandaGymTheme.duoRedDark, radius: 0, x: 0, y: 5)
                    )
                    .padding(.horizontal, 18)
                    .padding(.top, 10)

                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .zIndex(20)
            }
        }
        .sheet(isPresented: $store.showMuscleShowcaseSheet) {
            MuscleShowcaseSheetView()
        }
    }

    private var headerCard: some View {
        VStack(spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("筋トレパンダ")
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .foregroundColor(PandaGymTheme.inkPrimary)
                    HStack(spacing: 6) {
                        Text(store.stage.title)
                            .font(.system(size: 12, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3)
                            .background(
                                Capsule()
                                    .fill(store.stage.isMuscular ? PandaGymTheme.duoOrange : PandaGymTheme.duoGreen)
                            )
                        Text(store.stage.badgeText)
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(PandaGymTheme.inkSecondary)
                    }
                }

                Spacer()

                Button {
                    store.showMuscleShowcaseSheet = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "trophy.fill")
                            .font(.system(size: 13, weight: .black))
                        Text("成果を見る")
                            .font(.system(size: 12, weight: .black, design: .rounded))
                    }
                    .foregroundColor(PandaGymTheme.inkPrimary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        Capsule()
                            .fill(PandaGymTheme.duoYellow)
                            .overlay(Capsule().stroke(PandaGymTheme.inkPrimary.opacity(0.2), lineWidth: 1.5))
                    )
                }
                .buttonStyle(.plain)
            }

            // 筋肉進化ゲージ
            VStack(spacing: 4) {
                HStack {
                    Text("筋肉パワー: \(store.musclePower)")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundColor(PandaGymTheme.inkPrimary)
                    Spacer()
                    Text("次の進化まで: \(max(0, store.nextStageThreshold - store.musclePower))")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundColor(PandaGymTheme.inkSecondary)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.gray.opacity(0.18))
                            .frame(height: 12)
                        Capsule()
                            .fill(store.stage.isMuscular ? PandaGymTheme.duoOrange : PandaGymTheme.duoGreen)
                            .frame(width: max(12, geo.size.width * store.stageProgress), height: 12)
                            .animation(.spring(response: 0.35, dampingFraction: 0.72), value: store.stageProgress)
                    }
                }
                .frame(height: 12)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(PandaGymTheme.cardSurface)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(PandaGymTheme.cardBorder, lineWidth: 2)
                )
                .shadow(color: PandaGymTheme.cardShadow.opacity(0.6), radius: 0, x: 0, y: 4)
        )
    }

    private var speechBubbleCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: store.stage.isMuscular ? "megaphone.fill" : "quote.bubble.fill")
                .font(.system(size: 20, weight: .black))
                .foregroundColor(store.stage.isMuscular ? PandaGymTheme.duoRed : PandaGymTheme.duoBlue)
                .padding(.top, 2)

            Text(store.speechBubbleText)
                .font(.system(size: 15, weight: .black, design: .rounded))
                .foregroundColor(PandaGymTheme.inkPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(PandaGymTheme.cardSurface)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(store.stage.isMuscular ? PandaGymTheme.duoRed.opacity(0.55) : PandaGymTheme.cardBorder, lineWidth: 2)
                )
                .shadow(color: PandaGymTheme.cardShadow.opacity(0.55), radius: 0, x: 0, y: 4)
        )
    }

    private var gymPandaStageCard: some View {
        VStack(spacing: 10) {
            HStack {
                Label("ダンベル: \(store.currentWeightKg)kg", systemImage: "dumbbell.fill")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundColor(PandaGymTheme.inkPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(PandaGymTheme.duoBlue.opacity(0.14)))

                Spacer()

                Label("\(store.totalReps)回 / \(store.totalKcal)kcal", systemImage: "flame.fill")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundColor(PandaGymTheme.duoOrangeDark)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(PandaGymTheme.duoOrange.opacity(0.16)))
            }

            Button {
                store.performDumbbellLift()
            } label: {
                VStack(spacing: 6) {
                    KintorePandaCharacterView(
                        stage: store.stage,
                        isLifting: store.isLiftingNow,
                        liftTick: store.liftCycleTick,
                        size: 190
                    )

                    Text(store.stage.isMuscular ? "タップしてさらに追い込む！（筋トレしろ！）" : "パンダをタップしてダンベルを持ち上げる！")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundColor(PandaGymTheme.inkSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.white.opacity(0.92))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(PandaGymTheme.cardBorder, lineWidth: 2)
                )
                .shadow(color: PandaGymTheme.cardShadow.opacity(0.6), radius: 0, x: 0, y: 5)
        )
    }

    private var workoutActionsSection: some View {
        VStack(spacing: 12) {
            Duo3DButton(
                title: store.stage.isMuscular ? "筋トレしろ！！（気合注入）" : "ダンベルを持ち上げる！",
                subtitle: store.stage.isMuscular ? "「筋トレした成果がこれだぞ！」と熱く煽る" : "タップするたびに筋肉が育つよ",
                systemImage: store.stage.isMuscular ? "flame.fill" : "dumbbell.fill",
                faceColor: store.stage.isMuscular ? PandaGymTheme.duoRed : PandaGymTheme.duoGreen,
                shadowColor: store.stage.isMuscular ? PandaGymTheme.duoRedDark : PandaGymTheme.duoGreenDark,
                action: {
                    if store.stage.isMuscular {
                        store.shoutMuscleWillpower()
                    } else {
                        store.performDumbbellLift()
                    }
                }
            )

            // 種目別3Dボタン
            HStack(spacing: 10) {
                ForEach(WorkoutExercise.catalog) { item in
                    Button {
                        store.performDumbbellLift(exercise: item)
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: item.iconName)
                                .font(.system(size: 16, weight: .black))
                            Text(item.name)
                                .font(.system(size: 11, weight: .black, design: .rounded))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Text("+\(item.powerGain)")
                                .font(.system(size: 10, weight: .black, design: .rounded))
                                .opacity(0.9)
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(item.accentColor)
                                .shadow(color: item.shadowColor, radius: 0, x: 0, y: 4)
                        )
                        .padding(.bottom, 4)
                    }
                    .buttonStyle(Duo3DPressStyle(depth: 4))
                }
            }
        }
    }

    private var resetRow: some View {
        Button {
            store.resetGym()
        } label: {
            Text("ガリガリ状態からやり直す")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(PandaGymTheme.inkSecondary)
                .underline()
        }
        .buttonStyle(.plain)
        .padding(.top, 2)
    }
}

/// 筋トレした成果をドヤ顔でアピールするシート
struct MuscleShowcaseSheetView: View {
    @EnvironmentObject var store: KintorePandaStore
    @Environment(\.presentationMode) private var presentationMode

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 1.0, green: 0.98, blue: 0.91),
                    Color(red: 1.0, green: 0.93, blue: 0.82)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 16) {
                Text("筋トレした成果がこれだぞ！！")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundColor(PandaGymTheme.inkPrimary)
                    .multilineTextAlignment(.center)

                KintorePandaCharacterView(
                    stage: store.stage.isMuscular ? store.stage : .buffed,
                    isLifting: true,
                    liftTick: store.liftCycleTick,
                    size: 168
                )

                Text("俺の筋肉を見てみろ！サボってないでオマエも今すぐ筋トレしろ！！")
                    .font(.system(size: 14, weight: .black, design: .rounded))
                    .foregroundColor(PandaGymTheme.duoRed)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)

                HStack(spacing: 12) {
                    statBox(label: "筋肉パワー", value: "\(store.musclePower)")
                    statBox(label: "最大ダンベル", value: "\(store.currentWeightKg)kg")
                    statBox(label: "合計回数", value: "\(store.totalReps)回")
                }

                Spacer(minLength: 4)

                Duo3DButton(
                    title: "俺も筋トレする！（ジムに戻る）",
                    systemImage: "figure.strengthtraining.traditional",
                    faceColor: PandaGymTheme.duoGreen,
                    shadowColor: PandaGymTheme.duoGreenDark,
                    action: {
                        store.shoutMuscleWillpower()
                        presentationMode.wrappedValue.dismiss()
                    }
                )
            }
            .padding(20)
        }
    }

    private func statBox(label: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(PandaGymTheme.inkSecondary)
            Text(value)
                .font(.system(size: 18, weight: .black, design: .rounded))
                .foregroundColor(PandaGymTheme.inkPrimary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white)
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(PandaGymTheme.cardBorder, lineWidth: 2))
        )
    }
}