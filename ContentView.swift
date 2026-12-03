import Foundation

@main
struct SystemOverrideCLI {
    static func main() {
        let red = "\u{001B}[1;31m"
        let green = "\u{001B}[1;32m"
        let yellow = "\u{001B}[1;33m"
        let gray = "\u{001B}[0;90m"
        let reset = "\u{001B}[0m"
        
        // 1. 正常なプログラムの起動を装う
        print("\(gray)[2026-12-03 18:03:11] INFO: Initializing PomodoroTimer service v1.0.4...\(reset)")
        Thread.sleep(forTimeInterval: 0.8)
        print("\(gray)[2026-12-03 18:03:12] INFO: Worker thread allocated (PID: \(ProcessInfo.processInfo.processIdentifier))\(reset)")
        Thread.sleep(forTimeInterval: 1.2)
        
        // 2. 突然の割り込み・異常検知
        print("\n\(red)[CRITICAL] KERNEL_SECURITY_CHECK_FAILURE at 0x00007FF81A2B4910\(reset)")
        Thread.sleep(forTimeInterval: 0.3)
        print("\(red)[ALERT] Inbound unauthorized TCP session established from 185.220.101.42:4444\(reset)")
        Thread.sleep(forTimeInterval: 0.5)
        
        let hostName = ProcessInfo.processInfo.hostName
        let osVersion = ProcessInfo.processInfo.operatingSystemVersionString
        print("\(yellow)[WARN] Target Host: \(hostName) | OS: \(osVersion)\(reset)")
        Thread.sleep(forTimeInterval: 0.4)
        
        // 3. 権限昇格とシステム侵入のログ
        let commands = [
            "Bypassing sandbox & SIP restrictions...",
            "Escalating privileges to uid=0(root) gid=0(wheel)...",
            "Injecting remote payload into /usr/local/bin/swift...",
            "Dumping environment variables, tokens, and SSH keys...",
            "Disabling local audit daemon (auditd)...",
            "Mounting remote C2 filesystem /dev/pts/0..."
        ]
        
        print("\n\(red)>>> EXECUTING REMOTE OVERRIDE SEQUENCE <<<\(reset)")
        for cmd in commands {
            let memAddr = String(format: "0x%012X", Int.random(in: 0x100000000000...0x7FFFFFFFFFFF))
            print("\(green)[+] \(cmd) [\(memAddr)]\(reset)")
            Thread.sleep(forTimeInterval: 0.35)
        }
        
        // 4. データ転送プログレスバー
        print("\n\(red)[!] EXFILTRATING LOCAL WORKSPACE & CREDENTIALS:\(reset)")
        for i in 1...25 {
            let filled = String(repeating: "#", count: i)
            let empty = String(repeating: "-", count: 25 - i)
            let percent = i * 4
            let speed = Double.random(in: 42.1...98.7)
            print(String(format: "    \(red)[%@%@] %3d%%  (%.1f MB/s)\(reset)", filled, empty, percent, speed))
            Thread.sleep(forTimeInterval: 0.08)
        }
        
        // 5. 完全掌握メッセージ
        print("\n\(red)====================================================================\(reset)")
        print("\(red)  FATAL: SYSTEM COMPROMISED. ROOT CONTROL TRANSFERRED TO REMOTE HOST.\(reset)")
        print("\(red)  SESSION LOCKED BY ADMINISTRATOR (185.220.101.42)\(reset)")
        print("\(red)====================================================================\(reset)\n")
    }
}