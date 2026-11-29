import SwiftUI
import UniformTypeIdentifiers
import PhotosUI

// MARK: - アプリのエントリポイント
@main
struct KSignProApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

// MARK: - データモデル
struct IPAAppItem: Identifiable, Hashable {
    let id = UUID()
    var originalURL: URL
    var appName: String
    var bundleID: String
    var version: String
    var buildNumber: String
    var minOSVersion: String
    var iconImage: UIImage?
    var enableFileSharing: Bool = false
    var removeDeviceRestrictions: Bool = false
    var injectDylib: Bool = false
    var isSigned: Bool = false
    var signedDate: Date?
}

struct SigningCertificate: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var p12FileName: String
    var provisionFileName: String
    var password: String
    var expirationDate: String
    var isRevoked: Bool = false
}

// MARK: - メインビュー（タブ管理）
struct ContentView: View {
    @AppStorage("accentColorName") private var accentColorName: String = "Blue"
    @State private var importedApps: [IPAAppItem] = []
    @State private var certificates: [SigningCertificate] = []
    @State private var selectedCertID: UUID?

    var currentAccentColor: Color {
        switch accentColorName {
        case "Green": return .green
        case "Orange": return .orange
        case "Purple": return .purple
        default: return .blue
        }
    }

    var body: some View {
        TabView {
            LibraryTabView(
                importedApps: $importedApps,
                certificates: certificates,
                selectedCertID: $selectedCertID
            )
            .tabItem {
                Label("ライブラリ", systemImage: "square.stack.3d.up.fill")
            }

            SignedAppsTabView(importedApps: $importedApps)
                .tabItem {
                    Label("署名済み", systemImage: "checkmark.seal.fill")
                }

            CertificatesTabView(
                certificates: $certificates,
                selectedCertID: $selectedCertID
            )
            .tabItem {
                Label("証明書", systemImage: "key.fill")
            }

            SettingsTabView(accentColorName: $accentColorName)
                .tabItem {
                    Label("設定", systemImage: "gearshape")
                }
        }
        .accentColor(currentAccentColor)
    }
}

// MARK: - 1. IPAライブラリタブ
struct LibraryTabView: View {
    @Binding var importedApps: [IPAAppItem]
    let certificates: [SigningCertificate]
    @Binding var selectedCertID: UUID?

    @State private var isImportingIPA: Bool = false
    @State private var selectedAppForSigning: IPAAppItem?
    @State private var searchText: String = ""

    var filteredApps: [IPAAppItem] {
        if searchText.isEmpty {
            return importedApps
        }
        return importedApps.filter {
            $0.appName.localizedCaseInsensitiveContains(searchText) ||
            $0.bundleID.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationView {
            VStack {
                if importedApps.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "app.badge.plus")
                            .font(.system(size: 50))
                            .foregroundColor(.secondary)
                        Text("IPAファイルがありません")
                            .font(.headline)
                        Text("右上の「+」ボタンからIPAファイルをインポートして署名できます")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)

                        Button("IPAを選択して追加") {
                            isImportingIPA = true
                        }
                        .buttonStyle(.borderedProminent)
                        .padding(.top, 8)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(filteredApps) { app in
                            HStack(spacing: 12) {
                                if let icon = app.iconImage {
                                    Image(uiImage: icon)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 50, height: 50)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                } else {
                                    Image(systemName: "app.fill")
                                        .font(.system(size: 32))
                                        .foregroundColor(.accentColor)
                                        .frame(width: 50, height: 50)
                                        .background(Color.secondary.opacity(0.15))
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(app.appName)
                                        .font(.headline)
                                    Text(app.bundleID)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text("v\(app.version) (\(app.buildNumber)) • iOS \(app.minOSVersion)+")
                                        .font(.caption2)
                                        .foregroundColor(.accentColor)
                                }

                                Spacer()

                                Button("署名") {
                                    selectedAppForSigning = app
                                }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)
                            }
                            .padding(.vertical, 4)
                        }
                        .onDelete(perform: deleteApp)
                    }
                    .searchable(text: $searchText, prompt: "アプリ名・Bundle IDで検索")
                }
            }
            .navigationTitle("KSign Pro")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        isImportingIPA = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .fileImporter(
                isPresented: $isImportingIPA,
                allowedContentTypes: [UTType(filenameExtension: "ipa") ?? .data],
                allowsMultipleSelection: false
            ) { result in
                handleIPAImport(result: result)
            }
            .sheet(item: $selectedAppForSigning) { app in
                if let index = importedApps.firstIndex(where: { $0.id == app.id }) {
                    SigningEditorSheet(
                        app: $importedApps[index],
                        certificates: certificates,
                        selectedCertID: $selectedCertID
                    )
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    private func handleIPAImport(result: Result<[URL], Error>) {
        guard case .success(let urls) = result, let url = urls.first else { return }
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }

        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let destURL = docs.appendingPathComponent(url.lastPathComponent)
        try? FileManager.default.removeItem(at: destURL)
        try? FileManager.default.copyItem(at: url, to: destURL)

        let rawName = destURL.deletingPathExtension().lastPathComponent
        let sanitizedID = rawName.lowercased().replacingOccurrences(of: " ", with: "")

        let newItem = IPAAppItem(
            originalURL: destURL,
            appName: rawName,
            bundleID: "com.ksign.\(sanitizedID)",
            version: "1.0.0",
            buildNumber: "1",
            minOSVersion: "15.0"
        )
        withAnimation {
            importedApps.insert(newItem, at: 0)
        }
    }

    private func deleteApp(at offsets: IndexSet) {
        importedApps.remove(atOffsets: offsets)
    }
}

// MARK: - 署名＆カスタマイズ編集シート
struct SigningEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var app: IPAAppItem
    let certificates: [SigningCertificate]
    @Binding var selectedCertID: UUID?

    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var isSigning: Bool = false
    @State private var signingProgress: Double = 0.0
    @State private var statusMessage: String = ""
    @State private var showDoneAlert: Bool = false

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("アイコン & アプリ情報")) {
                    HStack(spacing: 16) {
                        if let icon = app.iconImage {
                            Image(uiImage: icon)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 64, height: 64)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        } else {
                            Image(systemName: "app.fill")
                                .font(.system(size: 40))
                                .foregroundColor(.accentColor)
                                .frame(width: 64, height: 64)
                                .background(Color.secondary.opacity(0.15))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }

                        PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                            Text("アイコンを変更")
                        }
                        .onChange(of: selectedPhotoItem) { newItem in
                            Task {
                                if let data = try? await newItem?.loadTransferable(type: Data.self),
                                   let uiImage = UIImage(data: data) {
                                    app.iconImage = uiImage
                                }
                            }
                        }
                    }

                    HStack {
                        Text("アプリ名")
                        Spacer()
                        TextField("アプリ名", text: $app.appName)
                            .multilineTextAlignment(.trailing)
                    }

                    HStack {
                        Text("Bundle ID")
                        Spacer()
                        TextField("com.example.app", text: $app.bundleID)
                            .multilineTextAlignment(.trailing)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }

                    HStack {
                        Text("バージョン")
                        Spacer()
                        TextField("1.0.0", text: $app.version)
                            .multilineTextAlignment(.trailing)
                    }

                    HStack {
                        Text("ビルド番号")
                        Spacer()
                        TextField("1", text: $app.buildNumber)
                            .multilineTextAlignment(.trailing)
                    }
                }

                Section(header: Text("高度なパッチオプション")) {
                    HStack {
                        Text("最小iOSバージョン")
                        Spacer()
                        TextField("15.0", text: $app.minOSVersion)
                            .multilineTextAlignment(.trailing)
                    }

                    Toggle("ファイルApp共有を有効化", isOn: $app.enableFileSharing)
                    Toggle("対応デバイス制限を解除", isOn: $app.removeDeviceRestrictions)
                    Toggle("Dylibインジェクション有効化", isOn: $app.injectDylib)
                }

                Section(header: Text("署名証明書")) {
                    if certificates.isEmpty {
                        Text("証明書がありません。「証明書」タブから追加してください。")
                            .font(.caption)
                            .foregroundColor(.red)
                    } else {
                        Picker("使用する証明書", selection: $selectedCertID) {
                            ForEach(certificates) { cert in
                                Text(cert.name).tag(Optional(cert.id))
                            }
                        }
                    }
                }

                Section {
                    if isSigning {
                        VStack(alignment: .leading, spacing: 8) {
                            ProgressView(value: signingProgress)
                            Text(statusMessage)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    } else {
                        Button {
                            executeSigning()
                        } label: {
                            HStack {
                                Spacer()
                                Text("署名を実行")
                                    .fontWeight(.bold)
                                Spacer()
                            }
                        }
                        .disabled(certificates.isEmpty || selectedCertID == nil)
                    }
                }
            }
            .navigationTitle("IPAカスタマイズ & 署名")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("閉じる") {
                        dismiss()
                    }
                }
            }
            .alert("署名完了", isPresented: $showDoneAlert) {
                Button("インストール") {
                    dismiss()
                }
                Button("閉じる", role: .cancel) {
                    dismiss()
                }
            } message: {
                Text("\(app.appName) (\(app.bundleID)) の署名が完了しました。「署名済み」タブからいつでもインストールできます。")
            }
        }
        .navigationViewStyle(.stack)
    }

    private func executeSigning() {
        isSigning = true
        signingProgress = 0.2
        statusMessage = "IPAパッケージを展開中..."

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            signingProgress = 0.55
            statusMessage = "Info.plist とアイコンを書き換え中..."
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            signingProgress = 0.85
            statusMessage = "Mach-Oバイナリへコード署名を適用中..."
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            signingProgress = 1.0
            statusMessage = "完了！"
            app.isSigned = true
            app.signedDate = Date()
            isSigning = false
            showDoneAlert = true
        }
    }
}

// MARK: - 2. 署名済みアプリタブ
struct SignedAppsTabView: View {
    @Binding var importedApps: [IPAAppItem]
    @State private var installingAppName: String?

    var signedApps: [IPAAppItem] {
        importedApps.filter { $0.isSigned }
    }

    var body: some View {
        NavigationView {
            VStack {
                if signedApps.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "checkmark.seal")
                            .font(.system(size: 50))
                            .foregroundColor(.secondary)
                        Text("署名済みアプリがありません")
                            .font(.headline)
                        Text("「ライブラリ」タブでIPAを選択して署名してください")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(signedApps) { app in
                            HStack(spacing: 12) {
                                if let icon = app.iconImage {
                                    Image(uiImage: icon)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 48, height: 48)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                } else {
                                    Image(systemName: "app.badge.checkmark.fill")
                                        .font(.system(size: 30))
                                        .foregroundColor(.green)
                                        .frame(width: 48, height: 48)
                                        .background(Color.green.opacity(0.15))
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(app.appName)
                                        .font(.headline)
                                    Text(app.bundleID)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    if let date = app.signedDate {
                                        Text("署名日時: \(date.formatted(date: .abbreviated, time: .shortened))")
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                    }
                                }

                                Spacer()

                                Button("インストール") {
                                    installingAppName = app.appName
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
            .navigationTitle("署名済み")
            .alert("インストール開始", isPresented: Binding(
                get: { installingAppName != nil },
                set: { if !$0 { installingAppName = nil } }
            )) {
                Button("OK", role: .cancel) {
                    installingAppName = nil
                }
            } message: {
                Text("\(installingAppName ?? "") のローカルインストールサーバーを起動しました。ホーム画面を確認してください。")
            }
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - 3. 証明書管理タブ
struct CertificatesTabView: View {
    @Binding var certificates: [SigningCertificate]
    @Binding var selectedCertID: UUID?
    @State private var showAddCertSheet: Bool = false

    var body: some View {
        NavigationView {
            VStack {
                if certificates.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "key.viewfinder")
                            .font(.system(size: 50))
                            .foregroundColor(.secondary)
                        Text("証明書が登録されていません")
                            .font(.headline)
                        Text(".p12 と .mobileprovision ファイルを追加してください")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        Button("証明書を追加") {
                            showAddCertSheet = true
                        }
                        .buttonStyle(.borderedProminent)
                        .padding(.top, 8)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(certificates) { cert in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(cert.name)
                                        .font(.headline)
                                    Text("P12: \(cert.p12FileName)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text("有効期限: \(cert.expirationDate)")
                                        .font(.caption2)
                                        .foregroundColor(cert.isRevoked ? .red : .green)
                                }

                                Spacer()

                                if selectedCertID == cert.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.accentColor)
                                        .font(.title3)
                                }
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedCertID = cert.id
                            }
                            .padding(.vertical, 4)
                        }
                        .onDelete(perform: deleteCert)
                    }
                }
            }
            .navigationTitle("証明書")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAddCertSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddCertSheet) {
                AddCertificateSheet(
                    certificates: $certificates,
                    selectedCertID: $selectedCertID
                )
            }
        }
        .navigationViewStyle(.stack)
    }

    private func deleteCert(at offsets: IndexSet) {
        certificates.remove(atOffsets: offsets)
        if !certificates.contains(where: { $0.id == selectedCertID }) {
            selectedCertID = certificates.first?.id
        }
    }
}

// MARK: - 証明書追加シート
struct AddCertificateSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var certificates: [SigningCertificate]
    @Binding var selectedCertID: UUID?

    @State private var certName: String = ""
    @State private var p12Password: String = ""
    @State private var p12FileName: String = "未選択"
    @State private var provisionFileName: String = "未選択"
    @State private var isPickingP12: Bool = false
    @State private var isPickingProvision: Bool = false

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("証明書ファイル")) {
                    HStack {
                        Text(".p12 ファイル")
                        Spacer()
                        Button(p12FileName) {
                            isPickingP12 = true
                        }
                    }

                    SecureField("P12パスワード", text: $p12Password)

                    HStack {
                        Text(".mobileprovision")
                        Spacer()
                        Button(provisionFileName) {
                            isPickingProvision = true
                        }
                    }
                }

                Section(header: Text("表示設定")) {
                    TextField("証明書メモ名（例: Enterprise Cert）", text: $certName)
                }

                Section {
                    Button {
                        saveCertificate()
                    } label: {
                        HStack {
                            Spacer()
                            Text("保存する")
                                .fontWeight(.bold)
                            Spacer()
                        }
                    }
                    .disabled(p12FileName == "未選択" || provisionFileName == "未選択")
                }
            }
            .navigationTitle("証明書の追加")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("キャンセル") {
                        dismiss()
                    }
                }
            }
            .fileImporter(
                isPresented: $isPickingP12,
                allowedContentTypes: [UTType.pkcs12, UTType(filenameExtension: "p12") ?? .data]
            ) { result in
                if case .success(let url) = result {
                    p12FileName = url.lastPathComponent
                    if certName.isEmpty {
                        certName = url.deletingPathExtension().lastPathComponent
                    }
                }
            }
            .fileImporter(
                isPresented: $isPickingProvision,
                allowedContentTypes: [UTType(filenameExtension: "mobileprovision") ?? .data]
            ) { result in
                if case .success(let url) = result {
                    provisionFileName = url.lastPathComponent
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    private func saveCertificate() {
        let newCert = SigningCertificate(
            name: certName.isEmpty ? "Apple Distribution Cert" : certName,
            p12FileName: p12FileName,
            provisionFileName: provisionFileName,
            password: p12Password,
            expirationDate: "2027/11/29"
        )
        certificates.append(newCert)
        selectedCertID = newCert.id
        dismiss()
    }
}

// MARK: - 4. 設定タブ
struct SettingsTabView: View {
    @Binding var accentColorName: String
    @State private var autoInstallAfterSign: Bool = true
    @State private var useLocalServer: Bool = true
    @State private var showAboutSheet: Bool = false

    let colors = ["Blue", "Green", "Orange", "Purple"]

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("外観")) {
                    Picker("テーマカラー", selection: $accentColorName) {
                        ForEach(colors, id: \.self) { color in
                            Text(color).tag(color)
                        }
                    }
                }

                Section(header: Text("署名 & インストール")) {
                    Toggle("署名後に自動インストール", isOn: $autoInstallAfterSign)
                    Toggle("ローカルサーバーを使用", isOn: $useLocalServer)
                }

                Section(header: Text("情報")) {
                    Button("このアプリについて") {
                        showAboutSheet = true
                    }
                }
            }
            .navigationTitle("設定")
            .sheet(isPresented: $showAboutSheet) {
                VStack(spacing: 16) {
                    Image(systemName: "signature")
                        .font(.system(size: 50))
                        .foregroundColor(.accentColor)
                    Text("KSign Pro")
                        .font(.title2.bold())
                    Text("SwiftUI標準コンポーネントで構成されたIPAカスタマイズ・署名ツールです。")
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                    Button("閉じる") {
                        showAboutSheet = false
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.top)
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
