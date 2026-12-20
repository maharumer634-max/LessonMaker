import SwiftUI

struct MyCoursesView: View {

    var onMenuTap: () -> Void = {}

    @EnvironmentObject var auth: AuthService
    @EnvironmentObject var courseService: TeacherMyCoursesService

    var body: some View {

        VStack(spacing: 0) {

            ScreenHeader(
                title: "My Courses",
                subtitle: "Welcome back, \(auth.currentUser?.name ?? "")",
                rightIcon: "line.3.horizontal",
                onRightTap: onMenuTap
            )

            if courseService.isLoading {

                ProgressView("Loading Courses...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

            } else if !courseService.errorMessage.isEmpty {

                VStack(spacing: 12) {

                    Text(courseService.errorMessage)
                        .foregroundStyle(Color.lmMuted)

                    Button("Try Again") {
                        Task {
                            await courseService.loadTeacher(
                                teacherId: auth.userId
                            )
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            } else {

                ScrollView {

                    LazyVStack(spacing: 14) {

                        ForEach(courseService.myCourses) { course in

                            NavigationLink {
                                LectureNotesView(
                                    teacherId: auth.userId,
                                    courseId: course.courseId ?? 0,
                                    courseName: course.courseName ?? "",
                                    courseCode: course.courseCode ?? ""
                                )
                            } label: {

                                TeacherCourseCard(course: course)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 16)
                }
            }
        }
        .background(Color.lmBackground)
        .task {
            await courseService.loadTeacher(teacherId: auth.userId)
        }
    }
}

// MARK: - Teacher Course Card

struct TeacherCourseCard: View {

    var course: TeacherMyCourse

    var body: some View {

        VStack(alignment: .leading, spacing: 0) {

            HStack {
                CodeBadge(code: course.courseCode ?? "")
                Spacer()
            }

            Text(course.courseName ?? "")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color.lmNavy)
                .padding(.top, 14)

            HStack(spacing: 6) {
                Image(systemName: "doc.text")
                Text("\(course.lessonCount ?? 0) Lecture Notes")
            }
            .font(.system(size: 13))
            .foregroundStyle(Color.lmMuted)
            .padding(.top, 10)
        }
        .cardStyle(radius: 16)
    }
}
