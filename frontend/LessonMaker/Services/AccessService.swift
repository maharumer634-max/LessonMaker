import Foundation
import Combine

struct EditResponse<Value: Decodable>: Decodable {
    let status: String
    let message: String?
    let data: [Value]?

    func rows() throws -> [Value] {
        if status == "1", let data { return data }
        if status == "0", data?.isEmpty == true || message == "No course edit access" { return [] }
        throw NetworkError.server(message ?? "Could not load data.")
    }
}

private struct EditResult: Decodable {
    let status: String
    let message: String?
}

extension NetworkLayer {
    func postEdit<Body: Encodable>(_ path: String, body: Body) async throws {
        let response: EditResult = try await send(path, method: "POST", body: body)
        guard response.status == "1" else {
            throw NetworkError.server(response.message ?? "Request failed.")
        }
    }

    func postEdit(_ path: String) async throws {
        try await postEdit(path, body: [String: String]())
    }
}

struct StudentAccessRow: Decodable, Identifiable {
    let studentId: Int
    let studentName: String
    let aridNo: String?
    let accessId: Int?
    let courseName: String?
    var id: Int { accessId ?? studentId }
}

struct EditTeacher: Decodable, Identifiable {
    let teacherId: Int
    let teacherName: String
    let courses: [EditableCourse]
    var id: Int { teacherId }
}

struct EditableCourse: Decodable, Identifiable {
    let courseId: Int
    let courseCode: String
    let courseName: String
    let lessonCount: Int
    var id: Int { courseId }
}

@MainActor
final class AccessService: ObservableObject {
    @Published private(set) var grants: [StudentAccessRow] = []
    @Published private(set) var availableStudents: [StudentAccessRow] = []
    @Published var errorMessage: String?
    private let api = NetworkLayer.shared

    func loadTeacher(teacherId: Int) async {
        grants = []
        do {
            let result: EditResponse<StudentAccessRow> = try await api.get(
                "Course/getAllowedStudents", query: ["teacherId": String(teacherId)])
            try Task.checkCancellation()
            grants = try result.rows()
        } catch {
            if !Task.isCancelled { errorMessage = error.localizedDescription }
        }
    }

    @Published private(set) var loadingStudents = false
    @Published private(set) var studentListError: String?
    private var lookup = 0

    func loadAvailableStudents(teacherId: Int, courseId: Int?) async {
        lookup += 1
        let token = lookup
        availableStudents = []
        studentListError = nil
        loadingStudents = false
        guard let courseId, courseId > 0, teacherId > 0 else { return }
        loadingStudents = true
        defer { if lookup == token { loadingStudents = false } }
        do {
            let result: EditResponse<StudentAccessRow> = try await api.get(
                "Course/getAllowStudents",
                query: ["teacherId": String(teacherId), "courseId": String(courseId)])
            guard lookup == token, !Task.isCancelled else { return }
            availableStudents = try result.rows()
        } catch {
            if lookup == token && !Task.isCancelled { studentListError = error.localizedDescription }
        }
    }

    func allow(studentId: Int, courseId: Int, teacherId: Int) async -> Bool {
        guard teacherId > 0, courseId > 0, studentId > 0 else { return false }
        do {
            try Task.checkCancellation()
            try await api.postEdit("Course/allowAccess?teacherId=\(teacherId)&courseId=\(courseId)&studentId=\(studentId)")
            availableStudents.removeAll { $0.studentId == studentId }
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func revoke(_ grant: StudentAccessRow, teacherId: Int) async {
        guard let id = grant.accessId, grants.contains(where: { $0.accessId == id }) else { return }
        do {
            try await api.postEdit("Course/revokeAccess?accessId=\(id)")
            grants.removeAll { $0.accessId == id }
        } catch { errorMessage = error.localizedDescription }
    }

    func editCourses(studentId: Int) async throws -> [EditTeacher] {
        let result: EditResponse<EditTeacher> = try await api.get(
            "Student/getEditCourses", query: ["studentId": String(studentId)])
        return try result.rows()
    }

    func copies(teacherId: Int, courseId: Int, studentId: Int) async throws -> [TeacherCourseLesson] {
        let teachers = try await editCourses(studentId: studentId)
        guard teachers.contains(where: {
            $0.teacherId == teacherId && $0.courses.contains { $0.courseId == courseId }
        }) else { throw NetworkError.server("Edit access is no longer available.") }
        return try await sharedCopies(teacherId: teacherId, courseId: courseId, studentId: studentId)
    }

    private func sharedCopies(teacherId: Int, courseId: Int, studentId: Int) async throws -> [TeacherCourseLesson] {
        let result: EditResponse<TeacherCourseLesson> = try await api.get(
            "Student/getEditCoursesLesson", query: [
                "teacherId": String(teacherId), "courseId": String(courseId), "studentId": String(studentId)
            ])
        return try result.rows()
    }

    // sendEditRequest writes to the supplied lesson ID. Only submit a verified shared copy.
    func submit(teacherId: Int, courseId: Int, studentId: Int, copyId: Int,
                title: String, html: String) async throws {
        let allowed = try await copies(teacherId: teacherId, courseId: courseId, studentId: studentId)
        guard copyId > 0, allowed.contains(where: { $0.lessonId == copyId }) else {
            throw NetworkError.server("This lesson is not your editable copy.")
        }
        try Task.checkCancellation()
        try await api.postEdit(
            "Student/sendEditRequest?teacherId=\(teacherId)&studentId=\(studentId)&lessonId=\(copyId)",
            body: ["title": title, "content": html])
    }
}
