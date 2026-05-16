//
//  ContentView.swift
//  multiTask
//
//  Created by wangyong on 2026/4/23.
//

import AppKit
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var controller: TopDropController
    @EnvironmentObject private var store: TaskBoardStore
    @State private var isAddingColumn = false
    @State private var newColumnTitle = ""
    @FocusState private var isColumnTitleFocused: Bool

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.clear

            if controller.isExpanded {
                boardPanel
                    .frame(width: controller.panelWidth, height: controller.expandedHeight, alignment: .topTrailing)
            }
        }
        .background(WindowAccessor { window in
            controller.attach(window: window)
        })
    }

    private var boardPanel: some View {
        GeometryReader { proxy in
            let spacing: CGFloat = 14
            let horizontalPadding: CGFloat = 32
            let addColumnReservedWidth: CGFloat = isAddingColumn ? 164 : 54
            let columnsAvailableWidth = proxy.size.width - horizontalPadding - addColumnReservedWidth
            let laneWidth = laneWidth(for: columnsAvailableWidth, spacing: spacing)

            ZStack(alignment: .topTrailing) {
                HStack(alignment: .top, spacing: spacing) {
                    ForEach(store.columns) { column in
                        TaskLaneCard(
                            column: column,
                            tint: laneTint(for: column.id),
                            canDeleteColumn: store.canDeleteColumn,
                            onToggle: { taskID in
                                store.toggleTask(columnID: column.id, taskID: taskID)
                            },
                            onDeleteTask: { taskID in
                                store.deleteTask(columnID: column.id, taskID: taskID)
                            },
                            onAddTask: { title in
                                store.addTask(title: title, to: column.id)
                            },
                            onRenameColumn: { title in
                                store.renameColumn(columnID: column.id, title: title)
                            },
                            onDeleteColumn: {
                                store.deleteColumn(columnID: column.id)
                            }
                        )
                        .frame(width: laneWidth, height: proxy.size.height - 32)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(.trailing, addColumnReservedWidth)

                controlColumn
                    .padding(.top, 10)
                    .padding(.trailing, 10)
            }
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        }
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.08, green: 0.1, blue: 0.16).opacity(0.97),
                    Color(red: 0.05, green: 0.07, blue: 0.11).opacity(0.95)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 28, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(.white.opacity(0.1), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.34), radius: 28, y: 18)
    }

    private var controlColumn: some View {
        VStack(alignment: .trailing, spacing: 8) {
            if isAddingColumn {
                addColumnPopover
            }

            addColumnButton
            quitButton
        }
    }

    private var addColumnPopover: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack(alignment: .leading) {
                if newColumnTitle.isEmpty {
                    Text("列标题")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.42))
                        .padding(.horizontal, 10)
                        .allowsHitTesting(false)
                }

                TextField("", text: $newColumnTitle)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 9)
                    .background(.black.opacity(0.24), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(isColumnTitleFocused ? Color(red: 0.36, green: 0.66, blue: 1.0).opacity(0.72) : .white.opacity(0.1), lineWidth: 1)
                    }
                    .focused($isColumnTitleFocused)
                    .onSubmit(confirmAddColumn)
            }
            .frame(width: 136)

            HStack(spacing: 8) {
                Button {
                    confirmAddColumn()
                } label: {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(.white)
                        .frame(width: 64, height: 28)
                        .background(Color(red: 0.36, green: 0.66, blue: 1.0).opacity(0.82), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .help("添加列")

                Button {
                    cancelAddColumn()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(.white.opacity(0.78))
                        .frame(width: 64, height: 28)
                        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .help("取消")
            }
        }
        .padding(10)
        .frame(width: 156)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .background(.black.opacity(0.22), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.white.opacity(0.08), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.2), radius: 14, y: 8)
        .onAppear {
            isColumnTitleFocused = true
        }
    }

    private var addColumnButton: some View {
        Button {
            isAddingColumn.toggle()
        } label: {
            Image(systemName: isAddingColumn ? "xmark" : "plus")
                .font(.system(size: 14, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(
                    store.canAddColumn
                        ? Color(red: 0.36, green: 0.66, blue: 1.0).opacity(0.24)
                        : .white.opacity(0.06),
                    in: Circle()
                )
                .overlay {
                    Circle()
                        .stroke(
                            store.canAddColumn ? Color(red: 0.36, green: 0.66, blue: 1.0).opacity(0.3) : .white.opacity(0.08),
                            lineWidth: 1
                        )
                }
        }
        .buttonStyle(.plain)
        .disabled(!store.canAddColumn && !isAddingColumn)
        .opacity((store.canAddColumn || isAddingColumn) ? 1 : 0.55)
    }

    private var quitButton: some View {
        Button {
            NSApplication.shared.terminate(nil)
        } label: {
            Image(systemName: "power")
                .font(.system(size: 13, weight: .black))
                .foregroundStyle(.white.opacity(0.82))
                .frame(width: 40, height: 40)
                .background(Color(red: 0.86, green: 0.27, blue: 0.31).opacity(0.2), in: Circle())
                .overlay {
                    Circle()
                        .stroke(Color(red: 0.86, green: 0.27, blue: 0.31).opacity(0.34), lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
        .help("退出 multiTask")
    }

    private func laneTint(for id: UUID) -> Color {
        let palette: [Color] = [
            Color(red: 0.97, green: 0.65, blue: 0.36),
            Color(red: 0.28, green: 0.82, blue: 0.69),
            Color(red: 0.36, green: 0.66, blue: 1.0)
        ]

        let index = store.columns.firstIndex(where: { $0.id == id }) ?? 0
        return palette[index % palette.count]
    }

    private func laneWidth(for totalWidth: CGFloat, spacing: CGFloat) -> CGFloat {
        let count = max(store.columns.count, 1)
        let availableWidth = totalWidth - (CGFloat(count - 1) * spacing)
        return max(availableWidth / CGFloat(count), 0)
    }

    private func confirmAddColumn() {
        if store.addColumn(title: newColumnTitle) {
            newColumnTitle = ""
            isAddingColumn = false
            isColumnTitleFocused = false
        }
    }

    private func cancelAddColumn() {
        newColumnTitle = ""
        isAddingColumn = false
        isColumnTitleFocused = false
    }
}

private struct TaskLaneCard: View {
    let column: TaskColumn
    let tint: Color
    let canDeleteColumn: Bool
    let onToggle: (TaskItem.ID) -> Void
    let onDeleteTask: (TaskItem.ID) -> Void
    let onAddTask: (String) -> Void
    let onRenameColumn: (String) -> Void
    let onDeleteColumn: () -> Void

    @State private var draftTitle = ""
    @State private var draftColumnTitle = ""
    @State private var isRenamingTitle = false
    @FocusState private var isInputFocused: Bool
    @FocusState private var isTitleFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    if isRenamingTitle {
                        TextField("", text: $draftColumnTitle)
                            .textFieldStyle(.plain)
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .frame(minWidth: 160, alignment: .leading)
                            .background(.black.opacity(0.2), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(tint.opacity(0.75), lineWidth: 1.4)
                            }
                            .shadow(color: tint.opacity(0.18), radius: 10, y: 4)
                            .focused($isTitleFocused)
                            .onSubmit(commitColumnRename)
                            .onAppear {
                                if draftColumnTitle.isEmpty {
                                    draftColumnTitle = column.title
                                }
                                isTitleFocused = true
                            }
                    } else {
                        Text(column.title)
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .contentShape(Rectangle())
                            .help("点击重命名")
                            .onTapGesture {
                                draftColumnTitle = column.title
                                isRenamingTitle = true
                            }
                    }
                }

                Spacer(minLength: 12)

                HStack(spacing: 8) {
                    Text("\(column.tasks.count)")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(tint.opacity(0.22), in: Circle())
                        .overlay {
                            Circle()
                                .stroke(tint.opacity(0.4), lineWidth: 1)
                        }

                    Button(action: onDeleteColumn) {
                        Image(systemName: "trash")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white.opacity(0.82))
                            .frame(width: 30, height: 30)
                            .background(Color(red: 0.86, green: 0.27, blue: 0.31).opacity(0.22), in: Circle())
                            .overlay {
                                Circle()
                                    .stroke(Color(red: 0.86, green: 0.27, blue: 0.31).opacity(0.34), lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .disabled(!canDeleteColumn)
                    .opacity(canDeleteColumn ? 1 : 0.35)
                    .help(canDeleteColumn ? "删除整列" : "至少保留一列")
                }
            }

            ScrollViewReader { scrollProxy in
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 10) {
                        ForEach(column.tasks) { task in
                            TaskRow(
                                task: task,
                                tint: tint,
                                onToggle: { onToggle(task.id) },
                                onDelete: { onDeleteTask(task.id) }
                            )
                            .id(task.id)
                        }
                    }
                }
                .onChange(of: column.tasks.count) { oldCount, newCount in
                    guard newCount > oldCount, let latestID = column.tasks.last?.id else { return }
                    withAnimation(.easeOut(duration: 0.22)) {
                        scrollProxy.scrollTo(latestID, anchor: .bottom)
                    }
                }
            }
            .frame(maxHeight: .infinity)

            VStack(spacing: 10) {
                TextField("", text: $draftTitle)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(.black.opacity(0.18), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(alignment: .leading) {
                        if draftTitle.isEmpty {
                            Text("快速添加一个任务")
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.42))
                                .padding(.horizontal, 14)
                                .allowsHitTesting(false)
                        }
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(isInputFocused ? tint.opacity(0.62) : .white.opacity(0.08), lineWidth: 1)
                    }
                    .focused($isInputFocused)
                    .onSubmit(addDraftTask)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(
            LinearGradient(
                colors: [
                    tint.opacity(0.14),
                    .white.opacity(0.04)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(.white.opacity(0.08), lineWidth: 1)
        }
        .onChange(of: isTitleFocused) { _, isFocused in
            if !isFocused && isRenamingTitle {
                commitColumnRename()
            }
        }
    }

    private func addDraftTask() {
        let trimmedTitle = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return }
        onAddTask(trimmedTitle)
        draftTitle = ""
    }

    private func commitColumnRename() {
        let trimmedTitle = draftColumnTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedTitle.isEmpty {
            onRenameColumn(trimmedTitle)
        } else {
            draftColumnTitle = column.title
        }
        isRenamingTitle = false
        isTitleFocused = false
    }
}

private struct TaskRow: View {
    let task: TaskItem
    let tint: Color
    let onToggle: () -> Void
    let onDelete: () -> Void

    @State private var isHovering = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: task.isDone ? "checkmark.square.fill" : "square")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(task.isDone ? tint : .white.opacity(0.7))
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .strikethrough(task.isDone, color: .white.opacity(0.5))
                    .lineLimit(2)
            }

            Spacer(minLength: 0)

            timestampLabel

            Button(action: onDelete) {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(width: 24, height: 24)
                    .background(.white.opacity(0.04), in: Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(task.isDone ? tint.opacity(0.12) : .black.opacity(0.2), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(task.isDone ? tint.opacity(0.3) : .white.opacity(0.06), lineWidth: 1)
        }
        .onHover { hovering in
            isHovering = hovering
        }
        .animation(.easeInOut(duration: 0.18), value: isHovering)
    }

    private var timestampLabel: some View {
        Group {
            if isHovering {
                VStack(alignment: .trailing, spacing: 1) {
                    HStack(spacing: 4) {
                        Text("创")
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.45))
                        Text(TaskRow.fullFormatter.string(from: task.createdAt))
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white.opacity(0.78))
                    }
                    if task.isDone {
                        HStack(spacing: 4) {
                            Text("完")
                                .font(.system(size: 9, weight: .bold, design: .rounded))
                                .foregroundStyle(tint.opacity(0.7))
                            Text(task.completedAt.map(TaskRow.fullFormatter.string(from:)) ?? "—")
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(tint.opacity(0.95))
                        }
                    }
                }
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
            } else {
                HStack(spacing: 3) {
                    if task.isDone {
                        Image(systemName: "checkmark")
                            .font(.system(size: 9, weight: .black))
                    }
                    Text(TaskRow.shortRelative(from: task.isDone ? (task.completedAt ?? task.createdAt) : task.createdAt))
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
                .foregroundStyle(task.isDone ? tint.opacity(0.9) : .white.opacity(0.45))
            }
        }
        .padding(.top, 2)
    }

    private var displayedTimestamp: String {
        if isHovering {
            let createdText = TaskRow.fullFormatter.string(from: task.createdAt)
            if let completedAt = task.completedAt, task.isDone {
                return "\(createdText) → \(TaskRow.fullFormatter.string(from: completedAt))"
            }
            return createdText
        }

        let referenceDate = task.isDone ? (task.completedAt ?? task.createdAt) : task.createdAt
        return TaskRow.shortRelative(from: referenceDate)
    }

    private static let fullFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "MM/dd HH:mm"
        return formatter
    }()

    private static let shortDayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "MM/dd"
        return formatter
    }()

    private static func shortRelative(from date: Date) -> String {
        let now = Date()
        let interval = now.timeIntervalSince(date)
        let absInterval = abs(interval)

        if absInterval < 60 {
            return "刚刚"
        }
        if absInterval < 3600 {
            return "\(Int(absInterval / 60))m"
        }
        if absInterval < 86_400 {
            return "\(Int(absInterval / 3600))h"
        }

        let calendar = Calendar.current
        if let days = calendar.dateComponents([.day], from: date, to: now).day {
            if days == 1 { return "昨天" }
            if days < 7 { return "\(days)d" }
        }

        return shortDayFormatter.string(from: date)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(TopDropController())
            .environmentObject(TaskBoardStore())
    }
}
