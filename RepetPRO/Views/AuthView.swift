import SwiftUI

/// Регистрация и вход в аккаунт преподавателя.
struct AuthView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var isRegister = false
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    HStack(spacing: 10) {
                        Text("P").font(.title.bold()).foregroundStyle(.white)
                            .frame(width: 48, height: 48)
                            .background(Theme.accent.gradient, in: RoundedRectangle(cornerRadius: 12))
                        (Text("Репет").foregroundStyle(.primary) + Text("ПРО").foregroundStyle(Theme.accent))
                            .font(.title.bold())
                    }
                    .padding(.top, 40)
                    Text(isRegister ? "Регистрация" : "Вход").font(.largeTitle.bold())
                    Text("Ученики, расписание и домашние задания — в одном месте")
                        .foregroundStyle(.secondary)

                    VStack(spacing: 12) {
                        if isRegister {
                            field("Имя", text: $name).textContentType(.name)
                        }
                        field("Электронная почта", text: $email)
                            .keyboardType(.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled()
                            .accessibilityIdentifier("email")
                        SecureField("Пароль (не менее 6 символов)", text: $password)
                            .padding().background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 12))
                            .accessibilityIdentifier("password")
                    }

                    Button {
                        _ = isRegister ? vm.register(name: name, email: email, password: password)
                                       : vm.login(email: email, password: password)
                    } label: {
                        Text(isRegister ? "Зарегистрироваться" : "Войти")
                            .font(.headline).frame(maxWidth: .infinity).padding()
                            .background(Theme.accent, in: RoundedRectangle(cornerRadius: 14))
                            .foregroundStyle(.white)
                    }
                    .accessibilityIdentifier("submit")

                    Button(isRegister ? "Уже есть аккаунт? Войти" : "Нет аккаунта? Зарегистрироваться") {
                        withAnimation { isRegister.toggle() }
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(24)
            }
            .background(Theme.background)
        }
    }

    private func field(_ title: String, text: Binding<String>) -> some View {
        TextField(title, text: text)
            .padding().background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 12))
    }
}
