//
//  ProfileView.swift
//  LessonMaker
//
//  Profile screen. Teacher and Student both use it.
//

import SwiftUI

struct ProfileView: View {
    var title: String               // "Teacher Profile"
    var name: String
    var designation: String         // "Associate Professor, CS Dept"
    var rows: [ProfileRow]
    var onLogout: () -> Void

    @State private var showLogoutAlert = false

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: title, subtitle: "Your account details")

            // name and details
            VStack(spacing: 0) {
                HStack(spacing: 16) {
                    InitialsCircle(initials: makeInitials(name), size: 68)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(name)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(Color.lmNavy)
                        Text(designation)
                            .font(.system(size: 14))
                            .foregroundStyle(Color.lmMuted)
                    }
                    Spacer()
                }
                .padding(.top, 24)

                VStack(spacing: 14) {
                    ForEach(rows) { row in
                        HStack {
                            Text(row.label)
                                .font(.system(size: 14))
                                .foregroundStyle(Color.lmMuted)
                            Spacer()
                            Text(row.value)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Color.lmNavy)
                        }
                    }
                }
                .padding(.top, 22)
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 24)
            .background(Color.white)

            Divider()

            // buttons
            VStack(spacing: 12) {
                Button {
                    print("Edit Profile")   // TODO: edit profile screen
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "square.and.pencil")
                        Text("Edit Profile")
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.lmNavy)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.lmFieldBorder, lineWidth: 1)
                    )
                }

                Button {
                    showLogoutAlert = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                        Text("Logout")
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.lmRed)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(Color.lmRed.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)

            Spacer()
        }
        .background(Color.lmBackground)
        .alert("Logout?", isPresented: $showLogoutAlert) {
            Button("Logout", role: .destructive) {
                onLogout()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to logout?")
        }
    }
}

#Preview {
    ProfileView(
        title: "Student Profile",
        name: "Sajid Mahmood",
        designation: "Student, BSCS Dept",
        rows: [ProfileRow(label: "ARID Number", value: "23-ARID-0428")],
        onLogout: {}
    )
}
