//
//  ArchivedView.swift
//  LessonMaker
//
//  Layer 3: UI – teacher: archived courses.
//

import SwiftUI

struct ArchivedView: View {
    @EnvironmentObject var auth: AuthService
    @EnvironmentObject var courseService: CourseService

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(
                title: "Archived",
                subtitle: "Courses you have archived",
                showBack: true
            )

            ScrollView {
                VStack(spacing: 14) {
                    if courseService.archivedCourses.count == 0 {
                        Text("No archived courses")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.lmMuted)
                            .padding(.top, 40)
                    }

                    ForEach(courseService.archivedCourses) { course in
                        CourseCard(course: course)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
            }
        }
        .background(Color.lmBackground)
        .toolbar(.hidden, for: .navigationBar)
        .task {
            await courseService.loadTeacher(teacherId: auth.userId)
        }
    }
}

#Preview {
    NavigationStack {
        ArchivedView()
    }
    .withPreviewServices()
}
