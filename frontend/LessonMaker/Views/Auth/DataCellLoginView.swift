//
//  DataCellLoginView.swift
//  LessonMaker
//
//  Data Cell Portal: login of the administration.
//

import SwiftUI

struct DataCellLoginView: View {
    @State private var showRecords = false
    var onBack: () -> Void = {}

    @EnvironmentObject var auth: AuthService

    @State private var email = ""
    @State private var password = ""
    @State private var isPasswordVisible = false
    @State private var showError = false
    @State private var showWrong = false

    var body: some View {
        Group {
            if showRecords {
                UploadRecordsView(onLogout: {
                    auth.logout()
                    onBack()
                })
            } else {
                loginForm
            }
        }
        .animation(.easeInOut(duration: 0.3), value: showRecords)
    }

    private var loginForm: some View {
        ZStack {
            Color.lmBackground.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {

                HStack(spacing: 10) {
                    Image(systemName: "graduationcap")
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Color.lmBlue)
                        .clipShape(RoundedRectangle(cornerRadius: 8))

                    Text("Lesson Maker")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Color.lmNavy)
                }
                .padding(.top, 24)

                Text("Data Cell Access")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(Color.lmNavy)
                    .padding(.top, 28)

                Text("Administrative portal for academic uploads and records.")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.lmMuted)
                    .padding(.top, 8)

                // blue info box
                HStack(spacing: 8) {
                    Image(systemName: "info.circle.fill")
                    Text("Authorized Data Cell staff only.")
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.lmBlue)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: 40)
                .background(Color.lmBlue.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .padding(.top, 20)

                AppTextField(
                    title: "Administrative Email",
                    placeholder: "datacell.admin@biit.edu.pk",
                    text: $email,
                    keyboard: .emailAddress
                )
                .padding(.top, 24)

                AppPasswordField(
                    title: "Password",
                    placeholder: "Enter password",
                    text: $password,
                    isVisible: $isPasswordVisible
                )
                .padding(.top, 20)

                Button {
                    Task {
                        await login()
                    }
                }
                 label: {
                    Text("Authenticate Portal")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(Color.lmBlue)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .padding(.top, 24)

                Spacer()

                Button(action: onBack) {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.left")
                        Text("Back to Login")
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color.lmNavy)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                }
                .padding(.bottom, 16)
            }
            .padding(.horizontal, 24)
        }
        .alert("Missing details", isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Please enter the administrative email and password.")
        }
        .alert("Login failed", isPresented: $showWrong) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(auth.dataCellloginError)
        }
    }

    func login() async {
        if email.isEmpty || password.isEmpty {
            showError = true
            return
        }

        if await auth.dataCellLogin(email: email, password: password) {
            password = ""
            showRecords = true
        } else {
            showWrong = true
        }
    }
}

#Preview {
    DataCellLoginView()
        .withPreviewServices()
}
