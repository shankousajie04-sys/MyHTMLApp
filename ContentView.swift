import SwiftUI
import Combine

// ============================================================================
// MARK: - 1. アプリケーション エントリーポイント
// ============================================================================

@main
struct Windows11App: App {
    @StateObject private var osStore = WindowsOSStore()

    var body: some Scene {
        WindowGroup {
            WindowsDesktopRootView()
                .environmentObject(osStore)
                .preferredColorScheme(osStore.isDarkMode ? .dark : .light)
        }
    }
}

// ============================================================================
// MARK: - 2. データモデル & OS状態管理 (WindowsOSStore)
// ============================================================================

enum WinAppType: String, CaseIterable, Identifiable, Codable {
    case explorer = "エクスプローラー"
    case edge = "Microsoft Edge"
    case notepad = "メモ帳"
    case calculator = "電卓"
    case terminal = "Windows ターミナル"
    case settings = "設定"
    case paint = "ペイント"
    case taskManager = "タスク マネージャー"
    case store = "Microsoft Store"
    case photos = "フォト"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .explorer: return "folder.fill"
        case .edge: return "globe"
        case .notepad: return "doc.text.fill"
        case .calculator: return "plus.forwardslash.minus"
        case .terminal: return "terminal.fill"
        case .settings: return "gearshape.fill"
        case .paint: return "paintbrush.fill"
        case .taskManager: return "chart.xyaxis.line"
        case .store: return "bag.fill"
        case .photos: return "photo.on.rectangle.angled"
        }
    }

    var iconColor: Color {
        switch self {
        case .explorer: return Color(red: 0.98, green: 0.78, blue: 0.22)
        case .edge: return Color(red: 0.0, green: 0.55, blue: 0.85)
        case .notepad: return Color(red: 0.25, green: 0.65, blue: 0.95)
        case .calculator: return Color(red: 0.15, green: 0.75, blue: 0.55)
        case .terminal: return Color(red: 0.25, green: 0.25, blue: 0.30)
        case .settings: return Color(red: 0.45, green: 0.52, blue: 0.60)
        case .paint: return Color(red: 0.92, green: 0.35, blue: 0.45)
        case .taskManager: return Color(red: 0.12, green: 0.65, blue: 0.42)
        case .store: return Color(red: 0.0, green: 0.47, blue: 0.84)
        case .photos: return Color(red: 0.65, green: 0.35, blue: 0.88)
        }
    }

    func defaultSize(for screenSize: CGSize) -> CGSize {
        let maxW = max(320, screenSize.width - 32)
        let maxH = max(360, screenSize.height - 84)
        switch self {
        case .explorer:
            return CGSize(width: min(680, maxW), height: min(460, maxH))
        case .edge:
            return CGSize(width: min(760, maxW), height: min(520, maxH))
        case .notepad:
            return CGSize(width: min(520, maxW), height: min(400, maxH))
        case .calculator:
            return CGSize(width: min(320, maxW), height: min(480, maxH))
        case .terminal:
            return CGSize(width: min(620, maxW), height: min(420, maxH))
        case .settings:
            return CGSize(width: min(720, maxW), height: min(500, maxH))
        case .paint:
            return CGSize(width: min(660, maxW), height: min(480, maxH))
        case .taskManager:
            return CGSize(width: min(580, maxW), height: min(440, maxH))
        case .store:
            return CGSize(width: min(700, maxW), height: min(480, maxH))
        case .photos:
            return CGSize(width: min(640, maxW), height: min(460, maxH))
        }
    }
}

struct WinWindow: Identifiable, Equatable {
    let id: UUID
    let appType: WinAppType
    var title: String
    var position: CGPoint
    var size: CGSize
    var isMinimized: Bool
    var isMaximized: Bool
    var zIndex: Double
    var associatedFileID: UUID?

    var savedPosition: CGPoint?
    var savedSize: CGSize?

    init(
        id: UUID = UUID(),
        appType: WinAppType,
        title: String? = nil,
        position: CGPoint,
        size: CGSize,
        isMinimized: Bool = false,
        isMaximized: Bool = false,
        zIndex: Double,
        associatedFileID: UUID? = nil
    ) {
        self.id = id
        self.appType = appType
        self.title = title ?? appType.rawValue
        self.position = position
        self.size = size
        self.isMinimized = isMinimized
        self.isMaximized = isMaximized
        self.zIndex = zIndex
        self.associatedFileID = associatedFileID
    }
}

struct WinDesktopIcon: Identifiable {
    let id = UUID()
    let title: String
    let iconName: String
    let iconColor: Color
    let targetApp: WinAppType
    var position: CGPoint
}

struct WinFileNode: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var isFolder: Bool
    var content: String
    var children: [WinFileNode]
    var updatedAt: Date
    var isReadOnly: Bool

    init(
        id: UUID = UUID(),
        name: String,
        isFolder: Bool = false,
        content: String = "",
        children: [WinFileNode] = [],
        updatedAt: Date = Date(),
        isReadOnly: Bool = false
    ) {
        self.id = id
        self.name = name
        self.isFolder = isFolder
        self.content = content
        self.children = children
        self.updatedAt = updatedAt
        self.isReadOnly = isReadOnly
    }
}

struct WinNotification: Identifiable {
    let id = UUID()
    let appTitle: String
    let headline: String
    let bodyText: String
    let createdAt: Date
}

enum WinWallpaper: String, CaseIterable, Identifiable {
    case bloomLight = "Windows 11 Bloom (ライト)"
    case bloomDark = "Windows 11 Glow (ダーク)"
    case capturedMotion = "Captured Motion"
    case flowSunset = "Flow サンセット"

    var id: String { rawValue }

    var colors: [Color] {
        switch self {
        case .bloomLight:
            return [
                Color(red: 0.78, green: 0.89, blue: 0.99),
                Color(red: 0.42, green: 0.67, blue: 0.96),
                Color(red: 0.16, green: 0.40, blue: 0.82)
            ]
        case .bloomDark:
            return [
                Color(red: 0.04, green: 0.08, blue: 0.18),
                Color(red: 0.08, green: 0.19, blue: 0.40),
                Color(red: 0.02, green: 0.05, blue: 0.13)
            ]
        case .capturedMotion:
            return [
                Color(red: 0.18, green: 0.56, blue: 0.62),
                Color(red: 0.10, green: 0.34, blue: 0.46),
                Color(red: 0.05, green: 0.16, blue: 0.26)
            ]
        case .flowSunset:
            return [
                Color(red: 0.96, green: 0.56, blue: 0.44),
                Color(red: 0.74, green: 0.30, blue: 0.56),
                Color(red: 0.24, green: 0.14, blue: 0.40)
            ]
        }
    }
}

@MainActor
final class WindowsOSStore: ObservableObject {
    // ウィンドウ管理
    @Published var windows: [WinWindow] = []
    @Published var activeWindowID: UUID? = nil
    private var topZIndex: Double = 10.0

    // フライアウト状態
    @Published var isStartOpen: Bool = false
    @Published var isSearchOpen: Bool = false
    @Published var isActionCenterOpen: Bool = false
    @Published var isCalendarOpen: Bool = false
    @Published var isWidgetsOpen: Bool = false

    // クイック設定
    @Published var isWifiOn: Bool = true
    @Published var isBluetoothOn: Bool = true
    @Published var isAirplaneOn: Bool = false
    @Published var isBatterySaverOn: Bool = false
    @Published var isNightLightOn: Bool = false
    @Published var brightness: Double = 0.9
    @Published var volume: Double = 0.7

    // カスタマイズ・パーソナライズ
    @Published var isDarkMode: Bool = false
    @Published var wallpaper: WinWallpaper = .bloomLight
    @Published var centerTaskbar: Bool = true
    @Published var accentColor: Color = Color(red: 0.0, green: 0.47, blue: 0.84)

    // デスクトップアイコン & ファイルシステム
    @Published var desktopIcons: [WinDesktopIcon] = []
    @Published var selectedIconID: UUID? = nil
    @Published var fileSystem: [WinFileNode] = []

    // 通知 & システムモニター
    @Published var notifications: [WinNotification] = []
    @Published var cpuHistory: [Double] = Array(repeating: 14.0, count: 25)
    @Published var memoryPercent: Double = 41.0
    @Published var now: Date = Date()

    // ロック & 電源オーバーレイ
    @Published var isLocked: Bool = false
    @Published var powerStatusMessage: String? = nil

    // 画面サイズキャッシュ
    var screenSize: CGSize = CGSize(width: 1024, height: 768)

    private var clockCancellable: AnyCancellable?
    private let storageURL: URL

    init() {
        let docsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.storageURL = docsDir.appendingPathComponent("win11_vfs.json")
        loadFileSystem()
        setupInitialDesktopIcons()
        setupInitialNotifications()
        startSystemTimer()
    }

    private func setupInitialDesktopIcons() {
        let col1X: CGFloat = 46
        let col2X: CGFloat = 132
        let startY: CGFloat = 58
        let gapY: CGFloat = 92

        desktopIcons = [
            WinDesktopIcon(title: "PC", iconName: "desktopcomputer", iconColor: .blue, targetApp: .explorer, position: CGPoint(x: col1X, y: startY)),
            WinDesktopIcon(title: "ごみ箱", iconName: "trash.fill", iconColor: .gray, targetApp: .explorer, position: CGPoint(x: col1X, y: startY + gapY)),
            WinDesktopIcon(title: "Edge", iconName: "globe", iconColor: WinAppType.edge.iconColor, targetApp: .edge, position: CGPoint(x: col1X, y: startY + gapY * 2)),
            WinDesktopIcon(title: "メモ帳", iconName: "doc.text.fill", iconColor: WinAppType.notepad.iconColor, targetApp: .notepad, position: CGPoint(x: col1X, y: startY + gapY * 3)),
            WinDesktopIcon(title: "ターミナル", iconName: "terminal.fill", iconColor: WinAppType.terminal.iconColor, targetApp: .terminal, position: CGPoint(x: col2X, y: startY)),
            WinDesktopIcon(title: "ペイント", iconName: "paintbrush.fill", iconColor: WinAppType.paint.iconColor, targetApp: .paint, position: CGPoint(x: col2X, y: startY + gapY)),
            WinDesktopIcon(title: "設定", iconName: "gearshape.fill", iconColor: WinAppType.settings.iconColor, targetApp: .settings, position: CGPoint(x: col2X, y: startY + gapY * 2))
        ]
    }

    private func setupInitialNotifications() {
        notifications = [
            WinNotification(
                appTitle: "Windows セキュリティ",
                headline: "デバイスは保護されています",
                bodyText: "リアルタイム保護は有効です。脅威は検出されませんでした。",
                createdAt: Date().addingTimeInterval(-1800)
            ),
            WinNotification(
                appTitle: "Microsoft Store",
                headline: "アプリの更新が完了しました",
                bodyText: "メモ帳とWindows ターミナルが最新バージョンになりました。",
                createdAt: Date().addingTimeInterval(-5400)
            )
        ]
    }

    private func startSystemTimer() {
        clockCancellable = Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] date in
                guard let self else { return }
                self.now = date
                let baseCPU = 10.0 + Double(self.windows.count) * 4.8
                let nextCPU = min(98.0, max(3.0, baseCPU + Double.random(in: -3.0...5.5)))
                self.cpuHistory.removeFirst()
                self.cpuHistory.append(nextCPU)

                let baseMem = 36.0 + Double(self.windows.count) * 5.0
                self.memoryPercent = min(94.0, max(22.0, baseMem + Double.random(in: -0.4...0.4)))
            }
    }

    // MARK: - 仮想ファイルシステム永続化

    private func loadFileSystem() {
        if FileManager.default.fileExists(atPath: storageURL.path),
           let data = try? Data(contentsOf: storageURL),
           let decoded = try? JSONDecoder().decode([WinFileNode].self, from: data),
           !decoded.isEmpty {
            fileSystem = decoded
            return
        }

        fileSystem = [
            WinFileNode(
                name: "デスクトップ",
                isFolder: true,
                children: [
                    WinFileNode(
                        name: "ようこそ.txt",
                        content: "Windows 11 SwiftUI シミュレーターへようこそ！\n\n・タイトルバーをドラッグしてウィンドウを移動できます。\n・右下のハンドルをドラッグしてリサイズできます。\n・エクスプローラーで作成したファイルは自動保存されます。"
                    ),
                    WinFileNode(
                        name: "システム仕様メモ.txt",
                        content: "OS: Windows 11 Pro (SwiftUI Build)\n状態: 正常稼働中",
                        isReadOnly: true
                    )
                ]
            ),
            WinFileNode(
                name: "ドキュメント",
                isFolder: true,
                children: [
                    WinFileNode(
                        name: "議事録_2026.txt",
                        content: "2026年12月5日\nプロジェクトの進捗は順調です。UIのレスポンス速度と操作感を重視して設計しています。"
                    )
                ]
            ),
            WinFileNode(
                name: "ダウンロード",
                isFolder: true,
                children: [
                    WinFileNode(
                        name: "ReleaseNotes.txt",
                        content: "バージョン 26H2 リリースノート\n- マルチウィンドウ管理の改善\n- タスクバーアニメーションの最適化"
                    )
                ]
            ),
            WinFileNode(
                name: "ピクチャ",
                isFolder: true,
                children: []
            )
        ]
        saveFileSystem()
    }

    func saveFileSystem() {
        if let data = try? JSONEncoder().encode(fileSystem) {
            try? data.write(to: storageURL, options: .atomic)
        }
    }

    func findFile(by id: UUID?) -> WinFileNode? {
        guard let id else { return nil }
        for folder in fileSystem {
            if folder.id == id { return folder }
            if let found = folder.children.first(where: { $0.id == id }) {
                return found
            }
        }
        return nil
    }

    func updateFileContent(id: UUID, newTitle: String, newContent: String) {
        for fIdx in fileSystem.indices {
            if let cIdx = fileSystem[fIdx].children.firstIndex(where: { $0.id == id }) {
                fileSystem[fIdx].children[cIdx].name = newTitle
                fileSystem[fIdx].children[cIdx].content = newContent
                fileSystem[fIdx].children[cIdx].updatedAt = Date()
                saveFileSystem()
                return
            }
        }
    }

    // MARK: - ウィンドウ操作

    func launchApp(_ appType: WinAppType, title: String? = nil, fileID: UUID? = nil) {
        dismissAllFlyouts()
        topZIndex += 1.0

        let winSize = appType.defaultSize(for: screenSize)
        let cascade = CGFloat((windows.count % 5) * 24)
        let maxX = max(16, screenSize.width - winSize.width - 16)
        let maxY = max(20, screenSize.height - winSize.height - 64)
        let posX = min(maxX, 40 + cascade)
        let posY = min(maxY, 36 + cascade)

        let newWin = WinWindow(
            appType: appType,
            title: title ?? appType.rawValue,
            position: CGPoint(x: posX, y: posY),
            size: winSize,
            zIndex: topZIndex,
            associatedFileID: fileID
        )
        windows.append(newWin)
        activeWindowID = newWin.id
    }

    func focusWindow(_ id: UUID) {
        dismissAllFlyouts()
        guard let idx = windows.firstIndex(where: { $0.id == id }) else { return }
        topZIndex += 1.0
        windows[idx].zIndex = topZIndex
        windows[idx].isMinimized = false
        activeWindowID = id
    }

    func closeWindow(_ id: UUID) {
        windows.removeAll { $0.id == id }
        if activeWindowID == id {
            activeWindowID = windows.filter { !$0.isMinimized }.max(by: { $0.zIndex < $1.zIndex })?.id
        }
    }

    func minimizeWindow(_ id: UUID) {
        guard let idx = windows.firstIndex(where: { $0.id == id }) else { return }
        windows[idx].isMinimized = true
        if activeWindowID == id {
            activeWindowID = windows.filter { !$0.isMinimized }.max(by: { $0.zIndex < $1.zIndex })?.id
        }
    }

    func toggleMaximize(_ id: UUID) {
        guard let idx = windows.firstIndex(where: { $0.id == id }) else { return }
        focusWindow(id)

        if windows[idx].isMaximized {
            if let oldPos = windows[idx].savedPosition, let oldSize = windows[idx].savedSize {
                windows[idx].position = oldPos
                windows[idx].size = oldSize
            }
            windows[idx].isMaximized = false
        } else {
            windows[idx].savedPosition = windows[idx].position
            windows[idx].savedSize = windows[idx].size
            windows[idx].position = CGPoint(x: 0, y: 0)
            windows[idx].size = CGSize(width: screenSize.width, height: max(260, screenSize.height - 52))
            windows[idx].isMaximized = true
        }
    }

    func snapWindow(_ id: UUID, toLeft: Bool) {
        guard let idx = windows.firstIndex(where: { $0.id == id }) else { return }
        focusWindow(id)
        if !windows[idx].isMaximized {
            windows[idx].savedPosition = windows[idx].position
            windows[idx].savedSize = windows[idx].size
        }
        windows[idx].isMaximized = false
        let halfW = screenSize.width / 2
        let fullH = max(260, screenSize.height - 52)
        windows[idx].position = CGPoint(x: toLeft ? 0 : halfW, y: 0)
        windows[idx].size = CGSize(width: halfW, height: fullH)
    }

    func showDesktop() {
        for idx in windows.indices {
            windows[idx].isMinimized = true
        }
        activeWindowID = nil
        dismissAllFlyouts()
    }

    func dismissAllFlyouts() {
        isStartOpen = false
        isSearchOpen = false
        isActionCenterOpen = false
        isCalendarOpen = false
        isWidgetsOpen = false
    }

    func executePowerAction(_ mode: String) {
        dismissAllFlyouts()
        if mode == "ロック" {
            isLocked = true
            return
        }
        powerStatusMessage = "\(mode)しています..."
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            if mode == "再起動" {
                self.windows.removeAll()
                self.activeWindowID = nil
                self.powerStatusMessage = nil
                self.isLocked = true
            } else {
                self.powerStatusMessage = "シャットダウン完了（画面タップで再起動）"
            }
        }
    }
}

// ============================================================================
// MARK: - 3. メインデスクトップ環境ビュー
// ============================================================================

struct WindowsDesktopRootView: View {
    @EnvironmentObject var osStore: WindowsOSStore

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                // 1. 壁紙レイヤー
                WinWallpaperBackground(theme: osStore.wallpaper)
                    .ignoresSafeArea()
                    .onTapGesture {
                        osStore.dismissAllFlyouts()
                        osStore.selectedIconID = nil
                    }

                // 2. デスクトップアイコン群
                ZStack(alignment: .topLeading) {
                    ForEach($osStore.desktopIcons) { $icon in
                        WinDesktopIconView(icon: $icon)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

                // 3. ウィンドウマネージャーレイヤー
                ZStack(alignment: .topLeading) {
                    ForEach($osStore.windows) { $win in
                        if !win.isMinimized {
                            WinWindowFrameView(window: $win)
                                .zIndex(win.zIndex)
                                .transition(.scale(scale: 0.95).combined(with: .opacity))
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

                // 4. フライアウトメニュー群
                Group {
                    if osStore.isStartOpen {
                        WinStartMenuFlyout()
                            .padding(.bottom, 60)
                            .padding(.horizontal, 12)
                            .frame(
                                maxWidth: .infinity,
                                maxHeight: .infinity,
                                alignment: osStore.centerTaskbar ? .bottom : .bottomLeading
                            )
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                            .zIndex(900)
                    }

                    if osStore.isSearchOpen {
                        WinSearchFlyout()
                            .padding(.bottom, 60)
                            .padding(.horizontal, 12)
                            .frame(
                                maxWidth: .infinity,
                                maxHeight: .infinity,
                                alignment: osStore.centerTaskbar ? .bottom : .bottomLeading
                            )
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                            .zIndex(900)
                    }

                    if osStore.isWidgetsOpen {
                        WinWidgetsFlyout()
                            .padding(.bottom, 60)
                            .padding(.leading, 12)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                            .transition(.move(edge: .leading).combined(with: .opacity))
                            .zIndex(900)
                    }

                    if osStore.isActionCenterOpen {
                        WinActionCenterFlyout()
                            .padding(.bottom, 60)
                            .padding(.trailing, 12)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                            .zIndex(900)
                    }

                    if osStore.isCalendarOpen {
                        WinCalendarNotificationFlyout()
                            .padding(.bottom, 60)
                            .padding(.trailing, 12)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                            .zIndex(900)
                    }
                }

                // 5. タスクバー
                WinTaskbarView()
                    .zIndex(1000)

                // 6. 夜間モード & 輝度フィルター
                if osStore.isNightLightOn {
                    Color.orange.opacity(0.15)
                        .allowsHitTesting(false)
                        .ignoresSafeArea()
                        .zIndex(1100)
                }

                Color.black.opacity(max(0, (1.0 - osStore.brightness) * 0.6))
                    .allowsHitTesting(false)
                    .ignoresSafeArea()
                    .zIndex(1101)

                // 7. ロック画面
                if osStore.isLocked {
                    WinLockScreenOverlay()
                        .zIndex(2000)
                        .transition(.opacity)
                }

                // 8. 電源演出オーバーレイ
                if let msg = osStore.powerStatusMessage {
                    WinPowerOverlay(message: msg)
                        .zIndex(3000)
                }
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.84), value: osStore.isStartOpen)
            .animation(.spring(response: 0.3, dampingFraction: 0.84), value: osStore.isSearchOpen)
            .animation(.spring(response: 0.3, dampingFraction: 0.84), value: osStore.isActionCenterOpen)
            .animation(.spring(response: 0.3, dampingFraction: 0.84), value: osStore.isCalendarOpen)
            .animation(.spring(response: 0.3, dampingFraction: 0.84), value: osStore.isWidgetsOpen)
            .onAppear {
                osStore.screenSize = geo.size
            }
            .onChange(of: geo.size) { newSize in
                osStore.screenSize = newSize
            }
        }
    }
}

// ============================================================================
// MARK: - 4. 壁紙 (Windows 11 Bloom 風アートワーク)
// ============================================================================

struct WinWallpaperBackground: View {
    let theme: WinWallpaper
    @EnvironmentObject var osStore: WindowsOSStore

    var body: some View {
        ZStack {
            LinearGradient(
                colors: theme.colors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            GeometryReader { geo in
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.cyan.opacity(0.45), Color.clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: geo.size.width * 0.45
                            )
                        )
                        .frame(width: geo.size.width * 0.75, height: geo.size.width * 0.75)
                        .offset(x: geo.size.width * 0.15, y: geo.size.height * 0.08)

                    Ellipse()
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.32), Color.blue.opacity(0.5)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: geo.size.width * 0.5, height: geo.size.height * 0.6)
                        .rotationEffect(.degrees(-22))
                        .blur(radius: 30)
                        .offset(x: geo.size.width * 0.25, y: geo.size.height * 0.18)

                    Ellipse()
                        .fill(
                            LinearGradient(
                                colors: [Color.indigo.opacity(0.45), Color.cyan.opacity(0.3)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: geo.size.width * 0.42, height: geo.size.height * 0.5)
                        .rotationEffect(.degrees(20))
                        .blur(radius: 24)
                        .offset(x: geo.size.width * 0.32, y: geo.size.height * 0.24)
                }
            }
        }
        .contextMenu {
            Button {
                osStore.launchApp(.explorer)
            } label: {
                Label("エクスプローラーを開く", systemImage: "folder")
            }
            Button {
                osStore.launchApp(.notepad)
            } label: {
                Label("新規テキストドキュメント", systemImage: "doc.badge.plus")
            }
            Divider()
            Button {
                osStore.launchApp(.settings)
            } label: {
                Label("個人用設定", systemImage: "paintbrush")
            }
        }
    }
}

// ============================================================================
// MARK: - 5. デスクトップアイコン
// ============================================================================

struct WinDesktopIconView: View {
    @Binding var icon: WinDesktopIcon
    @EnvironmentObject var osStore: WindowsOSStore
    @State private var dragDelta: CGSize = .zero

    var isSelected: Bool {
        osStore.selectedIconID == icon.id
    }

    var body: some View {
        VStack(spacing: 5) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(icon.iconColor.opacity(0.22))
                    .frame(width: 46, height: 46)

                Image(systemName: icon.iconName)
                    .font(.system(size: 24))
                    .foregroundColor(icon.iconColor)
                    .shadow(color: .black.opacity(0.25), radius: 2, x: 0, y: 2)
            }

            Text(icon.title)
                .font(.caption.weight(.medium))
                .foregroundColor(.white)
                .shadow(color: .black.opacity(0.85), radius: 2, x: 0, y: 1)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(width: 72)
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 4)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isSelected ? Color.white.opacity(0.26) : Color.clear)
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(isSelected ? Color.white.opacity(0.55) : Color.clear, lineWidth: 1)
                )
        )
        .position(
            x: icon.position.x + dragDelta.width,
            y: icon.position.y + dragDelta.height
        )
        .onTapGesture(count: 2) {
            osStore.launchApp(icon.targetApp, title: icon.title == "ごみ箱" ? "ごみ箱" : nil)
        }
        .onTapGesture(count: 1) {
            osStore.selectedIconID = icon.id
            osStore.dismissAllFlyouts()
        }
        .gesture(
            DragGesture()
                .onChanged { val in
                    dragDelta = val.translation
                }
                .onEnded { val in
                    icon.position.x = max(44, min(osStore.screenSize.width - 44, icon.position.x + val.translation.width))
                    icon.position.y = max(48, min(osStore.screenSize.height - 90, icon.position.y + val.translation.height))
                    dragDelta = .zero
                }
        )
    }
}

// ============================================================================
// MARK: - 6. タスクバー
// ============================================================================

struct WinTaskbarView: View {
    @EnvironmentObject var osStore: WindowsOSStore

    private var timeText: String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: osStore.now)
    }

    private var dateText: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy/MM/dd"
        return f.string(from: osStore.now)
    }

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(
                    Rectangle()
                        .fill(osStore.isDarkMode ? Color.black.opacity(0.45) : Color.white.opacity(0.55))
                )
                .overlay(
                    Rectangle()
                        .frame(height: 1)
                        .foregroundColor(Color.white.opacity(0.25)),
                    alignment: .top
                )

            HStack(spacing: 4) {
                // ウィジェットボタン (左端)
                if osStore.centerTaskbar {
                    Button {
                        let next = !osStore.isWidgetsOpen
                        osStore.dismissAllFlyouts()
                        osStore.isWidgetsOpen = next
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "sun.max.fill")
                                .foregroundColor(.orange)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("14°C")
                                    .font(.caption2.bold())
                                Text("晴れ")
                                    .font(.system(size: 9))
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(osStore.isWidgetsOpen ? Color.primary.opacity(0.1) : Color.clear)
                        )
                    }
                    .buttonStyle(.plain)
                    .padding(.leading, 8)

                    Spacer()
                }

                // スタートボタン (Windows 11 4色タイルロゴ)
                WinTaskbarItemButton(
                    isActive: osStore.isStartOpen,
                    isRunning: false
                ) {
                    VStack(spacing: 2) {
                        HStack(spacing: 2) {
                            Rectangle().fill(Color(red: 0.0, green: 0.47, blue: 0.84))
                            Rectangle().fill(Color(red: 0.0, green: 0.58, blue: 0.92))
                        }
                        HStack(spacing: 2) {
                            Rectangle().fill(Color(red: 0.0, green: 0.58, blue: 0.92))
                            Rectangle().fill(Color(red: 0.15, green: 0.72, blue: 0.98))
                        }
                    }
                    .frame(width: 19, height: 19)
                    .clipShape(RoundedRectangle(cornerRadius: 2))
                } action: {
                    let next = !osStore.isStartOpen
                    osStore.dismissAllFlyouts()
                    osStore.isStartOpen = next
                }

                // 検索ピルボタン
                Button {
                    let next = !osStore.isSearchOpen
                    osStore.dismissAllFlyouts()
                    osStore.isSearchOpen = next
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.caption.bold())
                            .foregroundColor(osStore.accentColor)
                        Text("検索")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .frame(width: osStore.screenSize.width > 640 ? 130 : 38, height: 34)
                    .background(
                        Capsule()
                            .fill(osStore.isDarkMode ? Color.white.opacity(0.1) : Color.white.opacity(0.75))
                            .overlay(Capsule().stroke(Color.primary.opacity(0.12), lineWidth: 1))
                    )
                }
                .buttonStyle(.plain)

                // ピン留めアプリ一覧
                let pinnedApps: [WinAppType] = [.explorer, .edge, .notepad, .terminal, .settings]
                ForEach(pinnedApps) { app in
                    let runningWins = osStore.windows.filter { $0.appType == app }
                    let isFocused = runningWins.contains { $0.id == osStore.activeWindowID && !$0.isMinimized }

                    WinTaskbarItemButton(
                        isActive: isFocused,
                        isRunning: !runningWins.isEmpty
                    ) {
                        Image(systemName: app.iconName)
                            .font(.system(size: 18))
                            .foregroundColor(app.iconColor)
                    } action: {
                        if let first = runningWins.first {
                            if first.id == osStore.activeWindowID && !first.isMinimized {
                                osStore.minimizeWindow(first.id)
                            } else {
                                osStore.focusWindow(first.id)
                            }
                        } else {
                            osStore.launchApp(app)
                        }
                    }
                }

                // ピン留め以外の起動中ウィンドウ
                ForEach(osStore.windows.filter { !pinnedApps.contains($0.appType) }) { win in
                    WinTaskbarItemButton(
                        isActive: win.id == osStore.activeWindowID && !win.isMinimized,
                        isRunning: true
                    ) {
                        Image(systemName: win.appType.iconName)
                            .font(.system(size: 18))
                            .foregroundColor(win.appType.iconColor)
                    } action: {
                        if win.id == osStore.activeWindowID && !win.isMinimized {
                            osStore.minimizeWindow(win.id)
                        } else {
                            osStore.focusWindow(win.id)
                        }
                    }
                }

                Spacer()

                // システムトレイ (Wi-Fi / 音量 / バッテリー)
                Button {
                    let next = !osStore.isActionCenterOpen
                    osStore.dismissAllFlyouts()
                    osStore.isActionCenterOpen = next
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: osStore.isAirplaneOn ? "airplane" : (osStore.isWifiOn ? "wifi" : "wifi.slash"))
                            .font(.caption)
                        Image(systemName: osStore.volume == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill")
                            .font(.caption)
                        Image(systemName: osStore.isBatterySaverOn ? "battery.75percent" : "battery.100percent")
                            .font(.caption)
                            .foregroundColor(osStore.isBatterySaverOn ? .orange : .primary)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(osStore.isActionCenterOpen ? Color.primary.opacity(0.1) : Color.clear)
                    )
                }
                .buttonStyle(.plain)

                // 時計 & 通知バッジ
                Button {
                    let next = !osStore.isCalendarOpen
                    osStore.dismissAllFlyouts()
                    osStore.isCalendarOpen = next
                } label: {
                    HStack(spacing: 6) {
                        VStack(alignment: .trailing, spacing: 1) {
                            Text(timeText)
                                .font(.caption2.bold())
                            Text(dateText)
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                        }

                        if !osStore.notifications.isEmpty {
                            ZStack {
                                Circle()
                                    .fill(osStore.accentColor)
                                    .frame(width: 16, height: 16)
                                Text("\(osStore.notifications.count)")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.white)
                            }
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(osStore.isCalendarOpen ? Color.primary.opacity(0.1) : Color.clear)
                    )
                }
                .buttonStyle(.plain)

                // デスクトップの表示スライバー
                Button {
                    osStore.showDesktop()
                } label: {
                    Rectangle()
                        .fill(Color.primary.opacity(0.18))
                        .frame(width: 6, height: 36)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.trailing, 4)
            }
            .padding(.leading, osStore.centerTaskbar ? 0 : 10)
        }
        .frame(height: 52)
    }
}

struct WinTaskbarItemButton<IconContent: View>: View {
    let isActive: Bool
    let isRunning: Bool
    @ViewBuilder let iconContent: () -> IconContent
    let action: () -> Void
    @EnvironmentObject var osStore: WindowsOSStore

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isActive ? Color.primary.opacity(0.12) : Color.clear)
                    .frame(width: 40, height: 40)

                iconContent()
                    .frame(width: 40, height: 40)

                if isRunning {
                    Capsule()
                        .fill(isActive ? osStore.accentColor : Color.secondary)
                        .frame(width: isActive ? 16 : 6, height: 3)
                        .padding(.bottom, 2)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

// ============================================================================
// MARK: - 7. スタートメニュー & 検索フライアウト
// ============================================================================

struct WinStartMenuFlyout: View {
    @EnvironmentObject var osStore: WindowsOSStore
    @State private var searchText: String = ""
    @State private var showAllApps: Bool = false

    var matchingApps: [WinAppType] {
        if searchText.isEmpty { return WinAppType.allCases }
        return WinAppType.allCases.filter { $0.rawValue.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        VStack(spacing: 0) {
            // 検索バー
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(osStore.accentColor)
                TextField("アプリ、設定、ドキュメントを検索", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.subheadline)
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(Color(.secondarySystemGroupedBackground))
                    .overlay(Capsule().stroke(Color.primary.opacity(0.15), lineWidth: 1))
            )
            .padding(.horizontal, 20)
            .padding(.top, 20)

            if showAllApps || !searchText.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(searchText.isEmpty ? "すべてのアプリ" : "検索結果")
                            .font(.subheadline.bold())
                        Spacer()
                        if searchText.isEmpty {
                            Button {
                                showAllApps = false
                            } label: {
                                Label("戻る", systemImage: "chevron.left")
                                    .font(.caption.bold())
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color.primary.opacity(0.08))
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 22)

                    ScrollView {
                        LazyVStack(spacing: 6) {
                            ForEach(matchingApps) { app in
                                Button {
                                    osStore.launchApp(app)
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: app.iconName)
                                            .font(.title3)
                                            .foregroundColor(app.iconColor)
                                            .frame(width: 28)
                                        Text(app.rawValue)
                                            .font(.subheadline)
                                        Spacer()
                                    }
                                    .padding(10)
                                    .background(Color.primary.opacity(0.04))
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                }
                .padding(.top, 16)
            } else {
                // ピン留め済みアプリグリッド
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("ピン留め済み")
                            .font(.subheadline.bold())
                        Spacer()
                        Button {
                            showAllApps = true
                        } label: {
                            HStack(spacing: 4) {
                                Text("すべてのアプリ")
                                Image(systemName: "chevron.right")
                            }
                            .font(.caption.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.primary.opacity(0.08))
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 22)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 12) {
                        ForEach(WinAppType.allCases) { app in
                            Button {
                                osStore.launchApp(app)
                            } label: {
                                VStack(spacing: 6) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(app.iconColor.opacity(0.16))
                                            .frame(width: 44, height: 44)
                                        Image(systemName: app.iconName)
                                            .font(.title3)
                                            .foregroundColor(app.iconColor)
                                    }
                                    Text(app.rawValue)
                                        .font(.caption2)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 18)
                }
                .padding(.top, 18)

                // おすすめセクション
                VStack(alignment: .leading, spacing: 10) {
                    Text("おすすめ")
                        .font(.subheadline.bold())
                        .padding(.horizontal, 22)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        WinRecommendedCard(title: "ようこそ.txt", subtitle: "最近追加 • デスクトップ", icon: "doc.text.fill", color: .blue) {
                            osStore.launchApp(.notepad, title: "ようこそ.txt - メモ帳")
                        }
                        WinRecommendedCard(title: "議事録_2026.txt", subtitle: "ドキュメント", icon: "doc.text.fill", color: .indigo) {
                            osStore.launchApp(.notepad, title: "議事録_2026.txt - メモ帳")
                        }
                        WinRecommendedCard(title: "パフォーマンス監視", subtitle: "タスク マネージャー", icon: "chart.xyaxis.line", color: .green) {
                            osStore.launchApp(.taskManager)
                        }
                        WinRecommendedCard(title: "テーマと壁紙", subtitle: "個人用設定", icon: "paintbrush.fill", color: .purple) {
                            osStore.launchApp(.settings)
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.top, 14)
            }

            Spacer()

            // ユーザー & 電源フッター
            HStack {
                Button {
                    osStore.executePowerAction("ロック")
                } label: {
                    HStack(spacing: 10) {
                        Circle()
                            .fill(osStore.accentColor)
                            .frame(width: 32, height: 32)
                            .overlay(Text("W").font(.subheadline.bold()).foregroundColor(.white))
                        Text("Windows ユーザー")
                            .font(.subheadline.weight(.medium))
                    }
                }
                .buttonStyle(.plain)

                Spacer()

                Menu {
                    Button {
                        osStore.executePowerAction("ロック")
                    } label: {
                        Label("ロック", systemImage: "lock")
                    }
                    Button {
                        osStore.executePowerAction("スリープ")
                    } label: {
                        Label("スリープ", systemImage: "moon")
                    }
                    Button {
                        osStore.executePowerAction("シャットダウン")
                    } label: {
                        Label("シャットダウン", systemImage: "power")
                    }
                    Button {
                        osStore.executePowerAction("再起動")
                    } label: {
                        Label("再起動", systemImage: "arrow.clockwise")
                    }
                } label: {
                    Image(systemName: "power")
                        .font(.body.bold())
                        .padding(8)
                        .background(Color.primary.opacity(0.08))
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(Color.primary.opacity(0.05))
        }
        .frame(width: min(520, osStore.screenSize.width - 24), height: min(560, osStore.screenSize.height - 90))
        .background(.ultraThickMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.25), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.28), radius: 22, x: 0, y: 12)
    }
}

struct WinRecommendedCard: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundColor(color)
                    .frame(width: 26)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.caption.bold())
                        .lineLimit(1)
                    Text(subtitle)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                Spacer()
            }
            .padding(8)
            .background(Color.primary.opacity(0.04))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct WinSearchFlyout: View {
    @EnvironmentObject var osStore: WindowsOSStore
    @State private var query: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(osStore.accentColor)
                TextField("ここに入力して検索...", text: $query)
                    .textFieldStyle(.plain)
            }
            .padding(12)
            .background(
                Capsule()
                    .fill(Color(.secondarySystemGroupedBackground))
                    .overlay(Capsule().stroke(osStore.accentColor, lineWidth: 1.5))
            )

            Text(query.isEmpty ? "トップ アプリ" : "ベスト マッチ")
                .font(.caption.bold())
                .foregroundColor(.secondary)

            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(WinAppType.allCases.filter { query.isEmpty || $0.rawValue.localizedCaseInsensitiveContains(query) }) { app in
                        Button {
                            osStore.launchApp(app)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: app.iconName)
                                    .font(.title3)
                                    .foregroundColor(app.iconColor)
                                    .frame(width: 26)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(app.rawValue)
                                        .font(.subheadline.weight(.medium))
                                    Text("Windows アプリケーション")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                            }
                            .padding(10)
                            .background(Color.primary.opacity(0.04))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(18)
        .frame(width: min(460, osStore.screenSize.width - 24), height: min(440, osStore.screenSize.height - 90))
        .background(.ultraThickMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.25), lineWidth: 1))
        .shadow(color: .black.opacity(0.25), radius: 20, x: 0, y: 10)
    }
}

// ============================================================================
// MARK: - 8. アクションセンター & カレンダー通知 & ウィジェット
// ============================================================================

struct WinActionCenterFlyout: View {
    @EnvironmentObject var osStore: WindowsOSStore

    let cols = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    var body: some View {
        VStack(spacing: 16) {
            LazyVGrid(columns: cols, spacing: 12) {
                WinQuickTile(title: "Wi-Fi", icon: "wifi", isOn: osStore.isWifiOn) {
                    osStore.isWifiOn.toggle()
                }
                WinQuickTile(title: "Bluetooth", icon: "wave.3.right", isOn: osStore.isBluetoothOn) {
                    osStore.isBluetoothOn.toggle()
                }
                WinQuickTile(title: "機内モード", icon: "airplane", isOn: osStore.isAirplaneOn) {
                    osStore.isAirplaneOn.toggle()
                    if osStore.isAirplaneOn { osStore.isWifiOn = false }
                }
                WinQuickTile(title: "バッテリー節約", icon: "leaf.fill", isOn: osStore.isBatterySaverOn) {
                    osStore.isBatterySaverOn.toggle()
                }
                WinQuickTile(title: "夜間モード", icon: "sun.haze.fill", isOn: osStore.isNightLightOn) {
                    osStore.isNightLightOn.toggle()
                }
                WinQuickTile(title: "ダークテーマ", icon: osStore.isDarkMode ? "moon.fill" : "sun.max.fill", isOn: osStore.isDarkMode) {
                    osStore.isDarkMode.toggle()
                    osStore.wallpaper = osStore.isDarkMode ? .bloomDark : .bloomLight
                }
            }

            Divider()

            HStack(spacing: 12) {
                Image(systemName: "sun.max.fill")
                Slider(value: $osStore.brightness, in: 0.25...1.0)
                    .tint(osStore.accentColor)
                Text("\(Int(osStore.brightness * 100))%")
                    .font(.caption2)
                    .frame(width: 34)
            }

            HStack(spacing: 12) {
                Image(systemName: osStore.volume == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill")
                Slider(value: $osStore.volume, in: 0.0...1.0)
                    .tint(osStore.accentColor)
                Text("\(Int(osStore.volume * 100))%")
                    .font(.caption2)
                    .frame(width: 34)
            }

            Divider()

            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "battery.100percent")
                        .foregroundColor(.green)
                    Text("98%")
                        .font(.caption.bold())
                }
                Spacer()
                Button {
                    osStore.launchApp(.settings)
                } label: {
                    Image(systemName: "gearshape.fill")
                }
                .buttonStyle(.plain)
            }
        }
        .padding(18)
        .frame(width: min(340, osStore.screenSize.width - 24))
        .background(.ultraThickMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.25), lineWidth: 1))
        .shadow(color: .black.opacity(0.25), radius: 20, x: 0, y: 10)
    }
}

struct WinQuickTile: View {
    let title: String
    let icon: String
    let isOn: Bool
    let action: () -> Void
    @EnvironmentObject var osStore: WindowsOSStore

    var body: some View {
        VStack(spacing: 6) {
            Button(action: action) {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isOn ? osStore.accentColor : Color.primary.opacity(0.08))
                    .frame(height: 46)
                    .overlay(
                        Image(systemName: icon)
                            .font(.subheadline.bold())
                            .foregroundColor(isOn ? .white : .primary)
                    )
            }
            .buttonStyle(.plain)

            Text(title)
                .font(.caption2.weight(.medium))
                .lineLimit(1)
        }
    }
}

struct WinCalendarNotificationFlyout: View {
    @EnvironmentObject var osStore: WindowsOSStore

    private var dateHeader: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "yyyy年M月d日 EEEE"
        return f.string(from: osStore.now)
    }

    var body: some View {
        VStack(spacing: 12) {
            // 通知エリア
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("通知")
                        .font(.subheadline.bold())
                    Spacer()
                    if !osStore.notifications.isEmpty {
                        Button("すべてクリア") {
                            withAnimation {
                                osStore.notifications.removeAll()
                            }
                        }
                        .font(.caption2.bold())
                        .foregroundColor(osStore.accentColor)
                        .buttonStyle(.plain)
                    }
                }

                if osStore.notifications.isEmpty {
                    Text("新しい通知はありません")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 70)
                } else {
                    ScrollView {
                        VStack(spacing: 8) {
                            ForEach(osStore.notifications) { note in
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(note.appTitle)
                                            .font(.caption2.bold())
                                            .foregroundColor(osStore.accentColor)
                                        Spacer()
                                        Button {
                                            osStore.notifications.removeAll { $0.id == note.id }
                                        } label: {
                                            Image(systemName: "xmark")
                                                .font(.caption2)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    Text(note.headline)
                                        .font(.caption.bold())
                                    Text(note.bodyText)
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                                .padding(10)
                                .background(Color.primary.opacity(0.06))
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                        }
                    }
                    .frame(maxHeight: 160)
                }
            }
            .padding(14)
            .background(.ultraThickMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.25), lineWidth: 1))

            // カレンダーエリア
            VStack(alignment: .leading, spacing: 10) {
                Text(dateHeader)
                    .font(.subheadline.bold())

                Divider()

                let weekdays = ["日", "月", "火", "水", "木", "金", "土"]
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 6) {
                    ForEach(weekdays, id: \.self) { wd in
                        Text(wd)
                            .font(.caption2.bold())
                            .foregroundColor(.secondary)
                    }

                    ForEach(1...31, id: \.self) { day in
                        let isToday = day == Calendar.current.component(.day, from: osStore.now)
                        Text("\(day)")
                            .font(.caption2.weight(isToday ? .bold : .regular))
                            .foregroundColor(isToday ? .white : .primary)
                            .frame(width: 26, height: 26)
                            .background(Circle().fill(isToday ? osStore.accentColor : Color.clear))
                    }
                }
            }
            .padding(14)
            .background(.ultraThickMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.25), lineWidth: 1))
        }
        .frame(width: min(330, osStore.screenSize.width - 24))
        .shadow(color: .black.opacity(0.25), radius: 20, x: 0, y: 10)
    }
}

struct WinWidgetsFlyout: View {
    @EnvironmentObject var osStore: WindowsOSStore

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("ウィジェット")
                    .font(.headline)
                Spacer()
                Text(osStore.now, style: .time)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            // 天気カード
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "sun.max.fill")
                        .font(.title)
                        .foregroundColor(.orange)
                    VStack(alignment: .leading) {
                        Text("愛知県 半田市")
                            .font(.subheadline.bold())
                        Text("14°C • 晴れ")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                HStack(spacing: 8) {
                    ForEach(["15時 15°", "18時 11°", "21時 8°"], id: \.self) { item in
                        Text(item)
                            .font(.caption2)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(Color.primary.opacity(0.06))
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(14)
            .background(Color.primary.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            // リソースモニターカード
            VStack(alignment: .leading, spacing: 8) {
                Text("システム パフォーマンス")
                    .font(.subheadline.bold())
                HStack {
                    VStack(alignment: .leading) {
                        Text("CPU")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Text("\(Int(osStore.cpuHistory.last ?? 12))%")
                            .font(.headline)
                            .foregroundColor(osStore.accentColor)
                    }
                    Spacer()
                    VStack(alignment: .leading) {
                        Text("メモリ")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Text("\(Int(osStore.memoryPercent))%")
                            .font(.headline)
                            .foregroundColor(.purple)
                    }
                    Spacer()
                    Button("詳細") {
                        osStore.launchApp(.taskManager)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(osStore.accentColor)
                }
            }
            .padding(14)
            .background(Color.primary.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            Spacer()
        }
        .padding(18)
        .frame(width: min(350, osStore.screenSize.width - 24), height: min(460, osStore.screenSize.height - 90))
        .background(.ultraThickMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.25), lineWidth: 1))
        .shadow(color: .black.opacity(0.25), radius: 20, x: 0, y: 10)
    }
}

// ============================================================================
// MARK: - 9. ロック画面 & シャットダウンオーバーレイ
// ============================================================================

struct WinLockScreenOverlay: View {
    @EnvironmentObject var osStore: WindowsOSStore
    @State private var pinCode: String = ""

    private var clockStr: String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: osStore.now)
    }

    private var dateStr: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "M月d日 EEEE"
        return f.string(from: osStore.now)
    }

    var body: some View {
        ZStack {
            WinWallpaperBackground(theme: osStore.wallpaper)
                .ignoresSafeArea()

            Rectangle()
                .fill(.ultraThinMaterial)
                .ignoresSafeArea()

            VStack(spacing: 24) {
                VStack(spacing: 4) {
                    Text(clockStr)
                        .font(.system(size: 68, weight: .bold))
                        .foregroundColor(.white)
                    Text(dateStr)
                        .font(.title3.weight(.medium))
                        .foregroundColor(.white.opacity(0.9))
                }
                .padding(.top, 44)

                Spacer()

                VStack(spacing: 16) {
                    Circle()
                        .fill(osStore.accentColor)
                        .frame(width: 84, height: 84)
                        .overlay(
                            Image(systemName: "person.fill")
                                .font(.system(size: 36))
                                .foregroundColor(.white)
                        )
                        .shadow(radius: 10)

                    Text("Windows ユーザー")
                        .font(.title3.bold())
                        .foregroundColor(.white)

                    HStack {
                        SecureField("PIN を入力 (空欄でサインイン可)", text: $pinCode)
                            .textFieldStyle(.plain)
                            .foregroundColor(.white)
                            .onSubmit {
                                osStore.isLocked = false
                            }

                        Button {
                            osStore.isLocked = false
                        } label: {
                            Image(systemName: "arrow.right")
                                .foregroundColor(.white)
                                .padding(8)
                                .background(Circle().fill(osStore.accentColor))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .frame(width: 280)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.black.opacity(0.45))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.4), lineWidth: 1))
                    )
                }

                Spacer()
            }
        }
    }
}

struct WinPowerOverlay: View {
    let message: String
    @EnvironmentObject var osStore: WindowsOSStore

    var body: some View {
        ZStack {
            Color(red: 0.0, green: 0.35, blue: 0.68)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(1.4)

                Text(message)
                    .font(.headline)
                    .foregroundColor(.white)
            }
        }
        .onTapGesture {
            if message.contains("再起動") {
                osStore.powerStatusMessage = nil
                osStore.isLocked = true
            }
        }
    }
}

// ============================================================================
// MARK: - 10. ウィンドウフレームコンテナ
// ============================================================================

struct WinWindowFrameView: View {
    @Binding var window: WinWindow
    @EnvironmentObject var osStore: WindowsOSStore

    @State private var dragOffset: CGSize = .zero
    @State private var resizeDelta: CGSize = .zero

    var isFocused: Bool {
        osStore.activeWindowID == window.id
    }

    var currentWidth: CGFloat {
        max(290, window.size.width + resizeDelta.width)
    }

    var currentHeight: CGFloat {
        max(240, window.size.height + resizeDelta.height)
    }

    var body: some View {
        VStack(spacing: 0) {
            // タイトルバー
            HStack(spacing: 10) {
                Image(systemName: window.appType.iconName)
                    .font(.subheadline)
                    .foregroundColor(window.appType.iconColor)

                Text(window.title)
                    .font(.caption.weight(isFocused ? .bold : .regular))
                    .lineLimit(1)

                Spacer()

                // キャプションボタン群
                HStack(spacing: 0) {
                    Button {
                        osStore.minimizeWindow(window.id)
                    } label: {
                        Image(systemName: "minus")
                            .font(.caption.bold())
                            .frame(width: 40, height: 34)
                    }
                    .buttonStyle(.plain)

                    Button {
                        osStore.toggleMaximize(window.id)
                    } label: {
                        Image(systemName: window.isMaximized ? "square.on.square" : "square")
                            .font(.caption.bold())
                            .frame(width: 40, height: 34)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button("左半分にスナップ") { osStore.snapWindow(window.id, toLeft: true) }
                        Button("右半分にスナップ") { osStore.snapWindow(window.id, toLeft: false) }
                        Button("最大化") { osStore.toggleMaximize(window.id) }
                    }

                    Button {
                        osStore.closeWindow(window.id)
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption.bold())
                            .foregroundColor(.red)
                            .frame(width: 42, height: 34)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.leading, 12)
            .frame(height: 36)
            .background(isFocused ? Color.primary.opacity(0.05) : Color.primary.opacity(0.02))
            .contentShape(Rectangle())
            .onTapGesture(count: 2) {
                osStore.toggleMaximize(window.id)
            }
            .gesture(
                DragGesture()
                    .onChanged { val in
                        if !isFocused {
                            osStore.focusWindow(window.id)
                        }
                        if !window.isMaximized {
                            dragOffset = val.translation
                        }
                    }
                    .onEnded { val in
                        if !window.isMaximized {
                            let maxX = max(0, osStore.screenSize.width - 80)
                            let maxY = max(0, osStore.screenSize.height - 90)
                            window.position.x = max(-currentWidth + 80, min(maxX, window.position.x + val.translation.width))
                            window.position.y = max(0, min(maxY, window.position.y + val.translation.height))
                        }
                        dragOffset = .zero
                    }
            )

            Divider()

            // アプリコンテンツ領域
            ZStack(alignment: .bottomTrailing) {
                WinAppContentRouter(window: $window)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                // リサイズハンドル
                if !window.isMaximized {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                        .padding(6)
                        .background(Color.primary.opacity(0.06))
                        .clipShape(Circle())
                        .padding(4)
                        .gesture(
                            DragGesture()
                                .onChanged { val in
                                    resizeDelta = val.translation
                                }
                                .onEnded { val in
                                    window.size.width = max(290, window.size.width + val.translation.width)
                                    window.size.height = max(240, window.size.height + val.translation.height)
                                    resizeDelta = .zero
                                }
                        )
                }
            }
        }
        .frame(width: currentWidth, height: currentHeight)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: window.isMaximized ? 0 : 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: window.isMaximized ? 0 : 14, style: .continuous)
                .stroke(isFocused ? Color.primary.opacity(0.25) : Color.primary.opacity(0.1), lineWidth: 1)
        )
        .shadow(color: .black.opacity(isFocused ? 0.3 : 0.14), radius: isFocused ? 20 : 10, x: 0, y: 10)
        .offset(
            x: window.position.x + dragOffset.width,
            y: window.position.y + dragOffset.height
        )
        .simultaneousGesture(
            TapGesture().onEnded {
                if !isFocused {
                    osStore.focusWindow(window.id)
                }
            }
        )
    }
}

// ============================================================================
// MARK: - 11. 内蔵アプリケーション群
// ============================================================================

struct WinAppContentRouter: View {
    @Binding var window: WinWindow

    var body: some View {
        switch window.appType {
        case .explorer:
            WinExplorerAppView()
        case .edge:
            WinEdgeAppView(windowTitle: $window.title)
        case .notepad:
            WinNotepadAppView(window: $window)
        case .calculator:
            WinCalculatorAppView()
        case .terminal:
            WinTerminalAppView()
        case .settings:
            WinSettingsAppView()
        case .paint:
            WinPaintAppView()
        case .taskManager:
            WinTaskManagerAppView()
        case .store:
            WinStoreAppView()
        case .photos:
            WinPhotosAppView()
        }
    }
}

// ----------------------------------------------------------------------------
// 11-1. エクスプローラー (永続化ファイルシステム対応)
// ----------------------------------------------------------------------------
struct WinExplorerAppView: View {
    @EnvironmentObject var osStore: WindowsOSStore
    @State private var selectedFolderIndex: Int = 0
    @State private var selectedFileID: UUID? = nil

    var currentFolder: WinFileNode? {
        guard osStore.fileSystem.indices.contains(selectedFolderIndex) else { return nil }
        return osStore.fileSystem[selectedFolderIndex]
    }

    var body: some View {
        VStack(spacing: 0) {
            // コマンドバー
            HStack(spacing: 14) {
                Button {
                    createNewDocument()
                } label: {
                    Label("新規作成", systemImage: "plus.circle.fill")
                        .font(.caption.bold())
                }
                .buttonStyle(.plain)

                Divider().frame(height: 16)

                Button {
                    openSelectedFile()
                } label: {
                    Label("開く", systemImage: "arrow.up.right.square")
                        .font(.caption)
                }
                .buttonStyle(.plain)
                .disabled(selectedFileID == nil)

                Button {
                    deleteSelectedFile()
                } label: {
                    Label("削除", systemImage: "trash")
                        .font(.caption)
                        .foregroundColor(selectedFileID != nil ? .red : .secondary)
                }
                .buttonStyle(.plain)
                .disabled(selectedFileID == nil)

                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Color(.secondarySystemGroupedBackground))

            Divider()

            // アドレスバー
            HStack(spacing: 8) {
                Image(systemName: "desktopcomputer")
                    .font(.caption)
                Text("PC > \(currentFolder?.name ?? "")")
                    .font(.caption)
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.primary.opacity(0.03))

            Divider()

            HStack(spacing: 0) {
                // サイドバー
                VStack(alignment: .leading, spacing: 4) {
                    Text("クイック アクセス")
                        .font(.caption2.bold())
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.top, 8)

                    ForEach(osStore.fileSystem.indices, id: \.self) { idx in
                        let folder = osStore.fileSystem[idx]
                        Button {
                            selectedFolderIndex = idx
                            selectedFileID = nil
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "folder.fill")
                                    .foregroundColor(osStore.accentColor)
                                Text(folder.name)
                                    .font(.caption)
                                Spacer()
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 7)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(selectedFolderIndex == idx ? osStore.accentColor.opacity(0.16) : Color.clear)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }
                .frame(width: 145)
                .padding(.horizontal, 6)
                .background(Color(.secondarySystemGroupedBackground))

                Divider()

                // ファイル一覧
                ScrollView {
                    LazyVStack(spacing: 4) {
                        if let children = currentFolder?.children {
                            if children.isEmpty {
                                Text("このフォルダーは空です")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .padding(.top, 40)
                            } else {
                                ForEach(children) { file in
                                    HStack(spacing: 10) {
                                        Image(systemName: file.isReadOnly ? "lock.doc.fill" : "doc.text.fill")
                                            .foregroundColor(file.isReadOnly ? .cyan : .blue)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(file.name)
                                                .font(.caption.weight(.medium))
                                            Text(file.updatedAt, style: .date)
                                                .font(.system(size: 10))
                                                .foregroundColor(.secondary)
                                        }
                                        Spacer()
                                        if file.isReadOnly {
                                            Text("読み取り専用")
                                                .font(.system(size: 9, weight: .bold))
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.cyan.opacity(0.18))
                                                .foregroundColor(.cyan)
                                                .clipShape(Capsule())
                                        }
                                    }
                                    .padding(10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(selectedFileID == file.id ? osStore.accentColor.opacity(0.18) : Color.clear)
                                    )
                                    .contentShape(Rectangle())
                                    .onTapGesture(count: 2) {
                                        osStore.launchApp(.notepad, title: "\(file.name) - メモ帳", fileID: file.id)
                                    }
                                    .onTapGesture(count: 1) {
                                        selectedFileID = file.id
                                    }
                                }
                            }
                        }
                    }
                    .padding(8)
                }
            }
        }
    }

    private func createNewDocument() {
        guard osStore.fileSystem.indices.contains(selectedFolderIndex) else { return }
        let nextNum = osStore.fileSystem[selectedFolderIndex].children.count + 1
        let newFile = WinFileNode(
            name: "新しいドキュメント \(nextNum).txt",
            content: "ここにテキストを入力してください。"
        )
        osStore.fileSystem[selectedFolderIndex].children.append(newFile)
        osStore.saveFileSystem()
        selectedFileID = newFile.id
    }

    private func openSelectedFile() {
        guard let file = osStore.findFile(by: selectedFileID) else { return }
        osStore.launchApp(.notepad, title: "\(file.name) - メモ帳", fileID: file.id)
    }

    private func deleteSelectedFile() {
        guard let id = selectedFileID,
              osStore.fileSystem.indices.contains(selectedFolderIndex) else { return }
        osStore.fileSystem[selectedFolderIndex].children.removeAll { $0.id == id }
        osStore.saveFileSystem()
        selectedFileID = nil
    }
}

// ----------------------------------------------------------------------------
// 11-2. Microsoft Edge
// ----------------------------------------------------------------------------
struct WinEdgeAppView: View {
    @Binding var windowTitle: String
    @EnvironmentObject var osStore: WindowsOSStore
    @State private var addressText: String = "https://www.bing.com"
    @State private var queryText: String = ""
    @State private var isShowingResults: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button {
                    isShowingResults = false
                    addressText = "https://www.bing.com"
                } label: {
                    Image(systemName: "house")
                }
                .buttonStyle(.plain)

                HStack {
                    Image(systemName: "lock.fill")
                        .font(.caption2)
                        .foregroundColor(.green)
                    TextField("検索または Web アドレスを入力", text: $addressText)
                        .textFieldStyle(.plain)
                        .font(.caption)
                        .onSubmit {
                            performSearch(addressText)
                        }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(Color(.secondarySystemGroupedBackground)))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.primary.opacity(0.03))

            Divider()

            ScrollView {
                if !isShowingResults {
                    VStack(spacing: 24) {
                        HStack(spacing: 8) {
                            Image(systemName: "globe")
                                .font(.title)
                                .foregroundColor(WinAppType.edge.iconColor)
                            Text("Microsoft Bing")
                                .font(.title2.bold())
                        }
                        .padding(.top, 36)

                        HStack {
                            Image(systemName: "magnifyingglass")
                                .foregroundColor(.secondary)
                            TextField("Web を検索...", text: $queryText)
                                .textFieldStyle(.plain)
                                .onSubmit {
                                    performSearch(queryText)
                                }
                        }
                        .padding(12)
                        .frame(maxWidth: 440)
                        .background(
                            Capsule()
                                .fill(Color(.secondarySystemGroupedBackground))
                                .overlay(Capsule().stroke(Color.primary.opacity(0.15), lineWidth: 1))
                        )
                        .padding(.horizontal, 20)

                        HStack(spacing: 20) {
                            Button {
                                performSearch("SwiftUI ドキュメント")
                            } label: {
                                VStack(spacing: 6) {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color.orange.opacity(0.16))
                                        .frame(width: 48, height: 48)
                                        .overlay(Image(systemName: "swift").foregroundColor(.orange))
                                    Text("SwiftUI")
                                        .font(.caption2)
                                }
                            }
                            .buttonStyle(.plain)

                            Button {
                                performSearch("Windows 11 最新情報")
                            } label: {
                                VStack(spacing: 6) {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color.blue.opacity(0.16))
                                        .frame(width: 48, height: 48)
                                        .overlay(Image(systemName: "desktopcomputer").foregroundColor(.blue))
                                    Text("Windows 11")
                                        .font(.caption2)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(maxWidth: .infinity)
                } else {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("「\(addressText)」の検索結果")
                            .font(.headline)

                        ForEach(1...4, id: \.self) { idx in
                            VStack(alignment: .leading, spacing: 4) {
                                Text("https://learn.microsoft.com/ja-jp/article-\(idx)")
                                    .font(.caption2)
                                    .foregroundColor(.green)
                                Text("\(addressText) に関する技術ガイド #\(idx)")
                                    .font(.subheadline.bold())
                                    .foregroundColor(osStore.accentColor)
                                Text("Windows 11 環境上の Microsoft Edge プレビューで生成された検索結果カードです。")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(.secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                    .padding(16)
                }
            }
        }
    }

    private func performSearch(_ text: String) {
        guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        addressText = text
        isShowingResults = true
        windowTitle = "\(text) - Microsoft Edge"
    }
}

// ----------------------------------------------------------------------------
// 11-3. メモ帳 (ファイル保存連携対応)
// ----------------------------------------------------------------------------
struct WinNotepadAppView: View {
    @Binding var window: WinWindow
    @EnvironmentObject var osStore: WindowsOSStore
    @State private var fileName: String = "無題.txt"
    @State private var bodyText: String = "Windows 11 メモ帳へようこそ。\n\n自由に入力・編集ができます。"
    @State private var isReadOnly: Bool = false
    @State private var savedToast: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                TextField("ファイル名", text: $fileName)
                    .textFieldStyle(.roundedBorder)
                    .font(.caption)
                    .frame(maxWidth: 200)
                    .disabled(isReadOnly)

                Spacer()

                if !isReadOnly {
                    Button {
                        saveDocument()
                    } label: {
                        Label("保存", systemImage: "square.and.arrow.down")
                            .font(.caption.bold())
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(osStore.accentColor)
                } else {
                    Text("読み取り専用")
                        .font(.caption2.bold())
                        .foregroundColor(.cyan)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(.secondarySystemGroupedBackground))

            Divider()

            TextEditor(text: $bodyText)
                .font(.system(size: 14, design: .monospaced))
                .padding(8)
                .disabled(isReadOnly)

            Divider()

            HStack {
                Text("\(bodyText.count) 文字")
                Spacer()
                Text("UTF-8")
            }
            .font(.caption2)
            .foregroundColor(.secondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(Color(.secondarySystemGroupedBackground))
        }
        .overlay(alignment: .top) {
            if savedToast {
                Text("保存しました")
                    .font(.caption.bold())
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Color.green)
                    .foregroundColor(.white)
                    .clipShape(Capsule())
                    .padding(.top, 44)
            }
        }
        .onAppear {
            if let file = osStore.findFile(by: window.associatedFileID) {
                fileName = file.name
                bodyText = file.content
                isReadOnly = file.isReadOnly
            }
        }
    }

    private func saveDocument() {
        window.title = "\(fileName) - メモ帳"
        if let fileID = window.associatedFileID {
            osStore.updateFileContent(id: fileID, newTitle: fileName, newContent: bodyText)
        } else if !osStore.fileSystem.isEmpty {
            let newNode = WinFileNode(name: fileName, content: bodyText)
            osStore.fileSystem[0].children.append(newNode)
            window.associatedFileID = newNode.id
            osStore.saveFileSystem()
        }

        withAnimation { savedToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            withAnimation { savedToast = false }
        }
    }
}

// ----------------------------------------------------------------------------
// 11-4. 電卓
// ----------------------------------------------------------------------------
struct WinCalculatorAppView: View {
    @EnvironmentObject var osStore: WindowsOSStore
    @State private var display: String = "0"
    @State private var storedValue: Double? = nil
    @State private var activeOp: String? = nil
    @State private var resetNext: Bool = false

    let keypad: [[String]] = [
        ["C", "CE", "⌫", "÷"],
        ["7", "8", "9", "×"],
        ["4", "5", "6", "-"],
        ["1", "2", "3", "+"],
        ["+/-", "0", ".", "="]
    ]

    var body: some View {
        VStack(spacing: 8) {
            VStack(alignment: .trailing, spacing: 4) {
                Text(storedValue != nil && activeOp != nil ? "\(formatNum(storedValue!)) \(activeOp!)" : " ")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text(display)
                    .font(.system(size: 36, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.horizontal, 16)
            .padding(.top, 12)

            VStack(spacing: 6) {
                ForEach(keypad, id: \.self) { row in
                    HStack(spacing: 6) {
                        ForEach(row, id: \.self) { key in
                            Button {
                                pressKey(key)
                            } label: {
                                Text(key)
                                    .font(.headline)
                                    .foregroundColor(key == "=" ? .white : .primary)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(key == "=" ? osStore.accentColor : Color(.secondarySystemGroupedBackground))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(10)
        }
    }

    private func pressKey(_ key: String) {
        switch key {
        case "0"..."9":
            if display == "0" || resetNext {
                display = key
                resetNext = false
            } else {
                display += key
            }
        case ".":
            if resetNext {
                display = "0."
                resetNext = false
            } else if !display.contains(".") {
                display += "."
            }
        case "C":
            display = "0"
            storedValue = nil
            activeOp = nil
        case "CE":
            display = "0"
        case "⌫":
            display = display.count > 1 ? String(display.dropLast()) : "0"
        case "+/-":
            if let val = Double(display) { display = formatNum(-val) }
        case "+", "-", "×", "÷":
            storedValue = Double(display)
            activeOp = key
            resetNext = true
        case "=":
            guard let lhs = storedValue, let op = activeOp, let rhs = Double(display) else { return }
            let res: Double
            switch op {
            case "+": res = lhs + rhs
            case "-": res = lhs - rhs
            case "×": res = lhs * rhs
            case "÷": res = rhs != 0 ? lhs / rhs : 0
            default: res = rhs
            }
            display = formatNum(res)
            storedValue = nil
            activeOp = nil
            resetNext = true
        default:
            break
        }
    }

    private func formatNum(_ val: Double) -> String {
        if val.truncatingRemainder(dividingBy: 1) == 0 && abs(val) < 1e12 {
            return String(Int(val))
        }
        return String(format: "%.6g", val)
    }
}

// ----------------------------------------------------------------------------
// 11-5. Windows ターミナル
// ----------------------------------------------------------------------------
struct WinTerminalAppView: View {
    @EnvironmentObject var osStore: WindowsOSStore
    @State private var lines: [String] = [
        "Windows PowerShell",
        "Copyright (C) Microsoft Corporation. All rights reserved.",
        "'help' と入力するとコマンド一覧を表示します。",
        ""
    ]
    @State private var inputCmd: String = ""

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(.green)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    HStack(spacing: 6) {
                        Text("PS C:\\Users\\WinUser>")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(.cyan)

                        TextField("", text: $inputCmd)
                            .textFieldStyle(.plain)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(.white)
                            .onSubmit {
                                runCommand()
                            }
                    }
                }
                .padding(12)
            }
        }
        .background(Color.black)
    }

    private func runCommand() {
        let raw = inputCmd.trimmingCharacters(in: .whitespacesAndNewlines)
        lines.append("PS C:\\Users\\WinUser> \(inputCmd)")
        inputCmd = ""
        guard !raw.isEmpty else { return }

        switch raw.lowercased() {
        case "help":
            lines.append("コマンド一覧: dir, systeminfo, date, cls, calc, notepad")
        case "cls", "clear":
            lines.removeAll()
        case "dir", "ls":
            for file in osStore.fileSystem.first?.children ?? [] {
                lines.append("  -a----   \(file.name)")
            }
        case "systeminfo":
            lines.append("OS: Microsoft Windows 11 Pro (SwiftUI)")
            lines.append("CPU 使用率: \(Int(osStore.cpuHistory.last ?? 10))%")
            lines.append("メモリ使用率: \(Int(osStore.memoryPercent))%")
        case "date":
            let f = DateFormatter()
            f.dateStyle = .medium
            f.timeStyle = .medium
            lines.append(f.string(from: Date()))
        case "calc":
            osStore.launchApp(.calculator)
            lines.append("電卓を起動しました。")
        case "notepad":
            osStore.launchApp(.notepad)
            lines.append("メモ帳を起動しました。")
        default:
            lines.append("'\(raw)' は認識されないコマンドです。")
        }
        lines.append("")
    }
}

// ----------------------------------------------------------------------------
// 11-6. Windows 設定
// ----------------------------------------------------------------------------
struct WinSettingsAppView: View {
    @EnvironmentObject var osStore: WindowsOSStore
    @State private var selectedTab: String = "個人用設定"

    let palette: [Color] = [
        Color(red: 0.0, green: 0.47, blue: 0.84),
        Color(red: 0.88, green: 0.15, blue: 0.35),
        Color(red: 0.10, green: 0.65, blue: 0.45),
        Color(red: 0.55, green: 0.25, blue: 0.85),
        Color(red: 0.90, green: 0.45, blue: 0.10)
    ]

    var body: some View {
        VStack(spacing: 0) {
            Picker("カテゴリ", selection: $selectedTab) {
                Text("個人用設定").tag("個人用設定")
                Text("システム").tag("システム")
                Text("情報").tag("情報")
            }
            .pickerStyle(.segmented)
            .padding(12)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if selectedTab == "個人用設定" {
                        Text("背景とテーマ")
                            .font(.headline)

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                            ForEach(WinWallpaper.allCases) { wp in
                                Button {
                                    osStore.wallpaper = wp
                                    if wp == .bloomDark { osStore.isDarkMode = true }
                                    if wp == .bloomLight { osStore.isDarkMode = false }
                                } label: {
                                    VStack(alignment: .leading, spacing: 6) {
                                        LinearGradient(colors: wp.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                                            .frame(height: 64)
                                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                    .stroke(osStore.wallpaper == wp ? osStore.accentColor : Color.clear, lineWidth: 3)
                                            )
                                        Text(wp.rawValue)
                                            .font(.caption2)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Toggle("ダーク モード", isOn: $osStore.isDarkMode)
                            .padding(12)
                            .background(Color(.secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                        Toggle("タスクバーを中央揃えにする", isOn: $osStore.centerTaskbar)
                            .padding(12)
                            .background(Color(.secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                        VStack(alignment: .leading, spacing: 8) {
                            Text("アクセント カラー")
                                .font(.subheadline.bold())
                            HStack(spacing: 12) {
                                ForEach(palette, id: \.self) { color in
                                    Circle()
                                        .fill(color)
                                        .frame(width: 28, height: 28)
                                        .overlay(
                                            Circle().stroke(Color.white, lineWidth: osStore.accentColor == color ? 3 : 0)
                                        )
                                        .onTapGesture {
                                            osStore.accentColor = color
                                        }
                                }
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    } else if selectedTab == "システム" {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("画面の明るさ")
                                .font(.subheadline.bold())
                            Slider(value: $osStore.brightness, in: 0.25...1.0)
                            Toggle("夜間モード", isOn: $osStore.isNightLightOn)
                        }
                        .padding(14)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    } else {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Windows 11 Pro シミュレーター")
                                .font(.headline)
                            Text("バージョン: 26H2 (SwiftUI Build)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("デバイス名: WIN11-SWIFTUI-PC")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
                .padding(16)
            }
        }
    }
}

// ----------------------------------------------------------------------------
// 11-7. ペイント
// ----------------------------------------------------------------------------
struct WinStroke: Identifiable {
    let id = UUID()
    var points: [CGPoint]
    var color: Color
    var width: CGFloat
}

struct WinPaintAppView: View {
    @State private var strokes: [WinStroke] = []
    @State private var activeStroke: WinStroke? = nil
    @State private var brushColor: Color = .blue
    @State private var brushSize: CGFloat = 4.0

    let colors: [Color] = [.black, .red, .blue, .green, .orange, .purple]

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button("クリア") {
                    strokes.removeAll()
                }
                .buttonStyle(.bordered)

                HStack(spacing: 8) {
                    ForEach(colors, id: \.self) { c in
                        Circle()
                            .fill(c)
                            .frame(width: 22, height: 22)
                            .overlay(Circle().stroke(Color.primary, lineWidth: brushColor == c ? 2 : 0))
                            .onTapGesture { brushColor = c }
                    }
                }

                Spacer()

                Slider(value: $brushSize, in: 1...16)
                    .frame(width: 90)
            }
            .padding(10)
            .background(Color(.secondarySystemGroupedBackground))

            Divider()

            ZStack {
                Color.white
                Canvas { ctx, _ in
                    for s in strokes {
                        var path = Path()
                        if let first = s.points.first {
                            path.move(to: first)
                            for pt in s.points.dropFirst() { path.addLine(to: pt) }
                        }
                        ctx.stroke(path, with: .color(s.color), lineWidth: s.width)
                    }
                    if let cur = activeStroke {
                        var path = Path()
                        if let first = cur.points.first {
                            path.move(to: first)
                            for pt in cur.points.dropFirst() { path.addLine(to: pt) }
                        }
                        ctx.stroke(path, with: .color(cur.color), lineWidth: cur.width)
                    }
                }
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { val in
                            if activeStroke == nil {
                                activeStroke = WinStroke(points: [val.location], color: brushColor, width: brushSize)
                            } else {
                                activeStroke?.points.append(val.location)
                            }
                        }
                        .onEnded { _ in
                            if let finished = activeStroke {
                                strokes.append(finished)
                                activeStroke = nil
                            }
                        }
                )
            }
        }
    }
}

// ----------------------------------------------------------------------------
// 11-8. タスク マネージャー
// ----------------------------------------------------------------------------
struct WinTaskManagerAppView: View {
    @EnvironmentObject var osStore: WindowsOSStore
    @State private var tab: Int = 0

    var body: some View {
        VStack(spacing: 0) {
            Picker("", selection: $tab) {
                Text("プロセス").tag(0)
                Text("パフォーマンス").tag(1)
            }
            .pickerStyle(.segmented)
            .padding(10)

            Divider()

            if tab == 0 {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(osStore.windows) { win in
                            HStack {
                                Image(systemName: win.appType.iconName)
                                    .foregroundColor(win.appType.iconColor)
                                Text(win.title)
                                    .font(.caption.weight(.medium))
                                Spacer()
                                Button("終了") {
                                    osStore.closeWindow(win.id)
                                }
                                .font(.caption2)
                                .buttonStyle(.bordered)
                            }
                            .padding(10)
                            .background(Color(.secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                    .padding(12)
                }
            } else {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("CPU 使用率")
                                .font(.subheadline.bold())
                            Spacer()
                            Text("\(Int(osStore.cpuHistory.last ?? 10))%")
                                .font(.headline)
                                .foregroundColor(osStore.accentColor)
                        }

                        GeometryReader { geo in
                            Path { path in
                                let stepX = geo.size.width / CGFloat(max(1, osStore.cpuHistory.count - 1))
                                for (i, val) in osStore.cpuHistory.enumerated() {
                                    let x = CGFloat(i) * stepX
                                    let y = geo.size.height * (1.0 - CGFloat(val / 100.0))
                                    if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
                                    else { path.addLine(to: CGPoint(x: x, y: y)) }
                                }
                            }
                            .stroke(osStore.accentColor, lineWidth: 2)
                        }
                        .frame(height: 100)
                        .background(osStore.accentColor.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("メモリ")
                                .font(.subheadline.bold())
                            Spacer()
                            Text("\(Int(osStore.memoryPercent))%")
                                .font(.subheadline.bold())
                        }
                        ProgressView(value: osStore.memoryPercent, total: 100)
                            .tint(.purple)
                    }

                    Spacer()
                }
                .padding(16)
            }
        }
    }
}

// ----------------------------------------------------------------------------
// 11-9. Microsoft Store & フォト
// ----------------------------------------------------------------------------
struct WinStoreAppView: View {
    @EnvironmentObject var osStore: WindowsOSStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(LinearGradient(colors: [.blue, .indigo], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(height: 120)
                    .overlay(
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Microsoft Store")
                                .font(.title2.bold())
                                .foregroundColor(.white)
                            Text("必須アプリをワンタップで起動")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.85))
                        }
                        .padding(18),
                        alignment: .leading
                    )

                Text("おすすめのアプリ")
                    .font(.headline)

                ForEach(WinAppType.allCases) { app in
                    HStack(spacing: 12) {
                        Image(systemName: app.iconName)
                            .font(.title2)
                            .foregroundColor(app.iconColor)
                            .frame(width: 36)
                        VStack(alignment: .leading) {
                            Text(app.rawValue)
                                .font(.subheadline.bold())
                            Text("インストール済み")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Button("開く") {
                            osStore.launchApp(app)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(osStore.accentColor)
                    }
                    .padding(12)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
            .padding(16)
        }
    }
}

struct WinPhotosAppView: View {
    @EnvironmentObject var osStore: WindowsOSStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("コレクション - 壁紙ギャラリー")
                    .font(.headline)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(WinWallpaper.allCases) { wp in
                        VStack(alignment: .leading, spacing: 6) {
                            LinearGradient(colors: wp.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                                .frame(height: 110)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                            HStack {
                                Text(wp.rawValue)
                                    .font(.caption.bold())
                                    .lineLimit(1)
                                Spacer()
                                Button("壁紙に設定") {
                                    osStore.wallpaper = wp
                                }
                                .font(.caption2.bold())
                                .buttonStyle(.bordered)
                            }
                        }
                        .padding(10)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
            }
            .padding(16)
        }
    }
}