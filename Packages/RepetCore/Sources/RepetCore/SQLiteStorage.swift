import Foundation
import SQLite3

/// Хранение данных в реляционной БД SQLite (встроена в iOS).
///
/// Схема (см. `schema`):
///   tutors(id PK, name, email UNIQUE, password_hash)
///   students(id PK, tutor_id FK→tutors, full_name, subject, grade, phone, parent_contact, goal,
///            price_per_lesson, is_archived, created_at)
///   lessons(id PK, tutor_id FK→tutors, student_id FK→students, start_at, duration_min, format,
///           status, topic, notes, is_paid, price)
///   homeworks(id PK, tutor_id FK→tutors, student_id FK→students, lesson_id FK→lessons NULL,
///             title, details, status, score, comment, created_at)
///   app_session(key PK, value) — id вошедшего преподавателя
///
/// Сохранение выполняется в одной транзакции: изменённые строки обновляются
/// (INSERT … ON CONFLICT DO UPDATE), удалённые — удаляются.
public final class SQLiteStorage: DataStorage {
    public enum DBError: Error, CustomStringConvertible {
        case open(String), exec(String, String)
        public var description: String {
            switch self {
            case .open(let m): return "Не удалось открыть БД: \(m)"
            case .exec(let sql, let m): return "Ошибка SQL (\(m)): \(sql)"
            }
        }
    }

    private var db: OpaquePointer?
    private let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    public static let schema = """
    PRAGMA foreign_keys = ON;
    CREATE TABLE IF NOT EXISTS tutors (
        id            TEXT PRIMARY KEY,
        name          TEXT NOT NULL,
        email         TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL
    );
    CREATE TABLE IF NOT EXISTS students (
        id               TEXT PRIMARY KEY,
        tutor_id         TEXT NOT NULL REFERENCES tutors(id) ON DELETE CASCADE,
        full_name        TEXT NOT NULL,
        subject          TEXT NOT NULL,
        grade            TEXT NOT NULL DEFAULT '',
        phone            TEXT NOT NULL DEFAULT '',
        parent_contact   TEXT NOT NULL DEFAULT '',
        goal             TEXT NOT NULL DEFAULT '',
        price_per_lesson INTEGER NOT NULL DEFAULT 1500,
        is_archived      INTEGER NOT NULL DEFAULT 0,
        created_at       REAL NOT NULL
    );
    CREATE TABLE IF NOT EXISTS lessons (
        id           TEXT PRIMARY KEY,
        tutor_id     TEXT NOT NULL REFERENCES tutors(id) ON DELETE CASCADE,
        student_id   TEXT NOT NULL REFERENCES students(id) ON DELETE CASCADE,
        start_at     REAL NOT NULL,
        duration_min INTEGER NOT NULL CHECK (duration_min > 0),
        format       TEXT NOT NULL,
        status       TEXT NOT NULL,
        topic        TEXT NOT NULL DEFAULT '',
        notes        TEXT NOT NULL DEFAULT '',
        is_paid      INTEGER NOT NULL DEFAULT 0,
        price        INTEGER NOT NULL DEFAULT 0
    );
    CREATE TABLE IF NOT EXISTS homeworks (
        id         TEXT PRIMARY KEY,
        tutor_id   TEXT NOT NULL REFERENCES tutors(id) ON DELETE CASCADE,
        student_id TEXT NOT NULL REFERENCES students(id) ON DELETE CASCADE,
        lesson_id  TEXT REFERENCES lessons(id) ON DELETE SET NULL,
        title      TEXT NOT NULL,
        details    TEXT NOT NULL DEFAULT '',
        status     TEXT NOT NULL,
        score      INTEGER,
        comment    TEXT NOT NULL DEFAULT '',
        created_at REAL NOT NULL
    );
    CREATE TABLE IF NOT EXISTS app_session (
        key   TEXT PRIMARY KEY,
        value TEXT
    );
    CREATE INDEX IF NOT EXISTS idx_students_tutor   ON students(tutor_id);
    CREATE INDEX IF NOT EXISTS idx_lessons_tutor_at ON lessons(tutor_id, start_at);
    CREATE INDEX IF NOT EXISTS idx_lessons_student  ON lessons(student_id);
    CREATE INDEX IF NOT EXISTS idx_homeworks_student ON homeworks(student_id);
    """

    /// `path` — путь к файлу БД; ":memory:" — БД в памяти (для тестов).
    public init(path: String) throws {
        guard sqlite3_open(path, &db) == SQLITE_OK else {
            throw DBError.open(String(cString: sqlite3_errmsg(db)))
        }
        try exec(Self.schema)
    }

    deinit { sqlite3_close(db) }

    public static func `default`() -> SQLiteStorage {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        // swiftlint:disable:next force_try
        return try! SQLiteStorage(path: dir.appendingPathComponent("repetpro.sqlite").path)
    }

    // MARK: - DataStorage

    public func load() -> AppData {
        var data = AppData()
        data.tutors = rows("SELECT id, name, email, password_hash FROM tutors") { s in
            Tutor(id: uuid(s, 0)!, name: text(s, 1), email: text(s, 2), passwordHash: text(s, 3))
        }
        data.students = rows("""
            SELECT id, tutor_id, full_name, subject, grade, phone, parent_contact, goal,
                   price_per_lesson, is_archived, created_at FROM students
            """) { s in
            Student(id: uuid(s, 0)!, tutorId: uuid(s, 1)!, fullName: text(s, 2), subject: text(s, 3),
                    grade: text(s, 4), phone: text(s, 5), parentContact: text(s, 6), goal: text(s, 7),
                    pricePerLesson: int(s, 8)!, isArchived: int(s, 9) == 1, createdAt: date(s, 10))
        }
        data.lessons = rows("""
            SELECT id, tutor_id, student_id, start_at, duration_min, format, status, topic, notes,
                   is_paid, price FROM lessons
            """) { s in
            Lesson(id: uuid(s, 0)!, tutorId: uuid(s, 1)!, studentId: uuid(s, 2)!, start: date(s, 3),
                   durationMinutes: int(s, 4)!, format: LessonFormat(rawValue: text(s, 5)) ?? .online,
                   status: LessonStatus(rawValue: text(s, 6)) ?? .planned, topic: text(s, 7), notes: text(s, 8),
                   isPaid: int(s, 9) == 1, price: int(s, 10)!)
        }
        data.homeworks = rows("""
            SELECT id, tutor_id, student_id, lesson_id, title, details, status, score, comment, created_at
            FROM homeworks
            """) { s in
            Homework(id: uuid(s, 0)!, tutorId: uuid(s, 1)!, studentId: uuid(s, 2)!, lessonId: uuid(s, 3),
                     title: text(s, 4), details: text(s, 5), status: HomeworkStatus(rawValue: text(s, 6)) ?? .assigned,
                     score: int(s, 7), comment: text(s, 8), createdAt: date(s, 9))
        }
        data.currentTutorId = rows("SELECT value FROM app_session WHERE key = 'current_tutor'") { uuid($0, 0) }.first ?? nil
        return data
    }

    public func save(_ data: AppData) throws {
        try exec("BEGIN TRANSACTION")
        do {
            for t in data.tutors {
                try run("""
                    INSERT INTO tutors (id, name, email, password_hash) VALUES (?,?,?,?)
                    ON CONFLICT(id) DO UPDATE SET name=excluded.name, email=excluded.email,
                        password_hash=excluded.password_hash
                    """, [t.id.uuidString, t.name, t.email, t.passwordHash])
            }
            for s in data.students {
                try run("""
                    INSERT INTO students (id, tutor_id, full_name, subject, grade, phone, parent_contact, goal,
                        price_per_lesson, is_archived, created_at) VALUES (?,?,?,?,?,?,?,?,?,?,?)
                    ON CONFLICT(id) DO UPDATE SET full_name=excluded.full_name, subject=excluded.subject,
                        grade=excluded.grade, phone=excluded.phone, parent_contact=excluded.parent_contact,
                        goal=excluded.goal, price_per_lesson=excluded.price_per_lesson, is_archived=excluded.is_archived
                    """, [s.id.uuidString, s.tutorId.uuidString, s.fullName, s.subject, s.grade, s.phone,
                          s.parentContact, s.goal, s.pricePerLesson, s.isArchived ? 1 : 0, s.createdAt.timeIntervalSince1970])
            }
            for l in data.lessons {
                try run("""
                    INSERT INTO lessons (id, tutor_id, student_id, start_at, duration_min, format, status, topic,
                        notes, is_paid, price) VALUES (?,?,?,?,?,?,?,?,?,?,?)
                    ON CONFLICT(id) DO UPDATE SET student_id=excluded.student_id, start_at=excluded.start_at,
                        duration_min=excluded.duration_min, format=excluded.format, status=excluded.status,
                        topic=excluded.topic, notes=excluded.notes, is_paid=excluded.is_paid, price=excluded.price
                    """, [l.id.uuidString, l.tutorId.uuidString, l.studentId.uuidString, l.start.timeIntervalSince1970,
                          l.durationMinutes, l.format.rawValue, l.status.rawValue, l.topic, l.notes,
                          l.isPaid ? 1 : 0, l.price])
            }
            try deleteMissing("lessons", ids: data.lessons.map(\.id))
            for h in data.homeworks {
                try run("""
                    INSERT INTO homeworks (id, tutor_id, student_id, lesson_id, title, details, status, score,
                        comment, created_at) VALUES (?,?,?,?,?,?,?,?,?,?)
                    ON CONFLICT(id) DO UPDATE SET lesson_id=excluded.lesson_id, title=excluded.title,
                        details=excluded.details, status=excluded.status, score=excluded.score, comment=excluded.comment
                    """, [h.id.uuidString, h.tutorId.uuidString, h.studentId.uuidString, h.lessonId?.uuidString,
                          h.title, h.details, h.status.rawValue, h.score, h.comment, h.createdAt.timeIntervalSince1970])
            }
            try deleteMissing("homeworks", ids: data.homeworks.map(\.id))
            try deleteMissing("students", ids: data.students.map(\.id))
            try run("INSERT OR REPLACE INTO app_session (key, value) VALUES ('current_tutor', ?)",
                    [data.currentTutorId?.uuidString])
            try exec("COMMIT")
        } catch {
            try? exec("ROLLBACK")
            throw error
        }
    }

    /// Выполняет произвольный SELECT, возвращающий одно целое число (для тестов и отладки).
    public func scalar(_ sql: String) -> Int {
        rows(sql) { sqlite3_column_int($0, 0) }.first.map(Int.init) ?? 0
    }

    // MARK: - Вспомогательные функции

    private func exec(_ sql: String) throws {
        var err: UnsafeMutablePointer<CChar>?
        if sqlite3_exec(db, sql, nil, nil, &err) != SQLITE_OK {
            let msg = err.map { String(cString: $0) } ?? "?"
            sqlite3_free(err)
            throw DBError.exec(sql, msg)
        }
    }

    private func deleteMissing(_ table: String, ids: [UUID]) throws {
        let list = ids.map { "'\($0.uuidString)'" }.joined(separator: ",")
        try exec("DELETE FROM \(table)" + (ids.isEmpty ? "" : " WHERE id NOT IN (\(list))"))
    }

    private func run(_ sql: String, _ params: [Any?]) throws {
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw DBError.exec(sql, String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        for (i, p) in params.enumerated() {
            let idx = Int32(i + 1)
            switch p {
            case let v as String: sqlite3_bind_text(stmt, idx, v, -1, SQLITE_TRANSIENT)
            case let v as Int: sqlite3_bind_int64(stmt, idx, Int64(v))
            case let v as Double: sqlite3_bind_double(stmt, idx, v)
            default: sqlite3_bind_null(stmt, idx)
            }
        }
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw DBError.exec(sql, String(cString: sqlite3_errmsg(db)))
        }
    }

    private func rows<T>(_ sql: String, _ map: (OpaquePointer) -> T) -> [T] {
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK, let s = stmt else { return [] }
        defer { sqlite3_finalize(stmt) }
        var out: [T] = []
        while sqlite3_step(s) == SQLITE_ROW { out.append(map(s)) }
        return out
    }
}

private func text(_ s: OpaquePointer, _ i: Int32) -> String {
    sqlite3_column_text(s, i).map { String(cString: $0) } ?? ""
}
private func uuid(_ s: OpaquePointer, _ i: Int32) -> UUID? {
    sqlite3_column_type(s, i) == SQLITE_NULL ? nil : UUID(uuidString: text(s, i))
}
private func int(_ s: OpaquePointer, _ i: Int32) -> Int? {
    sqlite3_column_type(s, i) == SQLITE_NULL ? nil : Int(sqlite3_column_int64(s, i))
}
private func date(_ s: OpaquePointer, _ i: Int32) -> Date {
    Date(timeIntervalSince1970: sqlite3_column_double(s, i))
}
