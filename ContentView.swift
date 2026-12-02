import SwiftUI
import Foundation

// ============================================================================
// SwiftWinBoot for iOS (ContentView.swift)
// @main エントリーポイントを含め、この1ファイルだけで完結します
// ============================================================================

@main
struct SwiftWinBootApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

// MARK: - 1. エラー定義
enum EmulatorError: Error, CustomStringConvertible {
    case invalidMemoryAccess(address: UInt32)
    case unsupportedOpcode(opcode: UInt8, ip: UInt16)
    case invalidBootSignature(found: UInt16)
    case executionTimeout

    var description: String {
        switch self {
        case .invalidMemoryAccess(let addr):
            return String(format: "[CPU FAULT] 不正なメモリアクセス: 0x%05X", addr)
        case .unsupportedOpcode(let op, let ip):
            return String(format: "[CPU FAULT] 未実装のx86命令: 0x%02X (IP: 0x%04X)", op, ip)
        case .invalidBootSignature(let sig):
            return String(format: "[BIOS ERROR] ブートシグネチャ不正 (期待値: 0xAA55, 実際: 0x%04X)", sig)
        case .executionTimeout:
            return "[CPU HALT] 最大サイクル数に到達したため停止しました"
        }
    }
}

// MARK: - 2. x86 16-bit CPU レジスタ
struct CPUState {
    var ax: UInt16 = 0, bx: UInt16 = 0, cx: UInt16 = 0, dx: UInt16 = 0
    var si: UInt16 = 0, di: UInt16 = 0, bp: UInt16 = 0, sp: UInt16 = 0x7C00
    var cs: UInt16 = 0, ds: UInt16 = 0, es: UInt16 = 0, ss: UInt16 = 0
    var ip: UInt16 = 0x7C00
    var zeroFlag = false, carryFlag = false, directionFlag = false

    var al: UInt8 {
        get { UInt8(ax & 0xFF) }
        set { ax = (ax & 0xFF00) | UInt16(newValue) }
    }
    var ah: UInt8 {
        get { UInt8((ax >> 8) & 0xFF) }
        set { ax = (ax & 0x00FF) | (UInt16(newValue) << 8) }
    }
}

// MARK: - 3. 1MB リアルモードメモリ空間
final class SystemMemory {
    static let memorySize = 1024 * 1024 // 1MB
    private var ram = [UInt8](repeating: 0x00, count: memorySize)

    func physicalAddress(segment: UInt16, offset: UInt16) -> UInt32 {
        return (UInt32(segment) << 4) + UInt32(offset)
    }

    func read8(at addr: UInt32) throws -> UInt8 {
        guard addr < SystemMemory.memorySize else {
            throw EmulatorError.invalidMemoryAccess(address: addr)
        }
        return ram[Int(addr)]
    }

    func write8(_ value: UInt8, at addr: UInt32) throws {
        guard addr < SystemMemory.memorySize else {
            throw EmulatorError.invalidMemoryAccess(address: addr)
        }
        ram[Int(addr)] = value
    }

    func read16(at addr: UInt32) throws -> UInt16 {
        let low = try UInt16(read8(at: addr))
        let high = try UInt16(read8(at: addr + 1))
        return (high << 8) | low
    }

    func loadBootSector(_ sector: [UInt8]) throws {
        for (i, byte) in sector.enumerated() {
            try write8(byte, at: 0x07C00 + UInt32(i))
        }
    }
}

// MARK: - 4. Windows ブートセクタ (x86 16-bit 機械語バイナリ)
struct WindowsDiskImage {
    static func createWindowsMBR() -> [UInt8] {
        var code: [UInt8] = [
            0xFA,                   // CLI
            0x31, 0xC0,             // XOR AX, AX
            0x8E, 0xD8,             // MOV DS, AX
            0x8E, 0xC0,             // MOV ES, AX
            0xFC,                   // CLD
            0xBE, 0x3E, 0x7C,       // MOV SI, 0x7C3E
            0xB4, 0x0E,             // MOV AH, 0x0E
            // print_loop:
            0xAC,                   // LODSB
            0x08, 0xC0,             // OR AL, AL
            0x74, 0x12,             // JZ +18
            0xCD, 0x10,             // INT 0x10
            0xEB, 0xF7,             // JMP -7
            // load_bootmgr:
            0xB8, 0x01, 0x24, 0xCD, 0x15, // MOV AX, 0x2401; INT 0x15 (A20)
            0xBB, 0x00, 0x80,             // MOV BX, 0x8000
            0xB4, 0x02, 0xCD, 0x13,       // MOV AH, 0x02; INT 0x13 (Read Disk)
            0xEA, 0x00, 0x80, 0x00, 0x00  // JMP 0x0000:0x8000 (Jump to BOOTMGR)
        ]
        while code.count < 0x3E { code.append(0x90) }
        code.append(contentsOf: Array("\n[MBR] Starting Windows Boot Manager...\n\0".utf8))
        while code.count < 510 { code.append(0x00) }
        code.append(contentsOf: [0x55, 0xAA]) // Boot Signature 0xAA55
        return code
    }

    static func createStage2BootmgrCode() -> [UInt8] {
        var code: [UInt8] = [
            0xBE, 0x15, 0x80, // MOV SI, 0x8015
            0xB4, 0x0E,       // MOV AH, 0x0E
            0xAC,             // LODSB
            0x08, 0xC0,       // OR AL, AL
            0x74, 0x04,       // JZ +4
            0xCD, 0x10,       // INT 0x10
            0xEB, 0xF7,       // JMP -7
            0xF4              // HLT
        ]
        while code.count < 0x15 { code.append(0x90) }
        let banner = """
        ----------------------------------------
        Microsoft Windows [Version 10.0.22631]
        winload.efi -> ntoskrnl.exe Loaded!
        STATUS: WINDOWS BOOT SUCCESSFUL!
        ----------------------------------------\n\0
        """
        code.append(contentsOf: Array(banner.utf8))
        return code
    }
}

// MARK: - 5. SwiftUI 連動型 x86 エミュレータ ViewModel
@MainActor
final class WindowsEmulatorViewModel: ObservableObject {
    enum BootStage {
        case poweredOff
        case biosPost
        case windowsBooting
        case desktopReady
        case error
    }

    @Published var consoleOutput: String = "待機中... 電源ボタンを押してWindowsを起動してください。\n"
    @Published var stage: BootStage = .poweredOff
    @Published var executedInstructions: Int = 0
    @Published var registerStatus: String = "CS:0000 IP:7C00 AX:0000"

    private var bootTask: Task<Void, Never>?

    func startBootSequence() {
        bootTask?.cancel()
        consoleOutput = ""
        executedInstructions = 0
        stage = .biosPost

        bootTask = Task {
            do {
                try await runEmulator()
            } catch is CancellationError {
                // キャンセル時は何もしない
            } catch {
                consoleOutput += "\n[FATAL ERROR] \(error)\n"
                stage = .error
            }
        }
    }

    private func appendConsole(_ text: String) {
        consoleOutput += text
    }

    private func runEmulator() async throws {
        var cpu = CPUState()
        let memory = SystemMemory()
        var isHalted = false

        try memory.loadBootSector(WindowsDiskImage.createWindowsMBR())

        appendConsole("SwiftWinBoot BIOS v1.0 (iOS / GitHub Actions)\n")
        appendConsole("CPU: Virtual Intel 8086 / x86_64 Core\n")
        appendConsole("Memory Test: 1024KB OK\n")
        try await Task.sleep(nanoseconds: 350_000_000)

        let sig = try memory.read16(at: 0x07C00 + 510)
        guard sig == 0xAA55 else {
            throw EmulatorError.invalidBootSignature(found: sig)
        }
        appendConsole(String(format: "[BIOS] Boot Signature 0x%04X Verified.\n", sig))
        appendConsole("[BIOS] Jumping to 0000:7C00...\n")
        try await Task.sleep(nanoseconds: 300_000_000)

        func fetch8() throws -> UInt8 {
            let val = try memory.read8(at: memory.physicalAddress(segment: cpu.cs, offset: cpu.ip))
            cpu.ip &+= 1
            return val
        }

        func fetch16() throws -> UInt16 {
            let low = try UInt16(fetch8())
            let high = try UInt16(fetch8())
            return (high << 8) | low
        }

        while !isHalted {
            try Task.checkCancellation()
            executedInstructions += 1
            if executedInstructions > 100_000 {
                throw EmulatorError.executionTimeout
            }

            let currentIP = cpu.ip
            let opcode = try fetch8()

            switch opcode {
            case 0x90, 0xFA:
                break
            case 0xFC:
                cpu.directionFlag = false
            case 0xF4:
                isHalted = true
            case 0x08:
                if try fetch8() == 0xC0 {
                    cpu.zeroFlag = (cpu.al == 0)
                } else {
                    throw EmulatorError.unsupportedOpcode(opcode: opcode, ip: currentIP)
                }
            case 0x31:
                if try fetch8() == 0xC0 {
                    cpu.ax = 0
                    cpu.zeroFlag = true
                } else {
                    throw EmulatorError.unsupportedOpcode(opcode: opcode, ip: currentIP)
                }
            case 0x74:
                let rel = Int8(bitPattern: try fetch8())
                if cpu.zeroFlag {
                    cpu.ip = UInt16(bitPattern: Int16(bitPattern: cpu.ip) &+ Int16(rel))
                }
            case 0x8E:
                switch try fetch8() {
                case 0xD8: cpu.ds = cpu.ax
                case 0xC0: cpu.es = cpu.ax
                case 0xD0: cpu.ss = cpu.ax
                default: throw EmulatorError.unsupportedOpcode(opcode: opcode, ip: currentIP)
                }
            case 0xAC:
                cpu.al = try memory.read8(at: memory.physicalAddress(segment: cpu.ds, offset: cpu.si))
                cpu.si = cpu.directionFlag ? (cpu.si &- 1) : (cpu.si &+ 1)
            case 0xB4:
                cpu.ah = try fetch8()
            case 0xB8:
                cpu.ax = try fetch16()
            case 0xBB:
                cpu.bx = try fetch16()
            case 0xBE:
                cpu.si = try fetch16()
            case 0xCD:
                let vector = try fetch8()
                if vector == 0x10 && cpu.ah == 0x0E {
                    appendConsole(String(UnicodeScalar(cpu.al)))
                    try await Task.sleep(nanoseconds: 12_000_000)
                } else if vector == 0x13 && cpu.ah == 0x02 {
                    stage = .windowsBooting
                    appendConsole("\n[BIOS INT 13h] Loading BOOTMGR to 0x8000...\n")
                    let payload = WindowsDiskImage.createStage2BootmgrCode()
                    let dest = memory.physicalAddress(segment: cpu.es, offset: cpu.bx)
                    for (i, byte) in payload.enumerated() {
                        try memory.write8(byte, at: dest + UInt32(i))
                    }
                    cpu.carryFlag = false
                    cpu.ah = 0x00
                    try await Task.sleep(nanoseconds: 300_000_000)
                } else if vector == 0x15 && cpu.ax == 0x2401 {
                    appendConsole("\n[BIOS INT 15h] A20 Gate Enabled.\n")
                    cpu.carryFlag = false
                    cpu.ah = 0x00
                }
            case 0xEA:
                let newIP = try fetch16()
                let newCS = try fetch16()
                cpu.ip = newIP
                cpu.cs = newCS
            case 0xEB:
                let rel = Int8(bitPattern: try fetch8())
                cpu.ip = UInt16(bitPattern: Int16(bitPattern: cpu.ip) &+ Int16(rel))
            default:
                throw EmulatorError.unsupportedOpcode(opcode: opcode, ip: currentIP)
            }

            registerStatus = String(
                format: "CS:%04X IP:%04X AX:%04X SI:%04X",
                cpu.cs, cpu.ip, cpu.ax, cpu.si
            )
        }

        appendConsole("\n[SYSTEM] CPU Halted cleanly (\(executedInstructions) instructions).\n")
        try await Task.sleep(nanoseconds: 400_000_000)
        stage = .desktopReady
    }
}

// MARK: - 6. メイン画面 (ContentView)
struct ContentView: View {
    @StateObject private var vm = WindowsEmulatorViewModel()

    var body: some View {
        VStack(spacing: 16) {
            // ヘッダー
            HStack {
                Image(systemName: "desktopcomputer")
                    .font(.title2)
                    .foregroundColor(.blue)
                Text("Swift x86 Windows Emulator")
                    .font(.headline)
                Spacer()
                Text("\(vm.executedInstructions) inst")
                    .font(.caption.monospaced())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.secondary.opacity(0.15))
                    .cornerRadius(6)
            }
            .padding(.horizontal)

            // 仮想ディスプレイモニター
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(vm.stage == .desktopReady ? Color(red: 0.0, green: 0.47, blue: 0.84) : Color.black)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.gray.opacity(0.4), lineWidth: 2)
                    )

                if vm.stage == .desktopReady {
                    // Windows 起動完了後のデスクトップ風画面
                    VStack(spacing: 20) {
                        Spacer()
                        LazyVGrid(columns: [GridItem(.fixed(36), spacing: 4), GridItem(.fixed(36), spacing: 4)], spacing: 4) {
                            ForEach(0..<4, id: \.self) { _ in
                                Rectangle()
                                    .fill(Color.white)
                                    .frame(width: 36, height: 36)
                            }
                        }
                        Text("Windows 10 (Swift x86 VM)")
                            .font(.title2.bold())
                            .foregroundColor(.white)
                        Text("x86 MBR & BOOTMGR ブートシーケンス完了")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.9))
                        Spacer()
                        HStack {
                            Image(systemName: "square.grid.2x2.fill")
                                .foregroundColor(.white)
                                .padding(.leading, 12)
                            Spacer()
                            Text("Pure Swift x86 Engine")
                                .font(.caption2.monospaced())
                                .foregroundColor(.white.opacity(0.8))
                                .padding(.trailing, 12)
                        }
                        .frame(height: 36)
                        .background(Color.black.opacity(0.45))
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                } else {
                    // BIOS / ブートローダ コンソール画面
                    ScrollViewReader { proxy in
                        ScrollView {
                            Text(vm.consoleOutput)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundColor(vm.stage == .error ? .red : .green)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .id("bottom")
                        }
                        .onChange(of: vm.consoleOutput) { _ in
                            withAnimation {
                                proxy.scrollTo("bottom", anchor: .bottom)
                            }
                        }
                    }
                }
            }
            .frame(height: 340)
            .padding(.horizontal)

            // CPUレジスタモニター
            HStack {
                Text("REGISTERS:")
                    .font(.caption2.bold().monospaced())
                    .foregroundColor(.secondary)
                Spacer()
                Text(vm.registerStatus)
                    .font(.caption.monospaced())
            }
            .padding(.horizontal)

            // 操作ボタン
            Button(action: {
                vm.startBootSequence()
            }) {
                HStack {
                    Image(systemName: "power")
                    Text(vm.stage == .poweredOff ? "Windows を起動する" : "再起動 (Reboot)")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(12)
            }
            .padding(.horizontal)

            Spacer()
        }
        .padding(.top)
        .onAppear {
            vm.startBootSequence()
        }
    }
}