import SwiftUI

struct MainTabView: View {
    @State private var tab: Int = {
        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "-tab"), i + 1 < args.count { return Int(args[i + 1]) ?? 0 }
        return 0
    }()

    var body: some View {
        TabView(selection: $tab) {
            DashboardView()
                .tabItem { Label("Мой день", systemImage: "sun.max") }
                .tag(0)
            StudentsListView()
                .tabItem { Label("Ученики", systemImage: "person.2") }
                .tag(1)
            ScheduleView()
                .tabItem { Label("Расписание", systemImage: "calendar") }
                .tag(2)
            HomeworkListView()
                .tabItem { Label("Задания", systemImage: "checklist") }
                .tag(3)
            ProfileView()
                .tabItem { Label("Профиль", systemImage: "person.crop.circle") }
                .tag(4)
        }
    }
}
