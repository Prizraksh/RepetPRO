import SwiftUI
import RepetCore

/// Создание / перенос занятия. При сохранении проверяются пересечения в расписании.
struct LessonFormView: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    let lesson: Lesson?
    let presetStudentId: UUID?
    let presetDate: Date

    @State private var studentId: UUID?
    @State private var start = Date()
    @State private var duration = 60
    @State private var format: LessonFormat = .online
    @State private var price = 1500

    var body: some View {
        let students = vm.repo.students()
        NavigationStack {
            Form {
                Picker("Ученик", selection: $studentId) {
                    Text("Не выбран").tag(UUID?.none)
                    ForEach(students) { Text($0.fullName).tag(Optional($0.id)) }
                }
                .onChange(of: studentId) { _, id in
                    if lesson == nil, let s = students.first(where: { $0.id == id }) { price = s.pricePerLesson }
                }
                DatePicker("Начало", selection: $start, displayedComponents: [.date, .hourAndMinute])
                Stepper("Длительность: \(duration) мин", value: $duration, in: 15...240, step: 15)
                Picker("Формат", selection: $format) {
                    ForEach(LessonFormat.allCases, id: \.self) { Text($0.rawValue) }
                }
                .pickerStyle(.segmented)
                Stepper("Стоимость: \(Theme.rub(price))", value: $price, in: 0...20000, step: 100)
            }
            .navigationTitle(lesson == nil ? "Новое занятие" : "Перенос занятия")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Сохранить", action: save) }
            }
            .onAppear {
                if let l = lesson {
                    studentId = l.studentId; start = l.start; duration = l.durationMinutes; format = l.format; price = l.price
                } else {
                    studentId = presetStudentId
                    if let id = presetStudentId, let s = vm.repo.student(id) { price = s.pricePerLesson }
                    let cal = Calendar.current
                    let hour = max(cal.component(.hour, from: Date()) + 1, 9)
                    start = cal.date(bySettingHour: min(hour, 20), minute: 0, second: 0, of: presetDate) ?? presetDate
                }
            }
        }
    }

    private func save() {
        guard let sid = studentId, let tid = vm.tutor?.id else { vm.errorMessage = "Выберите ученика"; return }
        var l = lesson ?? Lesson(tutorId: tid, studentId: sid, start: start)
        l.studentId = sid; l.start = start; l.durationMinutes = duration; l.format = format; l.price = price
        if vm.perform({ try vm.repo.saveLesson(l) }) { dismiss() }
    }
}

/// Подробности занятия: тема, заметки, статус, оплата, задания.
struct LessonDetailView: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    let lessonId: UUID
    @State private var topic = ""
    @State private var notes = ""
    @State private var showMove = false
    @State private var showHomework = false

    var body: some View {
        let _ = vm.revision
        if let l = vm.repo.data.lessons.first(where: { $0.id == lessonId }), let s = vm.repo.student(l.studentId) {
            Form {
                Section {
                    HStack(spacing: 12) {
                        Avatar(student: s)
                        VStack(alignment: .leading) {
                            Text(s.fullName).font(.headline)
                            Text("\(Theme.format(l.start, "d MMMM, HH:mm")) · \(l.durationMinutes) мин · \(l.format.rawValue)")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    Picker("Статус", selection: Binding(get: { l.status }, set: { new in update(l) { $0.status = new } })) {
                        ForEach(LessonStatus.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    Toggle("Оплачено (\(Theme.rub(l.price)))", isOn: Binding(get: { l.isPaid }, set: { v in update(l) { $0.isPaid = v } }))
                    Button("Перенести занятие") { showMove = true }
                }
                Section("Тема и заметки") {
                    TextField("Тема занятия", text: $topic)
                    TextField("Заметки о пройденном", text: $notes, axis: .vertical).lineLimit(3...8)
                    Button("Сохранить заметки") { update(l) { $0.topic = topic; $0.notes = notes } }
                        .disabled(topic == l.topic && notes == l.notes)
                }
                Section("Домашнее задание") {
                    ForEach(vm.repo.homeworks(for: s.id).filter { $0.lessonId == l.id }) { HomeworkRow(homework: $0, showStudent: false) }
                    Button { showHomework = true } label: { Label("Выдать задание", systemImage: "plus") }
                }
                Section {
                    Button("Удалить занятие", role: .destructive) {
                        if vm.perform({ try vm.repo.deleteLesson(l.id) }) { dismiss() }
                    }
                }
            }
            .navigationTitle("Занятие")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { topic = l.topic; notes = l.notes }
            .sheet(isPresented: $showMove) { LessonFormView(lesson: l, presetStudentId: l.studentId, presetDate: l.start) }
            .sheet(isPresented: $showHomework) { HomeworkFormView(studentId: s.id, lessonId: l.id) }
        } else {
            ContentUnavailableView("Занятие удалено", systemImage: "calendar.badge.minus")
        }
    }

    private func update(_ lesson: Lesson, _ change: (inout Lesson) -> Void) {
        var l = lesson
        change(&l)
        vm.perform { try vm.repo.saveLesson(l) }
    }
}
