import XCTest
@testable import RepetCore

final class StudentHomeworkTests: XCTestCase {
    var repo: TutorRepository!

    override func setUpWithError() throws {
        repo = TutorRepository(storage: InMemoryStorage())
        try repo.register(name: "Герман", email: "g@t.ru", password: "123456")
    }

    func testAddAndEditStudent() throws {
        var s = try repo.addStudent(fullName: "Иван Петров", subject: "Информатика")
        XCTAssertEqual(s.initials, "ИП")
        s.goal = "ЕГЭ 90+"
        try repo.updateStudent(s)
        XCTAssertEqual(repo.student(s.id)?.goal, "ЕГЭ 90+")
    }

    func testStudentRequiredFields() {
        XCTAssertThrowsError(try repo.addStudent(fullName: " ", subject: "Математика"))
        XCTAssertThrowsError(try repo.addStudent(fullName: "Иван", subject: ""))
    }

    func testSearchAndArchive() throws {
        try repo.addStudent(fullName: "Анна Смирнова", subject: "Математика")
        var b = try repo.addStudent(fullName: "Иван Петров", subject: "Информатика")
        XCTAssertEqual(repo.students(search: "анна").count, 1)
        XCTAssertEqual(repo.students(search: "информ").count, 1)
        b.isArchived = true
        try repo.updateStudent(b)
        XCTAssertEqual(repo.students().count, 1)
        XCTAssertEqual(repo.students(includeArchived: true).count, 2)
    }

    func testDataIsolatedBetweenTutors() throws {
        try repo.addStudent(fullName: "Анна", subject: "Математика")
        try repo.logout()
        try repo.register(name: "Другой", email: "o@t.ru", password: "123456")
        XCTAssertTrue(repo.students().isEmpty, "Чужие ученики не видны")
    }

    func testHomeworkLifecycle() throws {
        let s = try repo.addStudent(fullName: "Анна", subject: "Математика")
        let hw = try repo.addHomework(studentId: s.id, title: "№ 12–15, стр. 40")
        XCTAssertEqual(repo.homeworks(for: s.id, status: .assigned).count, 1)
        try repo.setHomeworkStatus(hw.id, .submitted)
        try repo.setHomeworkStatus(hw.id, .checked, score: 5, comment: "Отлично")
        let checked = repo.homeworks(for: s.id).first!
        XCTAssertEqual(checked.status, .checked)
        XCTAssertEqual(checked.score, 5)
        XCTAssertEqual(checked.comment, "Отлично")
    }

    func testPersistenceRoundTrip() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("repet-\(UUID()).json")
        let storage = JSONFileStorage(url: url)
        let r1 = TutorRepository(storage: storage)
        try r1.register(name: "Герман", email: "g@t.ru", password: "123456")
        try r1.addStudent(fullName: "Анна", subject: "Математика")
        let r2 = TutorRepository(storage: JSONFileStorage(url: url))
        XCTAssertEqual(r2.currentTutor?.name, "Герман")
        XCTAssertEqual(r2.students().map(\.fullName), ["Анна"])
    }
}
