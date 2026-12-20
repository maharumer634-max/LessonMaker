//
//  StudentRootView.swift
//  LessonMaker
//
//  Layer 3: UI
//  Home of the student: 2 tabs at the bottom + side menu + screen navigation.
//

import SwiftUI

struct StudentRootView: View {
    var onLogout: () -> Void = {}

    @EnvironmentObject var auth: AuthService
    @State private var selectedTab = 0          // 0 = My Courses, 1 = Profile
    @State private var showMenu = false

    var body: some View {
        NavigationStack {
            ZStack {
                VStack(spacing: 0) {
                    tabContent
                        .frame(maxHeight: .infinity)

                    BottomTabBar(
                        titles: ["My Courses", "Profile"],
                        icons: ["book", "person"],
                        selected: $selectedTab
                    )
                }

                StudentSideMenu(isOpen: $showMenu)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    @ViewBuilder
    var tabContent: some View {
        if selectedTab == 0 {
            StudentCoursesView(onMenuTap: { showMenu = true })
        } else {
            ProfileView(
                title: "Student Profile",
                name: auth.currentUser?.name ?? "",
                designation: "Student, \(auth.currentUser?.program ?? "") Dept",
                rows: [
                    ProfileRow(label: "ARID Number", value: auth.currentUser?.identifier ?? ""),
                    ProfileRow(label: "Email", value: auth.currentUser?.email ?? ""),
                    ProfileRow(label: "Department", value: auth.currentUser?.department ?? ""),
                    ProfileRow(label: "Semester", value: semesterText(auth.currentUser?.semester ?? 0))
                ],
                onLogout: onLogout
            )
        }
    }

    // 7 -> "7th"
    func semesterText(_ number: Int) -> String {
        if number == 1 {
            return "1st"
        } else if number == 2 {
            return "2nd"
        } else if number == 3 {
            return "3rd"
        }
        return "\(number)th"
    }
}

#Preview {
    StudentRootView()
        .withPreviewServices()
}
