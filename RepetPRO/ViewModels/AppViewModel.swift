import Foundation
import SwiftUI
import RepetCore

/// ViewModel верхнего уровня (паттерн MVVM).
/// View подписываются на изменения, вся бизнес-логика — в RepetCore (Model).
@MainActor
final class AppViewModel: ObservableObject {
    @Published private(set) var revision = 0
    @Published var errorMessage: String?

    let repo: TutorRepository

    init(storage: DataStorage = JSONFileStorage.default()) {
        repo = TutorRepository(storage: storage)
    }

    var tutor: Tutor? { repo.currentTutor }
    var isLoggedIn: Bool { tutor != nil }

    /// Выполняет действие над моделью, обновляет экраны и показывает ошибку при неудаче.
    @discardableResult
    func perform(_ action: () throws -> Void) -> Bool {
        do {
            try action()
            revision += 1
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: Аккаунт
    func register(name: String, email: String, password: String) -> Bool {
        perform { try repo.register(name: name, email: email, password: password) }
    }
    func login(email: String, password: String) -> Bool {
        perform { try repo.login(email: email, password: password) }
    }
    func logout() { perform { try repo.logout() } }

    // MARK: Демо-данные для показа
    func loadDemoData() {
        perform {
            guard let tid = repo.currentTutor?.id else { return }
            let cal = Calendar.current
            let today = cal.startOfDay(for: Date())
            func at(_ dayOffset: Int, _ hour: Int) -> Date {
                cal.date(byAdding: .hour, value: hour, to: cal.date(byAdding: .day, value: dayOffset, to: today)!)!
            }
            let anna = try repo.addStudent(fullName: "Анна Смирнова", subject: "Математика", grade: "11 класс",
                                           phone: "+7 900 111-22-33", parentContact: "Ольга (мама)", goal: "ЕГЭ профиль 80+", pricePerLesson: 1500)
            let ivan = try repo.addStudent(fullName: "Иван Петров", subject: "Информатика", grade: "9 класс",
                                           phone: "+7 900 222-33-44", goal: "ОГЭ на 5", pricePerLesson: 1500)
            let maria = try repo.addStudent(fullName: "Мария Волкова", subject: "Математика", grade: "8 класс", pricePerLesson: 1500)
            let alex = try repo.addStudent(fullName: "Алексей Соколов", subject: "Информатика", grade: "10 класс", pricePerLesson: 1800)
            var past = Lesson(tutorId: tid, studentId: anna.id, start: at(-2, 10), topic: "Производные", notes: "Разобрали правила дифференцирования")
            past.status = .done; past.price = 1500
            var past2 = Lesson(tutorId: tid, studentId: ivan.id, start: at(-1, 12), topic: "Циклы в Python")
            past2.status = .done; past2.price = 1500
            var past3 = Lesson(tutorId: tid, studentId: maria.id, start: at(-1, 15), format: .offline, topic: "Квадратные уравнения")
            past3.status = .done; past3.price = 1500
            var paid = Lesson(tutorId: tid, studentId: alex.id, start: at(-3, 17), topic: "Системы счисления")
            paid.status = .done; paid.isPaid = true
            for l in [past, past2, past3, paid,
                      Lesson(tutorId: tid, studentId: anna.id, start: at(0, 10), topic: "Интегралы", isPaid: true),
                      Lesson(tutorId: tid, studentId: ivan.id, start: at(0, 12), topic: "Списки"),
                      Lesson(tutorId: tid, studentId: maria.id, start: at(0, 15), format: .offline, topic: "Теорема Виета"),
                      Lesson(tutorId: tid, studentId: alex.id, start: at(0, 17), topic: "Алгоритмы сортировки", price: 1800),
                      Lesson(tutorId: tid, studentId: anna.id, start: at(2, 10)),
                      Lesson(tutorId: tid, studentId: ivan.id, start: at(1, 12))] {
                try repo.saveLesson(l)
            }
            let hw1 = try repo.addHomework(studentId: anna.id, lessonId: past.id, title: "Сборник Ященко, вариант 3, № 1–12")
            try repo.setHomeworkStatus(hw1.id, .checked, score: 5, comment: "Без ошибок")
            let hw2 = try repo.addHomework(studentId: ivan.id, lessonId: past2.id, title: "Задачи 5–10 на циклы")
            try repo.setHomeworkStatus(hw2.id, .submitted)
            try repo.addHomework(studentId: maria.id, lessonId: past3.id, title: "№ 412–418")
        }
    }
}
