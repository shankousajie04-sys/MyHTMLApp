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
            List {
                ForEach($store.rootNodes) { $node in
                    NavigationLink {
                        FileDetailView(node: $node, onSave: { store.save() })
                    } label: {
                        HStack {
                            Image(systemName: node.isFrozen ? "snowflake" : "doc.text")
                            VStack(alignment: .leading) {
                                Text(node.title)
                                Text("テキスト \(node.textBlocks.count)件")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if node.isFrozen {
                                Text("凍結中")
                                    .font(.caption2.bold())
                            }
                        }
                    }
                    .contextMenu {
                        Button(node.isFrozen ? "凍結解除" : "凍結") {
                            store.toggleFreezeRoot(id: node.id)
                        }
                    }
                }
            }
            .navigationTitle("ファイル制作")
            .safeAreaInset(edge: .bottom) {
                Button("ファイルを制作") {
                    store.createFile(in: nil)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(.tint)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding()
            }
        }
        .navigationViewStyle(.stack)
    }
}

struct FileDetailView: View {
    @Binding var node: DocNode
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                TextField("ファイル名", text: $node.title)
                    .textFieldStyle(.roundedBorder)
                    .disabled(node.isFrozen)

                ForEach(node.textBlocks.indices, id: \.self) { i in
                    TextEditor(text: Binding(
                        get: { node.textBlocks[i] },
                        set: { node.textBlocks[i] = $0 }
                    ))
                    .frame(minHeight: 90)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(.quaternary))
                    .disabled(node.isFrozen)
                }
            }
            .padding()
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("< 戻る") {
                    onSave()
                    dismiss()
                }
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    node.textBlocks.append("")
                } label: {
                    Image(systemName: "plus")
                }
                .disabled(node.isFrozen)

                Button("保存") {
                    onSave()
                }
            }
        }
    }
}
