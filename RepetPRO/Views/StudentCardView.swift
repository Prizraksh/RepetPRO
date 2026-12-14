import SwiftUI
import RepetCore

/// Карточка ученика (требования — docs/requirements-student-card.md).
/// Заголовок с ФИО и кнопкой [Редактировать], сведения сгруппированы по вкладкам.
struct StudentCardView: View {
    enum Tab: String, CaseIterable { case info = "Основное", lessons = "Занятия", homework = "Задания" }

    @EnvironmentObject var vm: AppViewModel
    let studentId: UUID
    @State private var tab: Tab = .info
    @State private var showEdit = false
    @State private var showAddLesson = false
    @State private var showAddHomework = false
    @State private var infoExpanded = true
    @State private var studyExpanded = true

    var body: some View {
        let _ = vm.revision
        if let s = vm.repo.student(studentId) {
            List {
                Section {
                    HStack(spacing: 16) {
                        Avatar(student: s, size: 64)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(s.fullName).font(.title2.bold())
                            Text([s.subject, s.grade].filter { !$0.isEmpty }.joined(separator: " · "))
                                .foregroundStyle(.secondary)
                            if s.isArchived { Pill(text: "В архиве", color: .gray) }
                        }
                    }
                    Picker("Вкладка", selection: $tab) {
                        ForEach(Tab.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                }
                switch tab {
                case .info: infoSections(s)
                case .lessons: lessonsSection(s)
                case .homework: homeworkSection(s)
                }
            }
            .navigationTitle("Карточка ученика")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("Редактировать") { showEdit = true }.accessibilityIdentifier("editStudent")
            }
            .sheet(isPresented: $showEdit) { StudentFormView(student: s) }
            .sheet(isPresented: $showAddLesson) { LessonFormView(lesson: nil, presetStudentId: s.id, presetDate: Date()) }
            .sheet(isPresented: $showAddHomework) { HomeworkFormView(studentId: s.id) }
        } else {
            ContentUnavailableView("Ученик не найден", systemImage: "person.slash")
        }
    }

    @ViewBuilder private func infoSections(_ s: Student) -> some View {
        Section {
            if infoExpanded {
                row("Телефон", s.phone)
                row("Контакт родителя", s.parentContact)
                row("Добавлен", Theme.format(s.createdAt, "d MMMM yyyy"))
            }
        } header: { collapsibleHeader("Информация об ученике", $infoExpanded) }
        Section {
            if studyExpanded {
                row("Предмет", s.subject)
                row("Класс / уровень", s.grade)
                row("Цель обучения", s.goal)
                row("Стоимость занятия", Theme.rub(s.pricePerLesson))
                let lessons = vm.repo.lessons(for: s.id)
                row("Проведено занятий", "\(lessons.filter { $0.status == .done }.count)")
                row("Невыполненных заданий", "\(vm.repo.homeworks(for: s.id, status: .assigned).count)")
            }
        } header: { collapsibleHeader("Учебные данные", $studyExpanded) }
    }

    /// Заголовок группы с шевроном: нажатие сворачивает и разворачивает группу.
    private func collapsibleHeader(_ title: String, _ expanded: Binding<Bool>) -> some View {
        Button { withAnimation { expanded.wrappedValue.toggle() } } label: {
            HStack {
                Text(title)
                Spacer()
                Image(systemName: "chevron.down")
                    .rotationEffect(.degrees(expanded.wrappedValue ? 0 : -90))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("group-\(title)")
    }

    private func row(_ title: String, _ value: String) -> some View {
        LabeledContent(title, value: value.isEmpty ? "—" : value)
    }

    @ViewBuilder private func lessonsSection(_ s: Student) -> some View {
        Section {
            if !s.isArchived {
                Button { showAddLesson = true } label: { Label("Назначить занятие", systemImage: "calendar.badge.plus") }
            }
            ForEach(vm.repo.lessons(for: s.id)) { l in
                NavigationLink { LessonDetailView(lessonId: l.id) } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(Theme.format(l.start, "d MMM yyyy, HH:mm")).font(.headline)
                            Spacer()
                            Pill(text: l.status.rawValue, color: l.status.color)
                        }
                        Text(l.topic.isEmpty ? "Тема не указана" : l.topic).foregroundStyle(.secondary)
                    }
                }
            }
        } header: { Text("История занятий") }
    }

    @ViewBuilder private func homeworkSection(_ s: Student) -> some View {
        Section {
            Button { showAddHomework = true } label: { Label("Выдать задание", systemImage: "plus.square.on.square") }
            ForEach(vm.repo.homeworks(for: s.id)) { HomeworkRow(homework: $0, showStudent: false) }
        } header: { Text("Домашние задания") }
    }
}
