import XCTest
@testable import RepetCore

final class ScheduleTests: XCTestCase {
    var repo: TutorRepository!
    var student: Student!
    let base = Date(timeIntervalSince1970: 1_791_360_000) // фиксированная дата

    override func setUpWithError() throws {
        repo = TutorRepository(storage: InMemoryStorage())
        try repo.register(name: "Герман", email: "g@t.ru", password: "123456")
        student = try repo.addStudent(fullName: "Анна Смирнова", subject: "Математика")
    }

    private func lesson(at minutes: Int, duration: Int = 60) -> Lesson {
        Lesson(tutorId: repo.currentTutor!.id, studentId: student.id,
               start: base.addingTimeInterval(TimeInterval(minutes * 60)), durationMinutes: duration)
    }

    func testOverlappingLessonRejected() throws {
        try repo.saveLesson(lesson(at: 0))
        XCTAssertThrowsError(try repo.saveLesson(lesson(at: 30))) { error in
            guard case .scheduleConflict = error as? RepetError else { return XCTFail("ожидался конфликт") }
        }
    }

    func testBackToBackLessonsAllowed() throws {
        try repo.saveLesson(lesson(at: 0))
        XCTAssertNoThrow(try repo.saveLesson(lesson(at: 60)), "Занятие встык не является пересечением")
    }

    func testCanceledLessonDoesNotBlock() throws {
        var l = lesson(at: 0)
        l.status = .canceled
        try repo.saveLesson(l)
        XCTAssertNoThrow(try repo.saveLesson(lesson(at: 15)))
    }

    func testMovingLessonDoesNotConflictWithItself() throws {
        var l = try repo.saveLesson(lesson(at: 0))
        l.start = l.start.addingTimeInterval(30 * 60) // перенос на 30 минут
        XCTAssertNoThrow(try repo.saveLesson(l))
        XCTAssertEqual(repo.data.lessons.count, 1)
    }

    func testOtherTutorLessonsDoNotConflict() throws {
        try repo.saveLesson(lesson(at: 0))
        try repo.logout()
        try repo.register(name: "Другой", email: "o@t.ru", password: "123456")
        let s2 = try repo.addStudent(fullName: "Пётр", subject: "Физика")
        let l2 = Lesson(tutorId: repo.currentTutor!.id, studentId: s2.id, start: base)
        XCTAssertNoThrow(try repo.saveLesson(l2))
    }

    func testUnpaidAmount() throws {
        var a = lesson(at: 0); a.status = .done; a.price = 1500
        var b = lesson(at: 120); b.status = .done; b.price = 2000; b.isPaid = true
        var c = lesson(at: 240); c.status = .done; c.price = 3000
        try [a, b, c].forEach { try repo.saveLesson($0) }
        XCTAssertEqual(repo.unpaidAmount, 4500)
    }
}
