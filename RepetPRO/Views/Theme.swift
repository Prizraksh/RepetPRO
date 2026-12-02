import SwiftUI
import RepetCore

enum Theme {
    static let accent = Color(red: 0.25, green: 0.45, blue: 0.93)
    static let background = Color(.systemGroupedBackground)
    static let palette: [Color] = [.blue, .purple, .orange, .green, .pink, .teal]

    static func color(for student: Student) -> Color {
        palette[abs(student.id.hashValue) % palette.count]
    }

    static let ru: Locale = Locale(identifier: "ru_RU")

    static func format(_ date: Date, _ pattern: String) -> String {
        let f = DateFormatter()
        f.locale = ru
        f.dateFormat = pattern
        return f.string(from: date)
    }

    static func rub(_ value: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = " "
        return (f.string(from: NSNumber(value: value)) ?? "\(value)") + " ₽"
    }
}

struct Avatar: View {
    let student: Student
    var size: CGFloat = 44
    var body: some View {
        let c = Theme.color(for: student)
        Text(student.initials)
            .font(.system(size: size * 0.36, weight: .bold))
            .foregroundStyle(c)
            .frame(width: size, height: size)
            .background(c.opacity(0.15), in: Circle())
    }
}

struct Pill: View {
    let text: String
    let color: Color
    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 8).padding(.vertical, 3)
            .foregroundStyle(color)
            .background(color.opacity(0.15), in: Capsule())
    }
}

extension HomeworkStatus {
    var color: Color {
        switch self {
        case .assigned: return .orange
        case .submitted: return .blue
        case .checked: return .green
        }
    }
}

extension LessonStatus {
    var color: Color {
        switch self {
        case .planned: return Theme.accent
        case .done: return .green
        case .canceled: return .gray
        }
    }
}

/// Строка занятия как на макете: время | ученик, предмет, формат.
struct LessonRow: View {
    @EnvironmentObject var vm: AppViewModel
    let lesson: Lesson

    var body: some View {
        let student = vm.repo.student(lesson.studentId)
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(Theme.format(lesson.start, "HH:mm")).font(.title3.weight(.semibold)).monospacedDigit()
                Text("\(lesson.durationMinutes) мин").font(.caption).foregroundStyle(.secondary)
            }
            .frame(width: 64, alignment: .leading)
            RoundedRectangle(cornerRadius: 2).fill(lesson.status.color).frame(width: 3)
            VStack(alignment: .leading, spacing: 4) {
                Text(student?.fullName ?? "—").font(.headline)
                    .strikethrough(lesson.status == .canceled)
                Text("\(student?.subject ?? "") · \(lesson.format.rawValue)")
                    .font(.subheadline).foregroundStyle(.secondary)
                HStack {
                    if lesson.status != .planned { Pill(text: lesson.status.rawValue, color: lesson.status.color) }
                    if lesson.isPaid { Pill(text: "Оплачено", color: .green) }
                    else if lesson.status == .done { Pill(text: "Ожидает оплаты", color: .orange) }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
    }
}
