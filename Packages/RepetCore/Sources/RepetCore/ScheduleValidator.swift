import Foundation

/// Проверка пересечений занятий одного преподавателя.
public enum ScheduleValidator {
    /// Два интервала [a.start, a.end) и [b.start, b.end) пересекаются.
    public static func overlaps(_ a: Lesson, _ b: Lesson) -> Bool {
        a.start < b.end && b.start < a.end
    }

    /// Возвращает первое занятие, с которым конфликтует `candidate`.
    /// Отменённые занятия и сама редактируемая запись не учитываются.
    public static func conflict(for candidate: Lesson, in lessons: [Lesson]) -> Lesson? {
        guard candidate.status != .canceled else { return nil }
        return lessons
            .filter { $0.tutorId == candidate.tutorId && $0.id != candidate.id && $0.status != .canceled }
            .sorted { $0.start < $1.start }
            .first { overlaps($0, candidate) }
    }
}
