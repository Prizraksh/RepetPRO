import SwiftUI
import RepetCore

/// Экран «Мой день»: занятия на сегодня, число учеников, ожидающие оплаты.
struct DashboardView: View {
    @EnvironmentObject var vm: AppViewModel

    var body: some View {
        let _ = vm.revision
        let today = vm.repo.lessons(on: Date())
        let active = vm.repo.students().count
        let unpaid = vm.repo.unpaidLessons()
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(Theme.format(Date(), "d MMMM, EEEE").capitalized)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 12) {
                        statCard(title: "Сегодня", value: "\(today.filter { $0.status != .canceled }.count)", caption: "занятия", filled: true)
                        statCard(title: "Ученики", value: "\(active)", caption: "активных", filled: false)
                    }
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Ожидают оплаты")
                            Text("за \(unpaid.count) занят.").font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(Theme.rub(vm.repo.unpaidAmount)).font(.title.bold()).foregroundStyle(.orange)
                    }
                    .padding().background(.background, in: RoundedRectangle(cornerRadius: 18))

                    HStack {
                        Text("Сегодняшние занятия").font(.title3)
                        Spacer()
                        Text("\(today.count) занятия").foregroundStyle(.secondary)
                    }
                    .padding(.top, 8)

                    if today.isEmpty {
                        ContentUnavailableView("Сегодня занятий нет", systemImage: "cup.and.saucer",
                                               description: Text("Добавьте занятие во вкладке «Расписание»"))
                    }
                    ForEach(today) { lesson in
                        NavigationLink(value: lesson) {
                            LessonRow(lesson: lesson)
                                .padding().background(.background, in: RoundedRectangle(cornerRadius: 18))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .background(Theme.background)
            .navigationTitle("Мой день")
            .navigationDestination(for: Lesson.self) { LessonDetailView(lessonId: $0.id) }
        }
    }

    private func statCard(title: String, value: String, caption: String, filled: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
            Text(value).font(.system(size: 40, weight: .bold))
            Text(caption)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .foregroundStyle(filled ? .white : .primary)
        .background {
            if filled { RoundedRectangle(cornerRadius: 18).fill(Theme.accent.gradient) }
            else { RoundedRectangle(cornerRadius: 18).fill(.background) }
        }
    }
}
