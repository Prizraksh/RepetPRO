# РепетПРО

iOS-приложение для частного репетитора: карточки учеников, расписание с переносом и проверкой пересечений, домашние задания со статусами и заметки о пройденных темах — в одном месте.

Учебный проект по курсу «Управление жизненным циклом ПО» (ИГЭУ, гр. 1-41м, Г.О. Григорьев).

[![CI](https://github.com/Prizraksh/RepetPRO/actions/workflows/ci.yml/badge.svg)](https://github.com/Prizraksh/RepetPRO/actions) · **Доска задач:** [GitHub Projects — РепетПРО](https://github.com/users/Prizraksh/projects/4) · **Этапы:** [Milestones](https://github.com/Prizraksh/RepetPRO/milestones)

| Мой день | Ученики | Расписание | Карточка ученика | Задания |
|---|---|---|---|---|
| ![](docs/screenshots/02-my-day.png) | ![](docs/screenshots/03-students.png) | ![](docs/screenshots/04-schedule.png) | ![](docs/screenshots/07-student-card.png) | ![](docs/screenshots/05-homework.png) |

## Функции MVP

- Регистрация, вход и выход; данные разных преподавателей изолированы учётными записями.
- Ученики: добавление, редактирование, поиск по имени и предмету, архив.
- Карточка ученика: вкладки «Основное» (сворачиваемые группы), «Занятия», «Задания», кнопка «Редактировать».
- Расписание: недельная лента, добавление и перенос занятий, **проверка пересечений при сохранении**.
- Занятие: статус (запланировано, проведено, отменено), оплата, тема и заметки.
- Домашние задания: выдача, отметки «выполнено» и «проверено» с оценкой и комментарием.
- «Мой день»: занятия на сегодня, число активных учеников, сумма неоплаченных занятий.

## Архитектура (MVVM)

```
RepetPRO/
├── Packages/RepetCore/          ← Model: бизнес-логика без UI (Swift Package)
│   ├── Sources/RepetCore/
│   │   ├── Models.swift            Tutor, Student, Lesson, Homework
│   │   ├── TutorRepository.swift   единая точка доступа к данным
│   │   ├── ScheduleValidator.swift проверка пересечений занятий
│   │   ├── AuthService.swift       валидация и хеширование пароля (SHA-256)
│   │   ├── SQLiteStorage.swift     хранение в БД SQLite (таблицы, FK, индексы)
│   │   └── Persistence.swift       протокол DataStorage, JSON и InMemory-хранилища
│   └── Tests/RepetCoreTests/    ← 22 unit-теста
├── RepetPRO/
│   ├── ViewModels/AppViewModel.swift  ← ViewModel
│   └── Views/                         ← View (SwiftUI)
├── RepetPROTests/               ← тесты ViewModel
└── project.yml                  ← описание проекта для XcodeGen
```

- **Model** (`RepetCore`) ничего не знает об интерфейсе, поэтому тестируется на macOS командой `swift test`.
- **ViewModel** (`AppViewModel`) вызывает модель, публикует изменения (`@Published`) и превращает ошибки в сообщения для пользователя.
- **View** (SwiftUI) только отображает состояние и передаёт действия во ViewModel.
- **Repository** + **протокол хранилища** (паттерн Strategy): в приложении используется `SQLiteStorage`, в тестах — БД в памяти (`:memory:`) или `InMemoryStorage`.

## База данных (SQLite)

```
tutors      (id PK, name, email UNIQUE, password_hash)
students    (id PK, tutor_id FK→tutors, full_name, subject, grade, phone,
             parent_contact, goal, price_per_lesson, is_archived, created_at)
lessons     (id PK, tutor_id FK→tutors, student_id FK→students, start_at,
             duration_min CHECK>0, format, status, topic, notes, is_paid, price)
homeworks   (id PK, tutor_id FK→tutors, student_id FK→students,
             lesson_id FK→lessons NULL, title, details, status, score, comment, created_at)
app_session (key PK, value)          -- текущий вошедший преподаватель
```

Внешние ключи включены (`PRAGMA foreign_keys = ON`), есть индексы по `tutor_id`/`start_at`. Сохранение выполняется одной транзакцией: при ошибке изменения откатываются целиком.

## Запуск

Требуется Xcode 15+ (iOS 17+).

```bash
brew install xcodegen
xcodegen generate
open RepetPRO.xcodeproj
```

Демо-режим с заполненными данными: в схеме добавьте аргумент запуска `-demo` (аккаунт `demo@repetpro.ru` / `123456`).

## Тесты

```bash
cd Packages/RepetCore && swift test     # 22 unit-теста модели и БД
xcodebuild test -project RepetPRO.xcodeproj -scheme RepetPRO \
  -destination 'platform=iOS Simulator,name=iPhone 17'   # + тесты ViewModel
```

Тесты запускаются автоматически в GitHub Actions при каждом push (`.github/workflows/ci.yml`).

## Процесс разработки

- User Stories оформлены как Issues, доска — GitHub Projects (статусы Todo, In Progress, Done).
- Этапы: **MVP** → **Release 1** → **Release 2** → **Backlog** (milestones).
- Спринты по 2 недели с 01.09.2026 (поле Iteration): MVP — спринты 1–6, текущий спринт 7 — начало Release 1.
- Коммиты ссылаются на задачи (`closes #N`), поэтому задача закрывается автоматически при попадании кода в `main`.
- Требования к функции «Карточка ученика»: [docs/requirements-student-card.md](docs/requirements-student-card.md).
