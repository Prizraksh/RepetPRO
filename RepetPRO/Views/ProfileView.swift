import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var confirmLogout = false

    var body: some View {
        let _ = vm.revision
        NavigationStack {
            List {
                if let t = vm.tutor {
                    Section("Преподаватель") {
                        LabeledContent("Имя", value: t.name)
                        LabeledContent("Почта", value: t.email)
                    }
                }
                Section("Статистика") {
                    LabeledContent("Активных учеников", value: "\(vm.repo.students().count)")
                    LabeledContent("Всего занятий", value: "\(vm.repo.data.lessons.filter { $0.tutorId == vm.tutor?.id }.count)")
                    LabeledContent("Заданий на проверке", value: "\(vm.repo.homeworks(status: .submitted).count)")
                }
                Section {
                    if vm.repo.students(includeArchived: true).isEmpty {
                        Button("Заполнить демо-данными") { vm.loadDemoData() }
                    }
                    Button("Выйти из аккаунта", role: .destructive) { confirmLogout = true }
                }
            }
            .navigationTitle("Профиль")
            .confirmationDialog("Выйти из аккаунта?", isPresented: $confirmLogout, titleVisibility: .visible) {
                Button("Выйти", role: .destructive) { vm.logout() }
            }
        }
    }
}
