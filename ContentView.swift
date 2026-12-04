import SwiftUI

@main
struct FrozenDocApp: App {
    var body: some Scene {
        WindowGroup {
            FileCreationView()
        }
    }
}

struct DocNode: Identifiable, Codable {
    let id: UUID
    var title: String
    var textBlocks: [String]
    var children: [DocNode]
    var isFrozen: Bool

    init(
        id: UUID = UUID(),
        title: String,
        textBlocks: [String] = [],
        children: [DocNode] = [],
        isFrozen: Bool = false
    ) {
        self.id = id
        self.title = title
        self.textBlocks = textBlocks
        self.children = children
        self.isFrozen = isFrozen
    }
}

@MainActor
final class DocStore: ObservableObject {
    @Published var rootNodes: [DocNode] = []
    private let saveURL: URL

    init() {
        let docsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.saveURL = docsDir.appendingPathComponent("frozen_docs.json")
        load()
    }

    func createFile(in parentID: UUID?) {
        let nextNum = rootNodes.count + 1
        let newNode = DocNode(title: "ファイル \(nextNum)")
        if let parentID, let idx = rootNodes.firstIndex(where: { $0.id == parentID }) {
            rootNodes[idx].children.append(newNode)
        } else {
            rootNodes.append(newNode)
        }
        save()
    }

    func toggleFreezeRoot(id: UUID) {
        guard let idx = rootNodes.firstIndex(where: { $0.id == id }) else { return }
        rootNodes[idx].isFrozen.toggle()
        save()
    }

    func save() {
        do {
            let data = try JSONEncoder().encode(rootNodes)
            try data.write(to: saveURL, options: .atomic)
        } catch {
            print("保存エラー: \(error.localizedDescription)")
        }
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: saveURL.path) else { return }
        if let data = try? Data(contentsOf: saveURL),
           let decoded = try? JSONDecoder().decode([DocNode].self, from: data) {
            rootNodes = decoded
        }
    }
}

struct FileCreationView: View {
    @StateObject private var store = DocStore()

    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                ScrollView {
                    LazyVStack(spacing: 12) {
                        if store.rootNodes.isEmpty {
                            VStack(spacing: 10) {
                                Image(systemName: "doc.badge.plus")
                                    .font(.system(size: 40))
                                    .foregroundColor(.accentColor)
                                Text("まだファイルないで")
                                    .font(.headline)
                                Text("下の「ファイルを制作」から作ってみ")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 80)
                        } else {
                            ForEach($store.rootNodes) { $node in
                                NavigationLink {
                                    FileDetailView(node: $node, onSave: { store.save() })
                                } label: {
                                    DocCardRow(node: node)
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button {
                                        store.toggleFreezeRoot(id: node.id)
                                    } label: {
                                        Label(
                                            node.isFrozen ? "凍結解除" : "凍結",
                                            systemImage: node.isFrozen ? "flame" : "snowflake"
                                        )
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 96)
                }
            }
            .navigationTitle("ファイル制作")
            .overlay(alignment: .bottom) {
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        store.createFile(in: nil)
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                        Text("ファイルを制作")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        LinearGradient(
                            colors: [.blue, .indigo],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .shadow(color: .indigo.opacity(0.3), radius: 10, x: 0, y: 5)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
        }
        .navigationViewStyle(.stack)
    }
}

private struct DocCardRow: View {
    let node: DocNode

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(node.isFrozen ? Color.cyan.opacity(0.16) : Color.blue.opacity(0.12))
                    .frame(width: 48, height: 48)
                Image(systemName: node.isFrozen ? "snowflake" : "doc.text.fill")
                    .font(.title3)
                    .foregroundColor(node.isFrozen ? .cyan : .blue)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(node.title)
                        .font(.headline)
                        .foregroundColor(.primary)
                        .lineLimit(1)

                    if node.isFrozen {
                        Text("凍結中")
                            .font(.caption2.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.cyan.opacity(0.18))
                            .foregroundColor(.cyan)
                            .clipShape(Capsule())
                    }
                }

                Text("テキスト \(node.textBlocks.count)件 ・ 子ファイル \(node.children.count)件")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundColor(.secondary)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(node.isFrozen ? Color.cyan.opacity(0.45) : Color.clear, lineWidth: 1.2)
        )
    }
}

struct FileDetailView: View {
    @Binding var node: DocNode
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var savedBanner = false

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if node.isFrozen {
                        HStack(spacing: 8) {
                            Image(systemName: "snowflake")
                            Text("凍結中やから編集・追加できへんで")
                                .font(.footnote.bold())
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(Color.cyan.opacity(0.15))
                        .foregroundColor(.cyan)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("ファイル名")
                            .font(.caption.bold())
                            .foregroundColor(.secondary)
                        TextField("タイトルを入力", text: $node.title)
                            .padding(12)
                            .background(Color(.secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .disabled(node.isFrozen)
                    }

                    HStack {
                        Text("テキスト入力フォルダ")
                            .font(.headline)
                        Spacer()
                        Button {
                            withAnimation {
                                node.textBlocks.append("")
                            }
                        } label: {
                            Label("追加", systemImage: "plus")
                                .font(.subheadline.bold())
                        }
                        .disabled(node.isFrozen)
                    }

                    if node.textBlocks.isEmpty {
                        Text("上の「＋」を押してテキスト入力フォルダを増やしてや")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(24)
                            .background(Color(.secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    } else {
                        ForEach(node.textBlocks.indices, id: \.self) { i in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Image(systemName: "folder.fill")
                                        .foregroundColor(.indigo)
                                    Text("フォルダ #\(i + 1)")
                                        .font(.caption.bold())
                                        .foregroundColor(.secondary)
                                    Spacer()
                                }

                                TextEditor(text: Binding(
                                    get: { node.textBlocks[i] },
                                    set: { node.textBlocks[i] = $0 }
                                ))
                                .frame(minHeight: 110)
                                .padding(8)
                                .background(Color(.systemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .disabled(node.isFrozen)
                            }
                            .padding(12)
                            .background(Color(.secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("中のファイル")
                                .font(.headline)
                            Spacer()
                            Button {
                                node.children.append(DocNode(title: "子ファイル \(node.children.count + 1)"))
                            } label: {
                                Label("中に作る", systemImage: "doc.badge.plus")
                                    .font(.subheadline.bold())
                            }
                            .disabled(node.isFrozen)
                        }

                        ForEach($node.children) { $child in
                            NavigationLink {
                                FileDetailView(node: $child, onSave: onSave)
                            } label: {
                                DocCardRow(node: child)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(16)
                .padding(.bottom, 32)
            }
        }
        .navigationTitle(node.title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    onSave()
                    dismiss()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                        Text("戻る")
                    }
                }
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    withAnimation {
                        node.textBlocks.append("")
                    }
                } label: {
                    Image(systemName: "plus")
                }
                .disabled(node.isFrozen)

                Button("保存") {
                    onSave()
                    withAnimation {
                        savedBanner = true
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                        withAnimation {
                            savedBanner = false
                        }
                    }
                }
                .fontWeight(.semibold)
            }
        }
        .overlay(alignment: .top) {
            if savedBanner {
                Text("保存したで")
                    .font(.subheadline.bold())
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.green)
                    .foregroundColor(.white)
                    .clipShape(Capsule())
                    .shadow(radius: 6)
                    .padding(.top, 8)
            }
        }
    }
}
