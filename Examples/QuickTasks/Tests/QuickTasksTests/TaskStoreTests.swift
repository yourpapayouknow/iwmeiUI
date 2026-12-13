import Foundation
import Testing
@testable import QuickTasks

@MainActor func withTaskFile(_ check: (URL) throws -> Void) throws {
    let files = FileManager.default
    let root = files.temporaryDirectory.appending(path: "QuickTasksTests-\(UUID())", directoryHint: .isDirectory)
    try files.createDirectory(at: root, withIntermediateDirectories: false)
    defer { try? files.removeItem(at: root) }
    try check(root.appending(path: "tasks.json"))
}

@MainActor struct TaskStoreTests {
    @Test func roundTrip() throws {
        try withTaskFile { url in
            let store = try TaskStore(fileURL: url)
            #expect(store.items.isEmpty)
            #expect(throws: TaskStore.Failure.blankTitle) { try store.add(" \n\t　") }
            #expect(!FileManager.default.fileExists(atPath: url.path))
            let first = try store.add("  整理录音 🎧\n")
            let second = try store.add(first.title)
            #expect(first.title == "整理录音 🎧" && first.id != second.id)
            try store.toggle(first.id)
            let reopened = try TaskStore(fileURL: url)
            #expect(reopened.items == store.items)
            #expect(reopened.items.first?.isDone == true && reopened.items.last == second)
            try reopened.toggle(first.id)
            try reopened.delete(second.id)
            let bytes = try Data(contentsOf: url)
            #expect(throws: TaskStore.Failure.missingTask) { try reopened.toggle(second.id) }
            #expect(throws: TaskStore.Failure.missingTask) { try reopened.delete(second.id) }
            #expect(reopened.items == [first])
            #expect(try Data(contentsOf: url) == bytes)
            #expect(try TaskStore(fileURL: url).items == [first])
        }
    }

    @Test func invalidDataIsPreserved() throws {
        try withTaskFile { url in
            let task = TaskItem(id: UUID(), title: "项目", isDone: false)
            let duplicates = try JSONEncoder().encode([task, task])
            let blank = try JSONEncoder().encode([TaskItem(id: UUID(), title: "  ", isDone: false)])
            for bytes in [Data([0xFF, 0x00]), duplicates, blank] {
                try bytes.write(to: url)
                #expect(throws: TaskStore.Failure.invalidData) { try TaskStore(fileURL: url) }
                #expect(try Data(contentsOf: url) == bytes)
            }
        }
    }

    @Test func changedFileIsNotOverwritten() throws {
        try withTaskFile { url in
            let current = try TaskStore(fileURL: url)
            let item = try current.add("保留")
            let stale = try TaskStore(fileURL: url)
            try current.toggle(item.id)
            let bytes = try Data(contentsOf: url)
            #expect(throws: TaskStore.Failure.changedOnDisk) { try stale.delete(item.id) }
            #expect(stale.items == [item])
            #expect(try Data(contentsOf: url) == bytes)
        }
    }

    @Test func failedWriteDoesNotChangeMemory() throws {
        try withTaskFile { url in
            let store = try TaskStore(fileURL: url.appending(path: "tasks.json"))
            let marker = Data("blocked".utf8)
            try marker.write(to: url)
            #expect(throws: (any Error).self) { try store.add("未保存") }
            #expect(store.items.isEmpty)
            #expect(try Data(contentsOf: url) == marker)
        }
    }
}
