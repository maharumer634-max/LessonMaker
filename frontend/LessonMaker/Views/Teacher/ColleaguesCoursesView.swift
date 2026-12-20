//
//  ColleaguesCoursesView.swift
//  LessonMaker
//
//  Layer 3: UI – teacher: courses that colleagues shared with me.
//

import SwiftUI

struct ColleaguesCoursesView: View {
    @State private var showAddCourses = false


    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(
                title: "Colleagues’ Courses",
                subtitle: "Approved courses • Read-only access",
                showBack: true
            )

            ColleagueList(approvedOnly: true)

            BottomButton(title: "Add Colleagues’ Courses", icon: "plus") {
                showAddCourses = true
            }
        }
        .background(Color.lmBackground)
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(isPresented: $showAddCourses) {
            AddColleaguesCoursesView()
        }
    }
}

#Preview {
    NavigationStack {
        ColleaguesCoursesView()
    }
    .withPreviewServices()
}
