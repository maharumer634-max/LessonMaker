import Foundation
import Combine

struct ColleagueRequest: Identifiable, Decodable {
    let requestId: Int
    let requestingTeacherName: String
    let courseCode: String
    let courseName: String
    var id: Int { requestId }
    var courseTitle: String { courseCode + " • " + courseName }
}

struct SharedCourseRow: Decodable, Identifiable {
    let courseId: Int
    let courseCode: String
    let courseName: String
    let teacherId: Int?
    let teacherName: String?
    let courseOwnerTeacherId: Int?
    let courseOwnerTeacherName: String?
    let lessonCount: Int
    let requestStatus: String?
    var owner: Int { courseOwnerTeacherId ?? teacherId ?? 0 }
    var id: String { String(owner) + "-" + String(courseId) }
    var status: String { (requestStatus ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
    var course: Course {
        Course(id: courseId, code: courseCode, title: courseName, department: "",
               instructorId: owner, instructorName: courseOwnerTeacherName ?? teacherName ?? "Teacher",
               isArchived: false, notesCount: lessonCount)
    }
}

struct EditHistory: Decodable, Identifiable {
    let requestId: Int
    let status: String
    let lessonTitle: String?
    let teacherName: String?
    let courseCode: String?
    let comment: String?
    var id: Int { requestId }
}

private struct ReviewRow: Decodable {
    let requestId: Int
    let lessonId: Int
    let studentId: Int
    let studentName: String
    let aridNo: String?
    let lessonTitle: String?
    let courseCode: String
    let courseName: String
}

@MainActor
final class RequestService: ObservableObject {
    @Published private(set) var suggestions: [EditSuggestion] = []
    @Published private(set) var deferred: [EditSuggestion] = []
    @Published var errorMessage: String?
    private let api = NetworkLayer.shared
    private var currentTeacher: Int?
    private var generation = 0

    private func pending(_ teacherId: Int, later: Bool) async throws -> [EditSuggestion] {
        let path = later ? "Teacher/getNotesForApproval" : "Teacher/getMyLessonsEditRequests"
        let result: EditResponse<ReviewRow> = try await api.get(path, query: ["teacherId": String(teacherId)])
        return try result.rows().map { row in
            EditSuggestion(id: row.requestId, studentId: row.studentId, studentName: row.studentName,
                           aridNo: row.aridNo ?? "", program: row.courseCode, lessonId: row.lessonId,
                           lessonTitle: row.lessonTitle ?? "Untitled lesson", courseCode: row.courseCode,
                           courseTitle: row.courseName, newContent: "", status: .pending)
        }
    }

    func loadTeacher(teacherId: Int) async {
        generation += 1
        let token = generation
        if currentTeacher != teacherId {
            suggestions = []
            deferred = []
            currentTeacher = teacherId
        }
        do {
            let inbox = try await pending(teacherId, later: false)
            let later = try await pending(teacherId, later: true)
            guard token == generation, !Task.isCancelled else { return }
            suggestions = inbox
            deferred = later
        } catch {
            if token == generation && !Task.isCancelled { errorMessage = error.localizedDescription }
        }
    }

    func colleagueCourses(teacherId: Int, approved: Bool) async throws -> [SharedCourseRow] {
        let route = approved ? "getApprovedColleagueCourses" : "getSameCourseTeachers"
        let response: EditResponse<SharedCourseRow> = try await api.get(
            "Teacher/" + route, query: ["teacherId": String(teacherId)])
        return try response.rows().filter {
            $0.owner > 0 && $0.owner != teacherId &&
            (approved ? $0.courseOwnerTeacherId != nil : $0.status != "approved")
        }
    }

    @Published private var notesInbox: [ColleagueRequest] = []
    private var inboxOwner: Int?
    private var inboxSequence = 0
    private var appliedSequence = 0

    func inbox(for teacherId: Int) -> [ColleagueRequest] {
        inboxOwner == teacherId ? notesInbox : []
    }

    func refreshInbox(teacherId: Int) async throws {
        inboxSequence += 1
        let sequence = inboxSequence
        if inboxOwner != teacherId {
            inboxOwner = teacherId
            notesInbox = []
        }
        let rows = try await incomingRequests(teacherId: teacherId)
        guard !Task.isCancelled, inboxOwner == teacherId, sequence > appliedSequence else { return }
        appliedSequence = sequence
        notesInbox = rows
    }

    func incomingRequests(teacherId: Int) async throws -> [ColleagueRequest] {
        let response: EditResponse<ColleagueRequest> = try await api.get(
            "Teacher/getColleagueCourseRequests", query: ["teacherId": String(teacherId)])
        return try response.rows()
    }

    func requestNotes(_ row: SharedCourseRow, requester: Int) async throws {
        guard requester > 0, row.owner > 0, requester != row.owner,
              row.status != "pending", row.status != "approved", row.courseOwnerTeacherId == nil else {
            throw NetworkError.server("This course cannot be requested.")
        }
        try await api.postEdit("Teacher/sendColleagueCourseRequest?teacherId=\(requester)&courseId=\(row.courseId)&courseOwnerTeacherId=\(row.owner)")
    }

    func answerNotesRequest(_ request: ColleagueRequest, accepted: Bool, teacherId: Int) async throws {
        let route = accepted ? "acceptColleagueCourseRequest" : "rejectColleagueCourseRequest"
        try await api.postEdit("Teacher/\(route)?requestId=\(request.id)&teacherId=\(teacherId)")
        guard inboxOwner == teacherId else { return }
        // Ignore reads that started before this decision succeeded.
        appliedSequence = inboxSequence
        notesInbox.removeAll { $0.id == request.id }
    }

    func postpone(_ suggestion: EditSuggestion, teacherId: Int) async {
        guard currentTeacher == teacherId, suggestions.contains(suggestion) else { return }
        do {
            try await api.postEdit("Teacher/moveEditRequestToApprovals?editRequestId=\(suggestion.id)")
            suggestions.removeAll { $0.id == suggestion.id }
            if !deferred.contains(suggestion) { deferred.insert(suggestion, at: 0) }
        } catch { errorMessage = error.localizedDescription }
    }

    func review(_ item: EditSuggestion, teacherId: Int, approve: Bool, reason: String) async throws {
        let later = deferred.contains(item)
        guard currentTeacher == teacherId, later || suggestions.contains(item) else {
            throw NetworkError.server("Refresh the request list before reviewing.")
        }
        let active = try await pending(teacherId, later: later)
        guard active.contains(item) else {
            throw NetworkError.server("This request is no longer pending.")
        }
        if approve {
            try await api.postEdit("Teacher/acceptEditRequest?requestId=\(item.id)&teacherId=\(teacherId)&studentId=\(item.studentId)")
        } else {
            let comment = reason.trimmingCharacters(in: .whitespacesAndNewlines)
            let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))
            guard !comment.isEmpty, let encoded = comment.addingPercentEncoding(withAllowedCharacters: allowed) else {
                throw NetworkError.server("Enter a reason for the student.")
            }
            try await api.postEdit("Teacher/rejectEditRequest?requestId=\(item.id)&reason=\(encoded)")
        }
        // Confirm the write before dismissing review or clearing its badge.
        let remaining: [EditSuggestion]
        do {
            remaining = try await pending(teacherId, later: later)
        } catch {
            throw NetworkError.server("Decision sent, but the server status could not be verified. Refresh Edit Requests before trying again.")
        }
        guard currentTeacher == teacherId else { return }
        guard !remaining.contains(where: { $0.id == item.id }) else {
            throw NetworkError.server("Request #\(item.id) is still pending on the server. The decision was not confirmed.")
        }
        generation += 1
        if later { deferred = remaining } else { suggestions = remaining }
    }

    func history(studentId: Int) async throws -> [EditHistory] {
        let result: EditResponse<EditHistory> = try await api.get(
            "Student/getMyEditRequests", query: ["studentId": String(studentId)])
        return try result.rows()
    }
}
