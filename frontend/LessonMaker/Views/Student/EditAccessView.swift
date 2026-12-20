import SwiftUI

struct EditAccessView: View {
    @EnvironmentObject private var auth: AuthService
    @EnvironmentObject private var access: AccessService
    @EnvironmentObject private var requests: RequestService
    @State private var teachers: [EditTeacher] = []
    @State private var history: [EditHistory] = []
    @State private var loading = true
    @State private var failure: String?
    @State private var retry = 0

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "Edit Access", subtitle: "Edit a copy and send it to your teacher", showBack: true)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if loading {
                        ProgressView("Loading courses...")
                    } else if let failure {
                        Text(failure)
                        Button("Try Again") { retry += 1 }
                    } else {
                        if teachers.isEmpty {
                            Text("No edit access yet. Ask your teacher to allow a course.")
                        }
                        ForEach(teachers) { teacher in
                            Text(teacher.teacherName).font(.headline)
                            ForEach(teacher.courses) { course in
                                NavigationLink {
                                    EditableLessons(teacherId: teacher.id, course: course)
                                } label: {
                                    HStack {
                                        CodeBadge(code: course.courseCode)
                                        Text(course.courseName)
                                        Spacer()
                                        Text("\(course.lessonCount)")
                                        Image(systemName: "chevron.right")
                                    }
                                    .cardStyle()
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        if !history.isEmpty {
                            Text("My Edit Requests").font(.headline)
                            ForEach(history) { item in
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(item.lessonTitle ?? "Lesson").font(.headline)
                                    Text([item.courseCode, item.teacherName].compactMap { $0 }.joined(separator: " • "))
                                        .font(.caption)
                                    Text(item.status).foregroundStyle(Color.lmBlue)
                                    if let comment = item.comment, !comment.isEmpty {
                                        Text(comment)
                                    }
                                }
                                .cardStyle()
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
            .refreshable { await load() }
        }
        .background(Color.lmBackground)
        .toolbar(.hidden, for: .navigationBar)
        .task(id: retry) { await load() }
    }

    private func load() async {
        let id = auth.userId
        loading = true
        failure = nil
        do {
            let result = try await access.editCourses(studentId: id)
            let changes = try await requests.history(studentId: id)
            guard !Task.isCancelled, auth.userId == id else { return }
            teachers = result
            history = changes
        } catch {
            if !Task.isCancelled { failure = error.localizedDescription }
        }
        loading = false
    }
}

private struct EditableLessons: View {
    let teacherId: Int
    let course: EditableCourse
    @EnvironmentObject private var auth: AuthService
    @EnvironmentObject private var access: AccessService
    @State private var copies: [TeacherCourseLesson] = []
    @State private var loading = true
    @State private var failure: String?
    @State private var retry = 0
    @State private var submitted = Set<Int>()

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: course.courseCode, subtitle: course.courseName, showBack: true)
            ScrollView {
                VStack(spacing: 14) {
                    Text("Your changes stay on your copy until your teacher approves them.")
                        .font(.footnote)
                    if loading {
                        ProgressView()
                    } else if let failure {
                        Text(failure)
                        Button("Try Again") { retry += 1 }
                    } else if copies.isEmpty {
                        Text("No editable copies available.")
                    } else {
                        ForEach(copies) { copy in
                            NavigationLink {
                                LessonEditorView(
                                    teacherId: teacherId, courseId: course.id,
                                    courseCode: course.courseCode, courseName: course.courseName,
                                    lessonId: copy.lessonId, editingStudentId: auth.userId,
                                    onSaved: { submitted.insert(copy.id) }
                                )
                            } label: {
                                HStack {
                                    Text(copy.lessonTitle ?? "Lesson")
                                    Spacer()
                                    Text(submitted.contains(copy.id) ? "Sent for review" : "Edit copy")
                                        .foregroundStyle(Color.lmBlue)
                                }
                                .cardStyle()
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(20)
            }
        }
        .background(Color.lmBackground)
        .toolbar(.hidden, for: .navigationBar)
        .task(id: retry) {
            loading = true
            failure = nil
            do {
                copies = try await access.copies(teacherId: teacherId, courseId: course.id, studentId: auth.userId)
            } catch {
                if !Task.isCancelled { failure = error.localizedDescription }
            }
            loading = false
        }
    }
}

#Preview {
    NavigationStack { EditAccessView() }
        .withPreviewServices()
}
