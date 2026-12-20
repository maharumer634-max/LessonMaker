import SwiftUI

// Create shared services once and present service errors across the app.
struct RootView: View {
    @StateObject private var auth = AuthService()
    @StateObject private var courseService = CourseService()
    @StateObject private var lessonService = LessonService()
    @StateObject private var teacherMyCoursesService = TeacherMyCoursesService()
    @StateObject private var teacherCourseLessonsService = TeacherCourseLessonsService()
    @StateObject private var accessService = AccessService()
    @StateObject private var requestService = RequestService()
    @StateObject private var recordService = RecordService()

    var body: some View {
        SplashView()
            .environmentObject(auth)
            .environmentObject(courseService)
            .environmentObject(lessonService)
            .environmentObject(teacherMyCoursesService)
            .environmentObject(teacherCourseLessonsService)
            .environmentObject(accessService)
            .environmentObject(requestService)
            .environmentObject(recordService)
            .alert("Something went wrong", isPresented: errorIsShown) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(currentError ?? "")
            }
    }

    // MARK: - Errors of the services

    // the first error message of any service (nil = no error)
    var currentError: String? {
        return courseService.errorMessage
            ?? lessonService.errorMessage
            ?? accessService.errorMessage
            ?? requestService.errorMessage
            ?? recordService.errorMessage
    }

    // true while an error message has to be shown. Pressing OK clears the messages.
    var errorIsShown: Binding<Bool> {
        Binding(
            get: { currentError != nil },
            set: { newValue in
                if newValue == false {
                    clearErrors()
                }
            }
        )
    }

    func clearErrors() {
        courseService.errorMessage = nil
        lessonService.errorMessage = nil
        accessService.errorMessage = nil
        requestService.errorMessage = nil
        recordService.errorMessage = nil
    }
}
