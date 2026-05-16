//
//  TaskBoardStore.swift
//  multiTask
//
//  Created by wangyong on 2026/4/23.
//

import Foundation
import Combine

@MainActor
final class TaskBoardStore: ObservableObject {
    let minimumColumnCount = 1
    let maximumColumnCount = 4
    private let persistDebounceInterval: TimeInterval = 0.28

    @Published private(set) var columns: [TaskColumn]

    private let storageURL: URL
    private let persistenceQueue = DispatchQueue(label: "wangyong.multiTask.persistence", qos: .utility)
    private var pendingPersistWorkItem: DispatchWorkItem?

    init() {
        storageURL = Self.makeStorageURL()
        columns = Self.loadColumns(from: storageURL) ?? TaskColumn.defaultColumns
    }

    func addTask(title: String, to columnID: TaskColumn.ID) {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return }
        guard let columnIndex = columns.firstIndex(where: { $0.id == columnID }) else { return }

        columns[columnIndex].tasks.append(
            TaskItem(title: trimmedTitle, isDone: false)
        )
        persist()
    }

    @discardableResult
    func addColumn(title: String) -> Bool {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return false }
        guard columns.count < maximumColumnCount else { return false }

        columns.append(
            TaskColumn(
                title: trimmedTitle,
                subtitle: "自定义任务区",
                tasks: []
            )
        )
        persist()
        return true
    }

    @discardableResult
    func renameColumn(columnID: TaskColumn.ID, title: String) -> Bool {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return false }
        guard let columnIndex = columns.firstIndex(where: { $0.id == columnID }) else { return false }
        guard columns[columnIndex].title != trimmedTitle else { return true }

        columns[columnIndex].title = trimmedTitle
        persist()
        return true
    }

    func toggleTask(columnID: TaskColumn.ID, taskID: TaskItem.ID) {
        guard let indices = taskIndices(columnID: columnID, taskID: taskID) else { return }

        var task = columns[indices.column].tasks.remove(at: indices.task)
        task.isDone.toggle()
        task.completedAt = task.isDone ? Date() : nil

        if task.isDone {
            columns[indices.column].tasks.insert(task, at: 0)
        } else {
            columns[indices.column].tasks.append(task)
        }

        persist()
    }

    func deleteTask(columnID: TaskColumn.ID, taskID: TaskItem.ID) {
        guard let indices = taskIndices(columnID: columnID, taskID: taskID) else { return }

        columns[indices.column].tasks.remove(at: indices.task)
        persist()
    }

    @discardableResult
    func deleteColumn(columnID: TaskColumn.ID) -> Bool {
        guard columns.count > minimumColumnCount else { return false }
        guard let columnIndex = columns.firstIndex(where: { $0.id == columnID }) else { return false }

        columns.remove(at: columnIndex)
        persist()
        return true
    }

    var pendingCount: Int {
        columns
            .flatMap(\.tasks)
            .filter { !$0.isDone }
            .count
    }

    var completedCount: Int {
        columns
            .flatMap(\.tasks)
            .filter(\.isDone)
            .count
    }

    var canAddColumn: Bool {
        columns.count < maximumColumnCount
    }

    var canDeleteColumn: Bool {
        columns.count > minimumColumnCount
    }

    private func taskIndices(columnID: TaskColumn.ID, taskID: TaskItem.ID) -> (column: Int, task: Int)? {
        guard let columnIndex = columns.firstIndex(where: { $0.id == columnID }) else { return nil }
        guard let taskIndex = columns[columnIndex].tasks.firstIndex(where: { $0.id == taskID }) else { return nil }
        return (columnIndex, taskIndex)
    }

    private func persist() {
        pendingPersistWorkItem?.cancel()

        let snapshot = columns
        let destinationURL = storageURL
        let workItem = DispatchWorkItem { [persistenceQueue] in
            persistenceQueue.async {
                do {
                    let directory = destinationURL.deletingLastPathComponent()
                    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                    let data = try JSONEncoder().encode(snapshot)
                    try data.write(to: destinationURL, options: .atomic)
                } catch {
                    NSLog("Failed to save task board: %@", error.localizedDescription)
                }
            }
        }

        pendingPersistWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + persistDebounceInterval, execute: workItem)
    }

    private static func loadColumns(from url: URL) -> [TaskColumn]? {
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode([TaskColumn].self, from: data)
        } catch {
            return nil
        }
    }

    private static func makeStorageURL() -> URL {
        let baseDirectory =
            FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)

        return baseDirectory
            .appendingPathComponent("multiTask", isDirectory: true)
            .appendingPathComponent("task-board.json", isDirectory: false)
    }
}

struct TaskColumn: Identifiable, Codable {
    let id: UUID
    var title: String
    let subtitle: String
    var tasks: [TaskItem]

    init(id: UUID = UUID(), title: String, subtitle: String, tasks: [TaskItem]) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.tasks = tasks
    }

    static let defaultColumns: [TaskColumn] = [
        TaskColumn(
            title: "A 视图",
            subtitle: "深度工作区",
            tasks: [
                TaskItem(title: "多窗口结构梳理", isDone: true),
                TaskItem(title: "任务优先级标记", isDone: false),
                TaskItem(title: "底部快捷输入", isDone: false)
            ]
        ),
        TaskColumn(
            title: "B 视图",
            subtitle: "流转任务区",
            tasks: [
                TaskItem(title: "接口联调清单", isDone: false),
                TaskItem(title: "设计验收回看", isDone: true),
                TaskItem(title: "收口事项", isDone: false)
            ]
        ),
        TaskColumn(
            title: "C 视图",
            subtitle: "轻量提醒区",
            tasks: [
                TaskItem(title: "明日准备", isDone: false),
                TaskItem(title: "固定例行项", isDone: false)
            ]
        )
    ]
}

struct TaskItem: Identifiable, Codable {
    let id: UUID
    let title: String
    var isDone: Bool
    var createdAt: Date
    var completedAt: Date?

    init(
        id: UUID = UUID(),
        title: String,
        isDone: Bool,
        createdAt: Date = Date(),
        completedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.isDone = isDone
        self.createdAt = createdAt
        self.completedAt = (isDone && completedAt == nil) ? createdAt : completedAt
    }

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case isDone
        case createdAt
        case completedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        isDone = try container.decode(Bool.self, forKey: .isDone)
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        completedAt = try container.decodeIfPresent(Date.self, forKey: .completedAt)
    }
}
