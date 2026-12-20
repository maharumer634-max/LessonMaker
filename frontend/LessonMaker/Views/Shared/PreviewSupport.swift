//
//  PreviewSupport.swift
//  LessonMaker
//
//  Only for the Xcode previews: gives a preview all the services.
//  A preview has no API, so the lists are empty. Run the app to see real data.
//

import SwiftUI

extension View {
    @MainActor
    func withPreviewServices() -> some View {
        self
            .environmentObject(AuthService())
            .environmentObject(CourseService())
            .environmentObject(LessonService())
            .environmentObject(TeacherMyCoursesService())
            .environmentObject(TeacherCourseLessonsService())
            .environmentObject(AccessService())
            .environmentObject(RequestService())
            .environmentObject(RecordService())
    }
}
