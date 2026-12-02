import XCTest
@testable import RepetCore

final class AuthTests: XCTestCase {
    var repo: TutorRepository!

    override func setUp() { repo = TutorRepository(storage: InMemoryStorage()) }

    func testRegisterLogsInTutor() throws {
        let t = try repo.register(name: "Герман", email: "German@Mail.ru", password: "secret1")
        XCTAssertEqual(repo.currentTutor, t)
        XCTAssertEqual(t.email, "german@mail.ru")
        XCTAssertNotEqual(t.passwordHash, "secret1", "Пароль не хранится в открытом виде")
    }

    func testRegisterValidation() {
        XCTAssertThrowsError(try repo.register(name: "", email: "a@b.ru", password: "123456")) {
            XCTAssertEqual($0 as? RepetError, .emptyName)
        }
        XCTAssertThrowsError(try repo.register(name: "A", email: "not-email", password: "123456")) {
            XCTAssertEqual($0 as? RepetError, .invalidEmail)
        }
        XCTAssertThrowsError(try repo.register(name: "A", email: "a@b.ru", password: "123")) {
            XCTAssertEqual($0 as? RepetError, .weakPassword)
        }
    }

    func testDuplicateEmailRejected() throws {
        try repo.register(name: "A", email: "a@b.ru", password: "123456")
        XCTAssertThrowsError(try repo.register(name: "B", email: "A@B.ru", password: "654321")) {
            XCTAssertEqual($0 as? RepetError, .emailTaken)
        }
    }

    func testLoginLogout() throws {
        try repo.register(name: "A", email: "a@b.ru", password: "123456")
        try repo.logout()
        XCTAssertNil(repo.currentTutor)
        XCTAssertThrowsError(try repo.login(email: "a@b.ru", password: "wrong!")) {
            XCTAssertEqual($0 as? RepetError, .wrongCredentials)
        }
        try repo.login(email: "a@b.ru", password: "123456")
        XCTAssertNotNil(repo.currentTutor)
    }

    func testUpdateTutorName() throws {
        try repo.register(name: "Старое имя", email: "a@b.ru", password: "123456")
        try repo.updateTutorName("Герман Григорьев")
        XCTAssertEqual(repo.currentTutor?.name, "Герман Григорьев")
        XCTAssertThrowsError(try repo.updateTutorName("  "))
    }

    func testActionsRequireLogin() {
        XCTAssertThrowsError(try repo.addStudent(fullName: "Иван", subject: "Математика")) {
            XCTAssertEqual($0 as? RepetError, .notAuthorized)
        }
    }
}
