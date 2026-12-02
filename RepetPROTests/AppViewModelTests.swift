import XCTest
import RepetCore
@testable import RepetPRO

@MainActor
final class AppViewModelTests: XCTestCase {
    func testRegisterAndDemoData() {
        let vm = AppViewModel(storage: InMemoryStorage())
        XCTAssertFalse(vm.isLoggedIn)
        XCTAssertTrue(vm.register(name: "Герман", email: "g@t.ru", password: "123456"))
        XCTAssertTrue(vm.isLoggedIn)
        vm.loadDemoData()
        XCTAssertNil(vm.errorMessage)
        XCTAssertEqual(vm.repo.students().count, 4)
        XCTAssertEqual(vm.repo.unpaidAmount, 4500)
    }

    func testErrorIsShownToUser() {
        let vm = AppViewModel(storage: InMemoryStorage())
        XCTAssertFalse(vm.login(email: "no@user.ru", password: "123456"))
        XCTAssertEqual(vm.errorMessage, "Неверная почта или пароль")
    }
}
