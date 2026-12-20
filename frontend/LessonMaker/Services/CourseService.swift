//
//  CourseService.swift
//  LessonMaker
//
//  Services: the course lists of the teacher and of the student.
//  API:  GET  /api/teachers/{id}/courses
//        GET  /api/Student/studentCourses?studentId={id}
//        GET /api/Teacher/colleaguesCourses?teacherId={id}
//

import Foundation
import Combine

private struct StudentCoursesResponse: Decodable {
    let status: String
    let message: String?
    let data: [Enrollment]?

    struct Enrollment: Decodable {
        let courseId: Int
        let courseCode: String?
        let courseName: String?
        let teacherId: Int
        let teacherName: String?
        let lessonCount: Int
    }
}

// the answer of GET /api/teachers/{id}/courses
struct TeacherCourses: Decodable {
    var myCourses: [Course]
    var archivedCourses: [Course]
    var colleagueCourses: [Course]
    var requestableCourses: [Course]
    var requestedCourseIds: [Int]
}

private struct ColleagueResponse: Decodable {
    let status: String
    let message: String?
    let data: [Assignment]?

    struct Assignment: Decodable {
        let courseId: Int
        let courseCode: String
        let courseName: String
        let teacherName: String
        let techerId: Int? // spelling returned by TeacherController
        let teacherId: Int?
        let lessonCount: Int
    }
}

@MainActor
final class CourseService: ObservableObject {
    @Published var myCourses: [Course] = []            // teacher: my own courses
    @Published var archivedCourses: [Course] = []      // teacher: my archived courses
    @Published var colleagueCourses: [Course] = []     // teacher: courses colleagues shared with me
    @Published var requestableCourses: [Course] = []   // teacher: courses I can ask for
    @Published var requestedCourseIds: [Int] = []      // teacher: courses I asked for (waiting)
    @Published var errorMessage: String? = nil

    private let api = ApiClient.shared

    // MARK: - Teacher

    func loadTeacher(teacherId: Int) async {
        do {
            let result: TeacherCourses = try await api.get("/api/teachers/\(teacherId)/courses")
            myCourses = result.myCourses
            archivedCourses = result.archivedCourses
            colleagueCourses = result.colleagueCourses
            requestableCourses = result.requestableCourses
            requestedCourseIds = result.requestedCourseIds
        } catch {
            errorMessage = ApiClient.message(for: error)
        }
    }

    func colleagues(for teacherId: Int) async throws -> [Course] {
        guard teacherId > 0 else { throw NetworkError.server("Please sign in again.") }
        let result: ColleagueResponse = try await NetworkLayer.shared.get(
            "Teacher/colleaguesCourses", query: ["teacherId": String(teacherId)]
        )
        if result.status == "0", result.data?.isEmpty == true { return [] }
        guard result.status == "1", let rows = result.data else {
            throw NetworkError.server(result.message ?? "Could not load courses.")
        }
        var seen = Set<String>()
        var courses = [Course]()
        for row in rows {
            guard let owner = row.teacherId ?? row.techerId, owner > 0, owner != teacherId,
                  seen.insert("\(owner):\(row.courseId)").inserted else { continue }
            courses.append(Course(id: row.courseId, code: row.courseCode, title: row.courseName,
                                  department: "", instructorId: owner, instructorName: row.teacherName,
                                  isArchived: false, notesCount: row.lessonCount))
        }
        return courses.sorted { ($0.code, $0.instructorName) < ($1.code, $1.instructorName) }
    }

    // MARK: - Student

    func loadStudent(studentId: Int) async throws -> [Course] {
        guard studentId > 0 else {
            throw NetworkError.server("Please log in again.")
        }
        let response: StudentCoursesResponse = try await NetworkLayer.shared.get(
            "Student/studentCourses",
            query: ["studentId": String(studentId)]
        )
        if response.status == "0", response.data?.isEmpty == true { return [] }
        guard response.status == "1", let courses = response.data else {
            throw NetworkError.server(response.message ?? "Could not load courses.")
        }

        return courses.map { item in
            Course(
                id: item.courseId,
                code: item.courseCode ?? "",
                title: item.courseName ?? "Untitled course",
                department: "",
                instructorId: item.teacherId,
                instructorName: item.teacherName ?? "Unknown",
                isArchived: false,
                notesCount: item.lessonCount
            )
        }
    }
}
