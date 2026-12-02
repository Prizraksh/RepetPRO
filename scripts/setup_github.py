#!/usr/bin/env python3
"""Создаёт в GitHub метки, milestones, Issues (User Stories) и доску GitHub Projects.

Запуск:  python3 scripts/setup_github.py <owner/repo>
Требуется авторизованный gh CLI (scope: repo, project).
"""
import json, subprocess, sys

REPO = sys.argv[1]
OWNER = REPO.split("/")[0]

def gh(*args, parse=False):
    out = subprocess.run(["gh", *args], check=True, capture_output=True, text=True).stdout
    return json.loads(out) if parse else out.strip()

LABELS = {
    "user-story": "1d76db", "task": "c5def5", "test": "0e8a16",
    "MVP": "5319e7", "Release 1": "fbca04", "Release 2": "f9a825", "Backlog": "bfdadc", "AI": "d93f0b",
}
MILESTONES = [
    ("MVP", "Минимально жизнеспособный продукт: полный основной сценарий репетитора", "2026-11-23T00:00:00Z"),
    ("Release 1", "Повышение удобства: повторяющиеся занятия, напоминания, файлы, сводки", "2027-01-31T00:00:00Z"),
    ("Release 2", "Теги, экспорт, шаблоны, графики, настройки", "2027-03-31T00:00:00Z"),
    ("Backlog", "Идеи с применением ИИ", None),
]

def story(who_what_why, criteria):
    return (f"**User Story:** {who_what_why}\n\n**Критерии готовности:**\n"
            + "\n".join(f"- [ ] {c}" for c in criteria))

# (заголовок, тело, метки, этап, спринт, статус)
ISSUES = [
    ("Настройка окружения: проект Xcode, Swift Package, CI",
     "Создать проект iOS (SwiftUI, iOS 17), вынести модель в Swift Package `RepetCore`, описать проект в `project.yml` (XcodeGen), настроить GitHub Actions для unit-тестов.\n\n**Критерии готовности:**\n- [ ] проект собирается в Xcode\n- [ ] `swift test` запускается в CI",
     ["task"], "MVP", "Спринт 1", "Done"),
    ("Регистрация, вход и выход из аккаунта",
     story("Как репетитор, я хочу зарегистрироваться и входить в приложение, чтобы мои данные были защищены и отделены от данных других преподавателей.",
           ["регистрация по имени, почте и паролю (не менее 6 символов)", "пароль хранится в виде хеша",
            "сообщения об ошибках: неверная почта, занятая почта, неверный пароль", "выход из аккаунта"]),
     ["user-story"], "MVP", "Спринт 1", "Done"),
    ("Добавление и редактирование ученика",
     story("Как репетитор, я хочу добавлять учеников и изменять их данные, чтобы хранить контакты и цели обучения в одном месте.",
           ["обязательные поля: ФИО, предмет", "дополнительно: класс, телефон, контакт родителя, цель, стоимость",
            "список учеников с поиском по имени и предмету", "перенос ученика в архив"]),
     ["user-story"], "MVP", "Спринт 2", "Done"),
    ("Карточка ученика",
     story("Как репетитор, я хочу открыть карточку ученика, чтобы перед занятием видеть всю информацию о нём.",
           ["заголовок: ФИО, предмет, класс, кнопка [Редактировать]", "вкладки «Основное», «Занятия», «Задания»",
            "группы на вкладке «Основное» можно свернуть", "требования описаны в docs/requirements-student-card.md"]),
     ["user-story"], "MVP", "Спринт 3", "Done"),
    ("Добавление и перенос занятия с проверкой пересечений",
     story("Как репетитор, я хочу назначать и переносить занятия, чтобы вести расписание без накладок.",
           ["недельная лента и список занятий выбранного дня", "длительность, формат (онлайн/очно), стоимость",
            "при сохранении система сообщает о пересечении с другим занятием", "отменённые занятия не блокируют время"]),
     ["user-story"], "MVP", "Спринт 4", "Done"),
    ("Тема и заметки занятия, история занятий",
     story("Как репетитор, я хочу записывать тему и заметки урока, чтобы помнить пройденный материал.",
           ["статусы: запланировано, проведено, отменено", "отметка об оплате", "история занятий в карточке ученика"]),
     ["user-story"], "MVP", "Спринт 4", "Done"),
    ("Домашние задания: выдача, выполнение, проверка",
     story("Как репетитор, я хочу выдавать задания и отмечать их выполнение и проверку, чтобы ничего не терялось в переписке.",
           ["задание привязывается к ученику и занятию", "статусы: выдано, выполнено, проверено",
            "при проверке указывается оценка и комментарий", "список всех заданий с фильтром по статусу"]),
     ["user-story"], "MVP", "Спринт 5", "Done"),
    ("Экран «Мой день»",
     story("Как репетитор, я хочу видеть сводку на сегодня, чтобы быстро подготовиться к рабочему дню.",
           ["число занятий сегодня и активных учеников", "сумма неоплаченных проведённых занятий", "список сегодняшних занятий"]),
     ["user-story"], "MVP", "Спринт 5", "Done"),
    ("Unit-тесты модели и ViewModel",
     "Покрыть тестами регистрацию и вход, валидацию, пересечения расписания, изоляцию данных, жизненный цикл задания, сохранение в JSON.\n\n**Критерии готовности:**\n- [ ] тесты проходят локально и в CI",
     ["test"], "MVP", "Спринт 6", "Done"),
    ("Хранение данных в реляционной БД SQLite",
     "Перевести хранение с JSON-файла на SQLite: таблицы tutors, students, lessons, homeworks, app_session; внешние ключи, индексы, сохранение в транзакции.\n\n**Критерии готовности:**\n- [ ] схема БД создаётся при первом запуске\n- [ ] данные восстанавливаются после перезапуска\n- [ ] нарушение внешнего ключа откатывает транзакцию\n- [ ] тесты SQLiteStorageTests проходят",
     ["task"], "MVP", "Спринт 6", "Done"),
    ("Повторяющиеся занятия", story("Как репетитор, я хочу создавать еженедельные занятия, чтобы не вводить их вручную.", ["выбор дней недели и периода", "проверка пересечений для каждой даты"]), ["user-story"], "Release 1", None, "In Progress"),
    ("Напоминания о занятиях", story("Как репетитор, я хочу получать уведомления перед занятием.", ["локальные уведомления за N минут"]), ["user-story"], "Release 1", None, "Todo"),
    ("Прикрепление файлов и срок выполнения задания", story("Как репетитор, я хочу прикреплять файлы и указывать срок задания.", ["фото и PDF", "просроченные задания выделяются"]), ["user-story"], "Release 1", None, "Todo"),
    ("Сводка занятий за период", story("Как репетитор, я хочу видеть сводку занятий и оплат за месяц.", ["число занятий", "сумма оплат и долгов"]), ["user-story"], "Release 1", None, "Todo"),
    ("Восстановление пароля", story("Как репетитор, я хочу восстановить доступ, если забыл пароль.", ["сброс по почте"]), ["user-story"], "Release 1", None, "Todo"),
    ("Теги для учеников", story("Как репетитор, я хочу помечать учеников тегами (ЕГЭ, ОГЭ…).", ["фильтр по тегу"]), ["user-story"], "Release 2", None, "Todo"),
    ("Экспорт расписания", story("Как репетитор, я хочу выгружать расписание в календарь.", ["экспорт в .ics"]), ["user-story"], "Release 2", None, "Todo"),
    ("Шаблоны домашних заданий", story("Как репетитор, я хочу сохранять задания как шаблоны.", ["выдача задания из шаблона"]), ["user-story"], "Release 2", None, "Todo"),
    ("График выполнения заданий", story("Как репетитор, я хочу видеть динамику выполнения заданий учеником.", ["график по неделям"]), ["user-story"], "Release 2", None, "Todo"),
    ("Настройки профиля", story("Как репетитор, я хочу изменять имя, стоимость по умолчанию и рабочие часы.", ["сохранение настроек"]), ["user-story"], "Release 2", None, "Todo"),
    ("ИИ: подбор вариантов домашних заданий", story("Как репетитор, я хочу получать черновики упражнений по теме, чтобы быстрее готовить задания.", ["преподаватель проверяет и правит текст перед сохранением"]), ["user-story", "AI"], "Backlog", None, "Todo"),
    ("ИИ: краткие итоги урока по заметкам", story("Как репетитор, я хочу получать сводку прогресса ученика по моим заметкам.", ["преподаватель подтверждает текст перед сохранением"]), ["user-story", "AI"], "Backlog", None, "Todo"),
]

def main():
    for name, color in LABELS.items():
        gh("label", "create", name, "--color", color, "--force", "-R", REPO)
    for title, desc, due in MILESTONES:
        args = ["api", f"repos/{REPO}/milestones", "-f", f"title={title}", "-f", f"description={desc}"]
        if due: args += ["-f", f"due_on={due}"]
        try: gh(*args)
        except subprocess.CalledProcessError: pass  # уже существует

    proj = gh("project", "create", "--owner", OWNER, "--title", "РепетПРО — разработка", "--format", "json", parse=True)
    num, pid = str(proj["number"]), proj["id"]
    gh("project", "link", num, "--owner", OWNER, "--repo", REPO)
    gh("project", "field-create", num, "--owner", OWNER, "--name", "Этап", "--data-type", "SINGLE_SELECT",
       "--single-select-options", "MVP,Release 1,Release 2,Backlog")
    gh("project", "field-create", num, "--owner", OWNER, "--name", "Спринт", "--data-type", "SINGLE_SELECT",
       "--single-select-options", "Спринт 1,Спринт 2,Спринт 3,Спринт 4,Спринт 5,Спринт 6,Спринт 7")
    gh("project", "field-create", num, "--owner", OWNER, "--name", "Story Points", "--data-type", "NUMBER")
    fields = {f["name"]: f for f in gh("project", "field-list", num, "--owner", OWNER, "--format", "json", parse=True)["fields"]}

    def set_select(item, field, value):
        f = fields[field]
        opt = next(o["id"] for o in f["options"] if o["name"] == value)
        gh("project", "item-edit", "--id", item, "--project-id", pid, "--field-id", f["id"], "--single-select-option-id", opt)

    points = [3, 5, 3, 5, 8, 3, 5, 3, 5, 5]
    for i, (title, body, labels, stage, sprint, status) in enumerate(ISSUES):
        url = gh("issue", "create", "-R", REPO, "--title", title, "--body", body,
                 "--label", ",".join(labels + [stage]), "--milestone", stage)
        item = gh("project", "item-add", num, "--owner", OWNER, "--url", url, "--format", "json", parse=True)["id"]
        set_select(item, "Этап", stage)
        set_select(item, "Status", status)
        if sprint: set_select(item, "Спринт", sprint)
        if i < len(points):
            gh("project", "item-edit", "--id", item, "--project-id", pid, "--field-id", fields["Story Points"]["id"], "--number", str(points[i]))
        print(f"#{i+1} {title} → {stage} / {status}")
    print(f"Project: https://github.com/users/{OWNER}/projects/{num}")

if __name__ == "__main__":
    main()
