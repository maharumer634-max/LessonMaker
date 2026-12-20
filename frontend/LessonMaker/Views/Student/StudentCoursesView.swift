//
//  StudentCoursesView.swift
//  LessonMaker
//
//  Layer 3: UI – student: "My Enrolled Courses".
//

import SwiftUI

struct StudentCoursesView: View {
    var onMenuTap: () -> Void = {}

    @EnvironmentObject var auth: AuthService
    @EnvironmentObject var courseService: CourseService

    @State private var searchText = ""

    // Keep results local so logging out discards the previous student's courses.
    @State private var enrolledCourses: [Course] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var retry = 0

    // the courses that match the search text
    var filteredCourses: [Course] {
        if searchText == "" {
            return enrolledCourses
        }
        let search = searchText.lowercased()
        return enrolledCourses.filter {
            $0.title.lowercased().contains(search) || $0.code.lowercased().contains(search)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(
                title: "My Enrolled Courses",
                subtitle: "Welcome back, \(auth.currentUser?.name ?? "") (\(auth.currentUser?.identifier ?? ""))",
                rightIcon: "line.3.horizontal",
                onRightTap: onMenuTap
            )

            ScrollView {
                VStack(spacing: 14) {
                    SearchBox(placeholder: "Search your courses...", text: $searchText)

                    if isLoading {
                        ProgressView("Loading courses...")
                            .padding(.top, 40)
                    } else if let errorMessage {
                        Text(errorMessage)
                            .foregroundStyle(Color.lmMuted)
                        Button("Try Again") { retry += 1 }
                    } else if filteredCourses.isEmpty {
                        Text(enrolledCourses.isEmpty ? "No courses enrolled this semester" : "No matching courses")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.lmMuted)
                            .padding(.top, 40)
                    }

                    ForEach(filteredCourses, id: \.self) { course in
                        NavigationLink {
                            StudentLectureNotesView(course: course)
                        } label: {
                            CourseCard(course: course, showInstructor: true, showViewNotes: true)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
            }
        }
        .background(Color.lmBackground)
        .task(id: "\(auth.userId):\(retry)") {
            let studentId = auth.userId
            isLoading = true
            errorMessage = nil
            enrolledCourses = []
            do {
                let courses = try await courseService.loadStudent(studentId: studentId)
                guard !Task.isCancelled, studentId == auth.userId else { return }
                enrolledCourses = courses
            } catch {
                guard !Task.isCancelled, studentId == auth.userId else { return }
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }
}

#Preview {
    NavigationStack {
        StudentCoursesView()
    }
    .withPreviewServices()
}
