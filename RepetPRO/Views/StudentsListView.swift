import SwiftUI
import RepetCore

/// Список учеников с поиском по имени и предмету.
struct StudentsListView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var search = ""
    @State private var showArchived = false
    @State private var showAdd = false
    @State private var path: [Student] = []

    var body: some View {
        let _ = vm.revision
        let students = vm.repo.students(includeArchived: showArchived, search: search)
        NavigationStack(path: $path) {
            List {
                Section {
                    Button { showAdd = true } label: {
                        Label("Добавить ученика", systemImage: "plus")
                            .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                    .accessibilityIdentifier("addStudent")
                }
                Section {
                    ForEach(students) { s in
                        NavigationLink(value: s) { StudentRow(student: s) }
                    }
                } footer: {
                    if students.isEmpty { Text(search.isEmpty ? "Пока нет учеников" : "Ничего не найдено") }
                }
            }
            .navigationTitle("Ученики")
            .searchable(text: $search, prompt: "Поиск по имени")
            .toolbar {
                Toggle(isOn: $showArchived) { Image(systemName: "archivebox") }
                    .toggleStyle(.button)
            }
            .navigationDestination(for: Student.self) { StudentCardView(studentId: $0.id) }
            .sheet(isPresented: $showAdd) { StudentFormView(student: nil) }
            .onAppear {
                if CommandLine.arguments.contains("-openCard"), path.isEmpty, let first = students.first(where: { !$0.phone.isEmpty }) ?? students.first { path = [first] }
            }
        }
    }
}

struct StudentRow: View {
    @EnvironmentObject var vm: AppViewModel
    let student: Student
    var body: some View {
        HStack(spacing: 14) {
            Avatar(student: student)
            VStack(alignment: .leading, spacing: 3) {
                Text(student.fullName).font(.headline)
                Text(student.subject).foregroundStyle(.secondary)
                if student.isArchived {
                    Pill(text: "В архиве", color: .gray)
                } else if let next = vm.repo.nextLesson(for: student.id) {
                    Text("Следующее: \(Theme.format(next.start, "d MMM, HH:mm"))")
                        .font(.caption).foregroundStyle(Theme.accent)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
