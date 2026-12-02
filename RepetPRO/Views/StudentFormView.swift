import SwiftUI
import RepetCore

/// Форма добавления / редактирования ученика.
struct StudentFormView: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    let student: Student?

    @State private var fullName = ""
    @State private var subject = ""
    @State private var grade = ""
    @State private var phone = ""
    @State private var parent = ""
    @State private var goal = ""
    @State private var price = 1500
    @State private var archived = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Ученик") {
                    TextField("ФИО *", text: $fullName).accessibilityIdentifier("fullName")
                    TextField("Предмет *", text: $subject).accessibilityIdentifier("subject")
                    TextField("Класс / уровень", text: $grade)
                }
                Section("Контакты") {
                    TextField("Телефон", text: $phone).keyboardType(.phonePad)
                    TextField("Контакт родителя", text: $parent)
                }
                Section("Обучение") {
                    TextField("Цель обучения", text: $goal, axis: .vertical)
                    Stepper("Стоимость: \(Theme.rub(price))", value: $price, in: 0...20000, step: 100)
                }
                if student != nil {
                    Toggle("В архиве", isOn: $archived)
                }
            }
            .navigationTitle(student == nil ? "Новый ученик" : "Редактирование")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить", action: save).accessibilityIdentifier("saveStudent")
                }
            }
            .onAppear(perform: fill)
        }
    }

    private func fill() {
        guard let s = student else { return }
        fullName = s.fullName; subject = s.subject; grade = s.grade; phone = s.phone
        parent = s.parentContact; goal = s.goal; price = s.pricePerLesson; archived = s.isArchived
    }

    private func save() {
        let ok = vm.perform {
            if var s = student {
                s.fullName = fullName; s.subject = subject; s.grade = grade; s.phone = phone
                s.parentContact = parent; s.goal = goal; s.pricePerLesson = price; s.isArchived = archived
                try vm.repo.updateStudent(s)
            } else {
                try vm.repo.addStudent(fullName: fullName, subject: subject, grade: grade, phone: phone,
                                       parentContact: parent, goal: goal, pricePerLesson: price)
            }
        }
        if ok { dismiss() }
    }
}
