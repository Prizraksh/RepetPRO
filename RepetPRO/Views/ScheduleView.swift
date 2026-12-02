import SwiftUI
import RepetCore

/// Расписание: недельная лента и занятия выбранного дня.
struct ScheduleView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var selected = Calendar.current.startOfDay(for: Date())
    @State private var showAdd = false

    private var cal: Calendar { var c = Calendar(identifier: .gregorian); c.locale = Theme.ru; c.firstWeekday = 2; return c }

    var body: some View {
        let _ = vm.revision
        let lessons = vm.repo.lessons(on: selected)
        NavigationStack {
            List {
                Section { weekStrip }
                Section {
                    if lessons.isEmpty { Text("Занятий нет").foregroundStyle(.secondary) }
                    ForEach(lessons) { l in
                        NavigationLink { LessonDetailView(lessonId: l.id) } label: { LessonRow(lesson: l) }
                    }
                } header: {
                    HStack {
                        Text(cal.isDateInToday(selected) ? "Сегодня" : Theme.format(selected, "d MMMM, EEEE"))
                        Spacer()
                        Text("\(lessons.count) занятия")
                    }
                }
            }
            .navigationTitle("Расписание")
            .toolbar {
                Button { showAdd = true } label: { Image(systemName: "plus") }.accessibilityIdentifier("addLesson")
            }
            .sheet(isPresented: $showAdd) { LessonFormView(lesson: nil, presetStudentId: nil, presetDate: selected) }
        }
    }

    private var weekStrip: some View {
        let weekStart = cal.dateInterval(of: .weekOfYear, for: selected)!.start
        let days = (0..<7).map { cal.date(byAdding: .day, value: $0, to: weekStart)! }
        return VStack(spacing: 12) {
            HStack {
                Button { shift(-7) } label: { Image(systemName: "chevron.left") }
                Spacer()
                Text("\(Theme.format(days[0], "d MMM")) — \(Theme.format(days[6], "d MMM"))").font(.headline)
                Spacer()
                Button { shift(7) } label: { Image(systemName: "chevron.right") }
            }
            .buttonStyle(.borderless)
            HStack(spacing: 4) {
                ForEach(days, id: \.self) { d in
                    let isSel = cal.isDate(d, inSameDayAs: selected)
                    let has = !vm.repo.lessons(on: d).isEmpty
                    Button { selected = d } label: {
                        VStack(spacing: 4) {
                            Text(Theme.format(d, "EE").uppercased()).font(.caption2)
                            Text(Theme.format(d, "d")).font(.headline)
                            Circle().fill(has ? (isSel ? Color.white : Theme.accent) : .clear).frame(width: 5, height: 5)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                        .foregroundStyle(isSel ? .white : .primary)
                        .background(isSel ? Theme.accent : .clear, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.borderless)
                }
            }
        }
    }

    private func shift(_ days: Int) { selected = cal.date(byAdding: .day, value: days, to: selected)! }
}
