
import SwiftUI

struct LectureNotesView: View {

    // Values received from MyCoursesView
    var teacherId: Int
    var courseId: Int
    var courseName: String
    var courseCode: String

    @State private var showEditor = false
    @State private var selectedLessonId: Int?

    @EnvironmentObject var courseLessons: TeacherCourseLessonsService

    @State private var searchText = ""
    @State private var lessonToDelete: TeacherCourseLesson? = nil
    @State private var showDeleteAlert = false

    @State private var isDeleting = false
    @State private var deleteError = ""
    @State private var showDeleteError = false
    @State private var refreshID = 0
    @State private var waitingForSearch = true

    var body: some View {

        VStack(spacing: 0) {

            // Header
            ScreenHeader(
                title: "\(courseCode) Lecture Notes",
                subtitle: courseName,
                showBack: true
            )

            // Lecture Notes List
            ScrollView {

                VStack(spacing: 12) {

                    SearchBox(
                        placeholder: "Search lessons...",
                        text: $searchText
                    )

                    if waitingForSearch || courseLessons.isLoading {
                        ProgressView("Loading lessons...")
                    } else if !courseLessons.errorMessage.isEmpty {
                        Text(courseLessons.errorMessage)
                            .foregroundStyle(Color.lmMuted)
                        Button("Try Again") { refreshID += 1 }
                    } else if courseLessons.lessons.isEmpty {

                        Text("No lecture notes found")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.lmMuted)
                            .padding(.top, 40)
                    }

                    ForEach(waitingForSearch ? [] : courseLessons.lessons) { item in
                        HStack(alignment: .top, spacing: 8) {

                            VStack(alignment: .leading, spacing: 4) {

                                Text(item.lessonTitle ?? "Untitled lesson")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Color.lmNavy)

                                LessonEditCredit(studentName: item.studentName)

                                Text(item.createdAt ?? "")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Color.lmMuted)
                            }

                            Spacer()

                            // Delete Button
                            PillButton(
                                title: "Delete",
                                icon: "trash",
                                color: Color.lmRed
                            ) {
                                lessonToDelete = item
                                showDeleteAlert = true
                            }

                            // Edit Button
                            PillButton(
                                title: "Edit",
                                icon: "pencil",
                                color: Color.lmBlue
                            ) {
                                selectedLessonId = item.lessonId
                                showEditor = true
                            }
                        }
                        .cardStyle()
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
            }

            // Add Lecture Note Button
            BottomButton(
                title: "Add Lecture Note",
                icon: "plus",
                action: { selectedLessonId = nil; showEditor = true }
            )
        }
        .disabled(isDeleting)
        .background(Color.lmBackground)
        .toolbar(.hidden, for: .navigationBar)

        .navigationDestination(isPresented: $showEditor) {
            LessonEditorView(
                teacherId: teacherId, courseId: courseId,
                courseCode: courseCode, courseName: courseName,
                lessonId: selectedLessonId,
                onSaved: {
                    searchText = ""
                    refreshID += 1
                }
            )
        }

        // Load lecture notes for selected course
        .task(id: "\(teacherId):\(courseId):\(refreshID):\(searchText)") {
            waitingForSearch = true
            if !searchText.isEmpty {
                try? await Task.sleep(for: .milliseconds(350))
            }
            guard !Task.isCancelled else { return }
            waitingForSearch = false
            await courseLessons.load(
                teacherId: teacherId,
                courseId: courseId,
                search: searchText
            )
        }

        .alert("Delete Lecture Note?", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive) {
                guard let item = lessonToDelete, !isDeleting else { return }
                isDeleting = true
                Task {
                    defer { isDeleting = false }
                    do {
                        try await courseLessons.deleteLesson(lessonId: item.lessonId)
                        refreshID += 1
                    } catch {
                        deleteError = error.localizedDescription
                        showDeleteError = true
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Delete \(lessonToDelete?.lessonTitle ?? "this lesson") permanently?")
        }
        .alert("Delete failed", isPresented: $showDeleteError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(deleteError)
        }
    }
}
