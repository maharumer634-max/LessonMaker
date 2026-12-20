//
//  TeacherRootView.swift
//  LessonMaker
//
//  Layer 3: UI
//  Home of the teacher: 3 tabs at the bottom + side menu.
//

import SwiftUI

struct TeacherRootView: View {
    var onLogout: () -> Void = {}

    @EnvironmentObject var auth: AuthService
    @EnvironmentObject var requestService: RequestService
    @Environment(\.scenePhase) private var phase

    @State private var selectedTab = 0          // 0 = Courses, 1 = Requests, 2 = Profile
    @State private var showMenu = false         // is the side menu open?

    var body: some View {
        NavigationStack {
            ZStack {
                VStack(spacing: 0) {
                    tabContent
                        .frame(maxHeight: .infinity)

                    BottomTabBar(
                        titles: ["Courses", "Requests", "Profile"],
                        icons: ["book", "envelope", "person"],
                        selected: $selectedTab,
                        notificationTab: requestService.inbox(for: auth.userId).isEmpty ? nil : 1
                    )
                }

                TeacherSideMenu(isOpen: $showMenu)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .task(id: phase == .active ? auth.userId : 0) {
            let teacherId = auth.userId
            guard phase == .active, teacherId > 0 else { return }
            while !Task.isCancelled {
                // Keep the last successful inbox when a background refresh fails.
                try? await requestService.refreshInbox(teacherId: teacherId)
                do { try await Task.sleep(for: .seconds(15)) }
                catch { return }
            }
        }
    }

    // The screen of the selected tab
    @ViewBuilder
    var tabContent: some View {
        if selectedTab == 0 {
            MyCoursesView(onMenuTap: { showMenu = true })
        } else if selectedTab == 1 {
            RequestsView()
        } else {
            ProfileView(
                title: "Teacher Profile",
                name: auth.currentUser?.name ?? "",
                designation: auth.currentUser?.designation ?? "",
                rows: [
                    ProfileRow(label: "Email", value: auth.currentUser?.email ?? ""),
                    ProfileRow(label: "Department", value: auth.currentUser?.department ?? "")
                ],
                onLogout: onLogout
            )
        }
    }
}

#Preview {
    TeacherRootView()
        .withPreviewServices()
}
