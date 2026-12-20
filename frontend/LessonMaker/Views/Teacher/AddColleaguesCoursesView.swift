//
//  AddColleaguesCoursesView.swift
//  LessonMaker
//
//  Layer 3: UI – teacher: ask a colleague for the lecture notes of a course.
//

import SwiftUI

struct AddColleaguesCoursesView: View {

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(
                title: "Add Colleagues’ Courses",
                subtitle: "Browse courses and request their lecture notes",
                showBack: true
            )

            ColleagueList(approvedOnly: false)
        }
        .background(Color.lmBackground)
        .toolbar(.hidden, for: .navigationBar)
    }
}

struct ColleagueList: View {
    let approvedOnly: Bool
    @EnvironmentObject private var auth: AuthService
    @EnvironmentObject private var requests: RequestService
    @State private var courses: [SharedCourseRow] = []
    @State private var loading = true
    @State private var errorMessage: String?
    @State private var retry = 0

    @State private var sending = false

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                if loading {
                    ProgressView("Loading courses...")
                } else if let errorMessage {
                    Text(errorMessage)
                    Button("Try Again") { retry += 1 }
                } else if courses.isEmpty {
                    Text(approvedOnly ? "No courses shared with you yet" : "No more courses to request")
                        .foregroundStyle(Color.lmMuted)
                        .padding(.top, 30)
                } else {
                    ForEach(courses) { row in
                        let course = row.course
                        if approvedOnly {
                            NavigationLink {
                                StudentLectureNotesView(course: course)
                            } label: {
                                CourseCard(course: course, showInstructor: true, showViewNotes: true)
                            }
                            .buttonStyle(.plain)
                        } else {
                            let status = row.status
                            CourseCard(
                                course: course,
                                showInstructor: true,
                                buttonTitle: status == "pending" ? "Request Pending" :
                                    (status == "rejected" ? "Declined • Request Again" : "Request Course Notes"),
                                buttonDone: status == "pending",
                                onButtonTap: {
                                    guard !sending else { return }
                                    sending = true
                                    Task {
                                        defer { sending = false }
                                        do {
                                            try await requests.requestNotes(row, requester: auth.userId)
                                            retry += 1
                                        } catch {
                                            errorMessage = error.localizedDescription
                                        }
                                    }
                                }
                            )
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .disabled(sending)
        .refreshable { retry += 1 }
        .task(id: "\(auth.userId):\(retry)") {
            let id = auth.userId
            loading = true
            errorMessage = nil
            courses = []
            do {
                let result = try await requests.colleagueCourses(teacherId: id, approved: approvedOnly)
                guard !Task.isCancelled, auth.userId == id else { return }
                courses = result
            } catch {
                guard !Task.isCancelled, auth.userId == id else { return }
                errorMessage = error.localizedDescription
            }
            loading = false
        }
    }
}

#Preview {
    NavigationStack {
        AddColleaguesCoursesView()
    }
    .withPreviewServices()
}
