import Foundation

public enum RepetError: LocalizedError, Equatable {
    case invalidEmail
    case weakPassword
    case emptyName
    case emailTaken
    case wrongCredentials
    case notAuthorized
    case emptyField(String)
    case scheduleConflict(with: Lesson)
    case notFound

    public var errorDescription: String? {
        switch self {
        case .invalidEmail: return "Некорректный адрес электронной почты"
        case .weakPassword: return "Пароль должен содержать не менее 6 символов"
        case .emptyName: return "Укажите имя"
        case .emailTaken: return "Пользователь с такой почтой уже зарегистрирован"
        case .wrongCredentials: return "Неверная почта или пароль"
        case .notAuthorized: return "Необходимо войти в аккаунт"
        case .emptyField(let name): return "Заполните поле «\(name)»"
        case .scheduleConflict(let lesson):
            let f = DateFormatter()
            f.locale = Locale(identifier: "ru_RU")
            f.dateFormat = "d MMM, HH:mm"
            return "Занятие пересекается с другим занятием (\(f.string(from: lesson.start)))"
        case .notFound: return "Запись не найдена"
        }
    }
}
