import SwiftUI

@main
struct RepetPROApp: App {
    @StateObject private var vm: AppViewModel

    init() {
        let model = AppViewModel()
        // Демо-режим для показа: запуск с аргументом -demo создаёт аккаунт demo@repetpro.ru / 123456
        if CommandLine.arguments.contains("-demo"), !model.isLoggedIn {
            if !model.login(email: "demo@repetpro.ru", password: "123456") {
                model.errorMessage = nil
                _ = model.register(name: "Глеб Григорьев", email: "demo@repetpro.ru", password: "123456")
                model.loadDemoData()
            }
        }
        _vm = StateObject(wrappedValue: model)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(vm)
                .tint(Theme.accent)
                .environment(\.locale, Locale(identifier: "ru_RU"))
        }
    }
}

struct RootView: View {
    @EnvironmentObject var vm: AppViewModel

    var body: some View {
        Group {
            if vm.isLoggedIn {
                MainTabView()
            } else {
                AuthView()
            }
        }
        .id(vm.isLoggedIn)
        .alert("Ошибка", isPresented: Binding(get: { vm.errorMessage != nil }, set: { if !$0 { vm.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(vm.errorMessage ?? "")
        }
    }
}
