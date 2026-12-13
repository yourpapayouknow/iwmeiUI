import Foundation

struct TaskItem: Codable, Identifiable, Equatable {
    let id: UUID
    let title: String
    var isDone: Bool
}

@MainActor final class TaskStore {
    enum Failure: LocalizedError {
        case blankTitle, missingTask, invalidData, changedOnDisk

        var errorDescription: String? {
            switch self {
            case .blankTitle: "请输入任务名称"
            case .missingTask: "找不到这条任务"
            case .invalidData: "任务文件损坏，已保留原文件"
            case .changedOnDisk: "任务文件已在别处更改，请重新打开"
            }
        }
    }

    private let fileURL: URL
    private var snapshot: Data?
    private(set) var items: [TaskItem]

    static func defaultFileURL() throws -> URL {
        try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                    appropriateFor: nil, create: false)
            .appending(path: "iwmeiUI/QuickTasks/tasks.json")
    }

    init(fileURL: URL) throws {
        guard fileURL.isFileURL else { throw CocoaError(.fileReadUnsupportedScheme) }
        self.fileURL = fileURL
        snapshot = try Self.read(fileURL)
        guard let snapshot else {
            items = []
            return
        }
        guard let loaded = try? JSONDecoder().decode([TaskItem].self, from: snapshot),
              Set(loaded.map(\.id)).count == loaded.count,
              loaded.allSatisfy({ !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })
        else { throw Failure.invalidData }
        items = loaded
    }

    @discardableResult func add(_ title: String) throws -> TaskItem {
        let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw Failure.blankTitle }
        let item = TaskItem(id: UUID(), title: name, isDone: false)
        try save(items + [item])
        return item
    }

    func toggle(_ id: UUID) throws {
        var next = items
        next[try index(of: id)].isDone.toggle()
        try save(next)
    }

    func delete(_ id: UUID) throws {
        var next = items
        next.remove(at: try index(of: id))
        try save(next)
    }

    private func index(of id: UUID) throws -> Int {
        guard let index = items.firstIndex(where: { $0.id == id }) else { throw Failure.missingTask }
        return index
    }

    private static func read(_ fileURL: URL) throws -> Data? {
        do { return try Data(contentsOf: fileURL) }
        catch CocoaError.fileReadNoSuchFile { return nil }
    }

    // 先核对磁盘版本，写入成功后再更新内存
    private func save(_ next: [TaskItem]) throws {
        let data = try JSONEncoder().encode(next)
        guard try Self.read(fileURL) == snapshot else { throw Failure.changedOnDisk }
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        try data.write(to: fileURL, options: .atomic)
        snapshot = data
        items = next
    }
}
