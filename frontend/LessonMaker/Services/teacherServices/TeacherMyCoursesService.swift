
import Foundation
import SwiftUI

// MARK: - API Response

struct TeacherMyCoursesResponse: Codable {

    let status: String?
    let message: String?
    let data: [TeacherMyCourse]?
}

// MARK: - Course Model

struct TeacherMyCourse: Codable, Identifiable {

    let courseId: Int?
    let courseCode: String?
    let courseName: String?
    let lessonCount: Int?

    var id: Int {
        courseId ?? 0
    }
}

// MARK: - Teacher My Courses Service

@MainActor

final class TeacherMyCoursesService: ObservableObject {
    @Published var myCourses: [TeacherMyCourse] = []
    @Published var isLoading = false
    @Published var errorMessage = ""

    func loadTeacher(teacherId: Int) async {
        isLoading = true
        errorMessage = ""
        defer { isLoading = false }

        do {
            let response: TeacherMyCoursesResponse =
                try await NetworkLayer.shared.get(
                    "Teacher/teacherCourses",
                    query: ["teacherId": String(teacherId)]
                )

            if response.status == "1" {
                myCourses = response.data ?? []
            } else {
                myCourses = []
                errorMessage = response.message ?? "No Courses Found"
            }
        } catch {
            myCourses = []
            errorMessage = error.localizedDescription
        }
    }
}
