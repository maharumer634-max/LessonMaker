//
//  StudentLectureNotesView.swift
//  LessonMaker
//
//  Layer 3: UI – student: lecture notes of one course. The student can only read them.
//

import SwiftUI

struct StudentLectureNotesView: View {
    var course: Course

    @StateObject private var lessonService = TeacherCourseLessonsService()
    @State private var retry = 0
    @State private var waiting = true

    @State private var searchText = ""

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(
                title: "\(course.code) Lecture Notes",
                subtitle: course.title,
                showBack: true
            )

            ScrollView {
                VStack(spacing: 12) {
                    SearchBox(placeholder: "Search lessons...", text: $searchText)

                    if waiting || lessonService.isLoading {
                        ProgressView("Loading lecture notes...")
                            .padding(.top, 40)
                    } else if !lessonService.errorMessage.isEmpty {
                        Text(lessonService.errorMessage)
                            .foregroundStyle(Color.lmMuted)
                        Button("Try Again") { retry += 1 }
                    } else if lessonService.lessons.isEmpty {
                        Text(searchText.isEmpty ? "No lecture notes found" : "No matching lessons")
                            .foregroundStyle(Color.lmMuted)
                            .padding(.top, 40)
                    } else {
                        ForEach(lessonService.lessons) { lesson in
                            NavigationLink {
                                StudentLessonView(
                                    lessonId: lesson.lessonId,
                                    courseCode: course.code,
                                    lessonTitle: lesson.lessonTitle ?? "Untitled lesson",
                                    studentName: lesson.studentName
                                )
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(lesson.lessonTitle ?? "Untitled lesson")
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(Color.lmNavy)
                                        LessonEditCredit(studentName: lesson.studentName)
                                        Text(String((lesson.createdAt ?? "").prefix(10)))
                                            .font(.system(size: 12))
                                            .foregroundStyle(Color.lmMuted)
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(Color.lmMuted)
                                }
                                .cardStyle()
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
            }
        }
        .background(Color.lmBackground)
        .toolbar(.hidden, for: .navigationBar)
        .task(id: "\(course.instructorId):\(course.id):\(retry):\(searchText)") {
            waiting = true
            if !searchText.isEmpty {
                try? await Task.sleep(for: .milliseconds(350))
            }
            guard !Task.isCancelled else { return }
            await lessonService.load(
                teacherId: course.instructorId,
                courseId: course.id,
                search: searchText
            )
            if !Task.isCancelled { waiting = false }
        }
    }
}

#Preview {
    NavigationStack {
        StudentLectureNotesView(course: Course.sample)
    }
    .withPreviewServices()
}
