//
//  AllowedStudentsView.swift
//  LessonMaker
//
//  Layer 3: UI – teacher: students who have access. The teacher can take the access back.
//

import SwiftUI

struct AllowedStudentsView: View {
    @EnvironmentObject var auth: AuthService
    @EnvironmentObject var accessService: AccessService

    @State private var grantToRevoke: StudentAccessRow? = nil
    @State private var showRevokeAlert = false

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(
                title: "Allowed Students",
                subtitle: "Approved Academic Members",
                showBack: true
            )

            ScrollView {
                VStack(spacing: 12) {
                    if accessService.grants.count == 0 {
                        Text("No students have access yet")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.lmMuted)
                            .padding(.top, 40)
                    }

                    ForEach(accessService.grants) { grant in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(grant.studentName)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Color.lmNavy)
                                Text("\(grant.aridNo ?? "") · \(grant.courseName ?? "")")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Color.lmMuted)
                            }

                            Spacer()

                            Button {
                                grantToRevoke = grant
                                showRevokeAlert = true
                            } label: {
                                Text("Revoke Access")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(Color.lmRed)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(Color.lmRed.opacity(0.12))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                        }
                        .cardStyle()
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
            }
        }
        .background(Color.lmBackground)
        .toolbar(.hidden, for: .navigationBar)
        .task {
            await accessService.loadTeacher(teacherId: auth.userId)
        }
        .alert("Revoke Access?", isPresented: $showRevokeAlert) {
            Button("Revoke", role: .destructive) {
                if let grant = grantToRevoke {
                    Task { await accessService.revoke(grant, teacherId: auth.userId) }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the student’s editable copies, including any work awaiting review. Resolve pending requests first.")
        }
    }
}

#Preview {
    NavigationStack {
        AllowedStudentsView()
    }
    .withPreviewServices()
}
