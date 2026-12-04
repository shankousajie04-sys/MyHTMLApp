import Foundation

@main
struct FrozenDocCLI {
    static func main() {
        let red = "\u{001B}[1;31m"
        let green = "\u{001B}[1;32m"
        let yellow = "\u{001B}[1;33m"
        let cyan = "\u{001B}[1;36m"
        let gray = "\u{001B}[0;90m"
        let reset = "\u{001B}[0m"

        let pid = ProcessInfo.processInfo.processIdentifier
        let hostName = ProcessInfo.processInfo.hostName

        // 1. 起動と「ファイルを制作」タップ
        print("\(gray)[INFO] Initializing DocVault CLI (PID: \(pid), Host: \(hostName))...\(reset)")
        Thread.sleep(forTimeInterval: 0.6)
        print("\(green)[TAP] 「ファイルを制作」をタップ\(reset)")
        Thread.sleep(forTimeInterval: 0.4)

        let fileId = "DOC-\(Int.random(in: 1000...9999))"
        let fileName = "作戦メモ_01"
        print("\(cyan)[CREATE] 新規ファイル生成: \(fileName) (ID: \(fileId))\(reset)")
        Thread.sleep(forTimeInterval: 0.5)

        // 2. ファイルを一回タップして開く → 上の「＋」でテキスト入力フォルダ追加
        print("\(green)[TAP] \(fileName) を1回タップしてオープン\(reset)")
        Thread.sleep(forTimeInterval: 0.4)
        print("\(yellow)[ACTION] 上の「＋」ボタンを押下 → 新規「テキスト入力フォルダ」出現\(reset)")
        Thread.sleep(forTimeInterval: 0.4)

        let folderName = "テキスト入力フォルダ #1"
        let inputText = "ここになんでも好きなテキストを書く。子ファイルも追加可能。"
        print("\(gray)[INPUT] \(folderName) に書き込み中: \"\(inputText)\"\(reset)")
        Thread.sleep(forTimeInterval: 0.6)

        // 3. 保存処理プログレスバー
        print("\n\(cyan)[!] 「保存」押下 — ディスクへ書き込み中:\(reset)")
        for i in 1...20 {
            let filled = String(repeating: "#", count: i)
            let empty = String(repeating: "-", count: 20 - i)
            let percent = i * 5
            let addr = String(format: "0x%08X", Int.random(in: 0x10000000...0x7FFFFFFF))
            print(String(format: "    \(green)[%@%@] %3d%%  [SECTOR %@]\(reset)", filled, empty, percent, addr))
            Thread.sleep(forTimeInterval: 0.06)
        }

        // 4. 上左の「戻る <」で一覧へ戻り、長押し →「凍結」をタップ
        Thread.sleep(forTimeInterval: 0.4)
        print("\n\(green)[BACK] 左上の「戻る <」をタップ → ファイル制作画面へ復帰\(reset)")
        Thread.sleep(forTimeInterval: 0.5)
        print("\(yellow)[LONG_PRESS] \(fileName) を長押し → コンテキストメニュー展開\(reset)")
        Thread.sleep(forTimeInterval: 0.4)
        print("\(red)[FREEZE] 「凍結」をタップ — 編集・追加をロック完了\(reset)")
        Thread.sleep(forTimeInterval: 0.4)

        // 5. 完了サマリー
        print("\n\(cyan)====================================================================\(reset)")
        print("\(cyan)  COMPLETE: [FROZEN] \(fileName) (\(fileId)) — 保存＆凍結済み\(reset)")
        print("\(cyan)  STATUS  : 何度でも新規作成・テキスト追加・ネストファイル作成OK\(reset)")
        print("\(cyan)====================================================================\(reset)\n")
    }
}
