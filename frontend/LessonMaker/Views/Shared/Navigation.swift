//
//  Navigation.swift
//  LessonMaker
//
//  The tab bar at the bottom and the side menu. Teacher and Student both use them.
//

import SwiftUI

// Bottom tab bar.
// titles[0] and icons[0] are the first tab, and so on.
// "selected" is the number of the tab that is open.
struct BottomTabBar: View {
    var titles: [String]
    var icons: [String]
    @Binding var selected: Int
    var notificationTab: Int? = nil

    var body: some View {
        VStack(spacing: 0) {
            Divider()

            HStack {
                ForEach(0..<titles.count, id: \.self) { i in
                    Button {
                        selected = i
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: icons[i])
                                .font(.system(size: 18))
                                .frame(width: 56, height: 32)
                                .background(selected == i ? Color.lmBlue.opacity(0.12) : Color.clear)
                                .clipShape(Capsule())
                                .overlay(alignment: .topTrailing) {
                                    if notificationTab == i {
                                        Circle()
                                            .fill(Color.red)
                                            .frame(width: 10, height: 10)
                                            .overlay(Circle().stroke(Color.white, lineWidth: 1))
                                            .offset(x: -10, y: 2)
                                            .accessibilityHidden(true)
                                    }
                                }

                            Text(titles[i])
                                .font(.system(size: 11, weight: selected == i ? .semibold : .regular))
                        }
                        .foregroundStyle(selected == i ? Color.lmBlue : Color.lmMuted)
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    .accessibilityValue(notificationTab == i ? "Pending notes requests" : "")
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .padding(.bottom, 6)
        }
        .background(Color.white.ignoresSafeArea(edges: .bottom))
    }
}

// One row of the side menu
struct MenuItem {
    var title: String
    var icon: String
    var badge: Int = 0     // red number on the right (0 = hidden)
}

// Side menu that slides in from the left.
// When isOpen is false nothing is drawn.
// onSelect gets the number of the tapped row (0 = first row).
struct SideMenu: View {
    @Binding var isOpen: Bool
    var workspace: String          // "TEACHER WORKSPACE"
    var userName: String
    var accountLabel: String       // "Teacher account"
    var items: [MenuItem]
    var onSelect: (Int) -> Void

    var body: some View {
        ZStack(alignment: .leading) {
            if isOpen {
                // dark background, tap on it to close the menu
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .onTapGesture {
                        isOpen = false
                    }
                    .transition(.opacity)

                panel
                    .transition(.move(edge: .leading))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: isOpen)
    }

    // the white part of the menu
    var panel: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "graduationcap")
                    .font(.system(size: 20))
                    .foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(Color.lmBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 10))

                Text("Lesson Maker")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.lmNavy)
            }
            .padding(.top, 8)

            Text(workspace)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.lmMuted)
                .padding(.top, 24)
                .padding(.bottom, 14)

            Divider()

            ForEach(0..<items.count, id: \.self) { i in
                Button {
                    onSelect(i)
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: items[i].icon)
                            .foregroundStyle(Color.lmMuted)
                            .frame(width: 22)

                        Text(items[i].title)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Color.lmNavy)

                        Spacer()

                        if items[i].badge > 0 {
                            CountBadge(count: items[i].badge)
                        }
                    }
                    .padding(.vertical, 18)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            Spacer()

            Divider()

            HStack(spacing: 12) {
                InitialsCircle(initials: makeInitials(userName))

                VStack(alignment: .leading, spacing: 2) {
                    Text(userName)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.lmNavy)
                    Text(accountLabel)
                        .font(.system(size: 13))
                        .foregroundStyle(Color.lmMuted)
                }
            }
            .padding(.vertical, 16)
        }
        .padding(.horizontal, 24)
        .frame(width: 290)
        .frame(maxHeight: .infinity)
        .background(Color.white.ignoresSafeArea())
    }
}

struct TeacherSideMenu: View {
    @Binding var isOpen: Bool
    @EnvironmentObject var auth: AuthService
    @EnvironmentObject var requestService: RequestService
    @State private var selectedItem: Int?

    var body: some View {
        SideMenu(
            isOpen: $isOpen,
            workspace: "TEACHER WORKSPACE",
            userName: auth.currentUser?.name ?? "Teacher",
            accountLabel: "Teacher account",
            items: menuItems
        ) { index in
            isOpen = false
            selectedItem = index
        }
        .navigationDestination(item: $selectedItem) { index in
            switch index {
            case 0: ArchivedView()
            case 1: ColleaguesCoursesView()
            case 2: NotesApprovalsView()
            case 3: AllowAccessView()
            case 4: AllowedStudentsView()
            default: EmptyView()
            }
        }
        .task {
            await requestService.loadTeacher(teacherId: auth.userId)
        }
    }

    // Rows of the side menu (the red number of Notes Approvals = edit requests waiting)
    var menuItems: [MenuItem] {
        return [
            MenuItem(title: "Archived", icon: "archivebox"),
            MenuItem(title: "Colleagues’ Courses", icon: "rectangle.on.rectangle"),
            MenuItem(title: "Notes Approvals", icon: "checkmark", badge: requestService.deferred.count),
            MenuItem(title: "Allow Students", icon: "plus"),
            MenuItem(title: "Allowed Students", icon: "person.2")
        ]
    }
}

struct StudentSideMenu: View {
    @Binding var isOpen: Bool
    @EnvironmentObject private var auth: AuthService
    @State private var showEditAccess = false

    var body: some View {
        SideMenu(
            isOpen: $isOpen,
            workspace: "STUDENT WORKSPACE",
            userName: auth.currentUser?.name ?? "Student",
            accountLabel: "Student account",
            items: [MenuItem(title: "Edit Access", icon: "pencil")]
        ) { _ in
            isOpen = false
            showEditAccess = true
        }
        .navigationDestination(isPresented: $showEditAccess) {
            EditAccessView()
        }
    }
}
