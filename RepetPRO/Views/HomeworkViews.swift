import SwiftUI
import RepetCore

/// Все задания преподавателя с фильтром по статусу.
struct HomeworkListView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var filter: HomeworkStatus? = nil

    var body: some View {
        let _ = vm.revision
        NavigationStack {
            List {
                Picker("Статус", selection: $filter) {
                    Text("Все").tag(HomeworkStatus?.none)
                    ForEach(HomeworkStatus.allCases, id: \.self) { Text($0.rawValue).tag(Optional($0)) }
                }
                .pickerStyle(.segmented)
                let items = vm.repo.homeworks(status: filter)
                if items.isEmpty { Text("Заданий нет").foregroundStyle(.secondary) }
                ForEach(items) { HomeworkRow(homework: $0, showStudent: true) }
            }
            .navigationTitle("Задания")
        }
    }
}

/// Строка задания с меню смены статуса (выполнено / проверено).
struct HomeworkRow: View {
    @EnvironmentObject var vm: AppViewModel
    let homework: Homework
    let showStudent: Bool
    @State private var showCheck = false
    @State private var score = 5
    @State private var comment = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    if showStudent, let s = vm.repo.student(homework.studentId) {
                        Text(s.fullName).font(.caption).foregroundStyle(.secondary)
                    }
                    Text(homework.title).font(.headline)
                    if !homework.details.isEmpty { Text(homework.details).font(.subheadline).foregroundStyle(.secondary) }
                }
                Spacer()
                Menu {
                    Button("Выдано") { set(.assigned) }
                    Button("Выполнено учеником") { set(.submitted) }
                    Button("Проверено…") { showCheck = true }
                } label: {
                    Pill(text: homework.status.rawValue, color: homework.status.color)
                }
            }
            if homework.status == .checked {
                Text("Оценка: \(homework.score.map(String.init) ?? "—")\(homework.comment.isEmpty ? "" : " · \(homework.comment)")")
                    .font(.caption).foregroundStyle(.green)
            }
        }
        .alert("Проверка задания", isPresented: $showCheck) {
            TextField("Оценка (1–5)", value: $score, format: .number).keyboardType(.numberPad)
            TextField("Комментарий", text: $comment)
            Button("Сохранить") {
                vm.perform { try vm.repo.setHomeworkStatus(homework.id, .checked, score: min(max(score, 1), 5), comment: comment) }
            }
            Button("Отмена", role: .cancel) {}
        }
    }

    private func set(_ status: HomeworkStatus) {
        vm.perform { try vm.repo.setHomeworkStatus(homework.id, status) }
    }
}

struct HomeworkFormView: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    let studentId: UUID
    var lessonId: UUID? = nil
    @State private var title = ""
    @State private var details = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Задание *", text: $title)
                TextField("Подробности", text: $details, axis: .vertical).lineLimit(3...6)
            }
            .navigationTitle("Новое задание")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Выдать") {
                        if vm.perform({ try vm.repo.addHomework(studentId: studentId, lessonId: lessonId, title: title, details: details) }) { dismiss() }
                    }
                }
            }
        }
    }
}
