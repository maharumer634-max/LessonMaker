//
//  LoginUIView.swift
//  LessonMaker
//
//  Login screen (Teacher / Student) and the text fields it uses.
//

import SwiftUI
import Security

// The two kinds of users
enum UserRole: String, CaseIterable {
    case teacher = "Teacher"
    case student = "Student"

    // label above the first text field
    var identifierTitle: String {
        if self == .teacher {
            return "Institutional Email"
        } else {
            return "ARID No."
        }
    }

    // grey hint inside the first text field
    var identifierPlaceholder: String {
        if self == .teacher {
            return "Enter institutional email"
        } else {
            return "e.g. 20-ARID-0428"
        }
    }

    var keyboard: UIKeyboardType {
        if self == .teacher {
            return .emailAddress
        } else {
            return .default
        }
    }
}

struct LoginUIView: View {
    @EnvironmentObject private var auth: AuthService
    @State private var signedInRole: UserRole?
    @State private var showDataCell = false

    var body: some View {
        Group {
            if showDataCell {
                DataCellLoginView(onBack: { showDataCell = false })
            } else if signedInRole == .teacher {
                TeacherRootView(onLogout: logout)
            } else if signedInRole == .student {
                StudentRootView(onLogout: logout)
            } else {
                AccountLoginForm(
                    onLogin: { signedInRole = $0 },
                    onDataCell: { showDataCell = true }
                )
            }
        }
        .animation(.easeInOut(duration: 0.3), value: signedInRole)
        .animation(.easeInOut(duration: 0.3), value: showDataCell)
    }

    private func logout() {
        auth.logout()
        signedInRole = nil
    }
}

// A fresh form after logout restores only the credentials the user remembered.
private struct AccountLoginForm: View {
    let onLogin: (UserRole) -> Void
    let onDataCell: () -> Void

    @EnvironmentObject var auth: AuthService

    @AppStorage("login.lastRole") private var role: UserRole = .teacher
    @AppStorage("login.teacherEmail") private var teacherEmail = ""
    @AppStorage("login.studentID") private var studentID = ""
    @State private var rememberMe = false
    @State private var filledFromKeychain = false
    @State private var storageError = false
    @State private var saveFailed = false
    @State private var identifier = ""
    @State private var password = ""
    @State private var isPasswordVisible = false
    @State private var showError = false
    @State private var isLoading = false

    var body: some View {
        ZStack {
            Color.lmBackground.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {

                // logo and name
                HStack(spacing: 8) {
                    Image(systemName: "book")
                        .font(.system(size: 20))
                        .foregroundStyle(Color.lmBlue)
                    Text("Lesson Maker")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Color.lmNavy)
                }
                .padding(.top, 24)

                Text("Account Login")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(Color.lmNavy)
                    .padding(.top, 28)

                RoleSegmentedControl(selection: $role)
                    .padding(.top, 24)

                AppTextField(
                    title: role.identifierTitle,
                    placeholder: role.identifierPlaceholder,
                    text: Binding(get: { identifier }, set: { value in
                        if filledFromKeychain && value != identifier {
                            password = ""
                            filledFromKeychain = false
                        }
                        identifier = value
                    }),
                    keyboard: role.keyboard
                )
                .padding(.top, 24)

                AppPasswordField(
                    title: "Password",
                    placeholder: "Enter password",
                    text: $password,
                    isVisible: $isPasswordVisible
                )
                .padding(.top, 20)

                Toggle("Remember Me", isOn: Binding(
                    get: { rememberMe },
                    set: { enabled in
                        if enabled {
                            rememberMe = true
                        } else if LoginKeychain.remove(role) {
                            savedIdentifier = ""
                            rememberMe = false
                            if filledFromKeychain { password = "" }
                            filledFromKeychain = false
                            isPasswordVisible = false
                        } else {
                            storageError = true
                        }
                    }
                ))
                .font(.system(size: 14))
                .tint(Color.lmBlue)
                .padding(.top, 12)

                Button {
                    Task { await login() }
                } label: {
                    Text(isLoading ? "Please wait..." : "Login")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(Color.lmBlue)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(isLoading)
                .padding(.top, 24)

                Spacer()

                VStack(spacing: 12) {
                    Text("Are you from the administration?")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.lmMuted)

                    Button {
                        onDataCell()
                    } label: {
                        Text("Login via Data Cell Portal")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Color.lmNavy)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.lmFieldBorder, lineWidth: 1)
                            )
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.bottom, 16)
            }
            .padding(.horizontal, 24)
        }
        .disabled(isLoading)
        .onAppear { restoreLogin() }
        .onChange(of: role) { _, _ in restoreLogin() }
        .alert("Could not remove saved login", isPresented: $storageError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Please try turning off Remember Me again.")
        }
        .alert("Login successful", isPresented: $saveFailed) {
            Button("Continue") { onLogin(role) }
        } message: {
            Text("This device could not save your new login details.")
        }
        .alert("Login failed", isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(auth.loginError)
        }
    }

    private var savedIdentifier: String {
        get { role == .teacher ? teacherEmail : studentID }
        nonmutating set {
            if role == .teacher { teacherEmail = newValue }
            else { studentID = newValue }
        }
    }

    private func restoreLogin() {
        isPasswordVisible = false
        identifier = savedIdentifier
        rememberMe = !identifier.isEmpty
        password = rememberMe ? (LoginKeychain.password(for: role, identifier: identifier) ?? "") : ""
        filledFromKeychain = !password.isEmpty
    }

    // checks the login with the server (AuthService) and opens the next screen
    func login() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        let roleName = (role == .teacher) ? "teacher" : "student"

        let name = identifier.trimmingCharacters(in: .whitespaces)
        if await auth.login(role: roleName, email: name, password: password) {
            if rememberMe {
                guard LoginKeychain.save(password, identifier: name, role: role) else {
                    saveFailed = true
                    return
                }
                savedIdentifier = name
            }
            onLogin(role)
        } else {
            showError = true
        }
    }
}

// Teacher | Student switch
struct RoleSegmentedControl: View {
    @Binding var selection: UserRole

    var body: some View {
        HStack(spacing: 0) {
            ForEach(UserRole.allCases, id: \.self) { role in
                Button {
                    selection = role
                } label: {
                    Text(role.rawValue)
                        .font(.system(size: 15, weight: selection == role ? .semibold : .regular))
                        .foregroundStyle(selection == role ? Color.lmNavy : Color.lmMuted)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(selection == role ? Color.white : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
        }
        .padding(4)
        .background(Color.lmTrack)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

// Text field with a title above it
struct AppTextField: View {
    var title: String
    var placeholder: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.lmNavy)

            TextField(placeholder, text: $text)
                .keyboardType(keyboard)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(.horizontal, 16)
                .frame(height: 52)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.lmFieldBorder, lineWidth: 1)
                )
        }
    }
}

// Password field with an eye button to show / hide the password
struct AppPasswordField: View {
    var title: String
    var placeholder: String
    @Binding var text: String
    @Binding var isVisible: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.lmNavy)

            HStack(spacing: 8) {
                if isVisible {
                    TextField(placeholder, text: $text)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } else {
                    SecureField(placeholder, text: $text)
                }

                Button {
                    isVisible.toggle()
                } label: {
                    Image(systemName: isVisible ? "eye" : "eye.slash")
                        .foregroundStyle(Color.lmMuted)
                }
            }
            .padding(.horizontal, 16)
            .frame(height: 52)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.lmFieldBorder, lineWidth: 1)
            )
        }
    }
}

// Keep one password per role, paired with its original identifier.
private enum LoginKeychain {
    private struct Entry: Codable {
        let identifier: String
        let password: String
    }

    private static func query(_ role: UserRole) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "LessonMaker.RememberLogin",
            kSecAttrAccount as String: role.rawValue
        ]
    }

    static func password(for role: UserRole, identifier: String) -> String? {
        var request = query(role)
        request[kSecReturnData as String] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(request as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data,
              let entry = try? JSONDecoder().decode(Entry.self, from: data),
              entry.identifier == identifier else { return nil }
        return entry.password
    }

    static func save(_ password: String, identifier: String, role: UserRole) -> Bool {
        let entry = Entry(identifier: identifier, password: password)
        guard let data = try? JSONEncoder().encode(entry) else { return false }
        let key = query(role)
        let values: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        let status = SecItemUpdate(key as CFDictionary, values as CFDictionary)
        if status == errSecItemNotFound {
            let item = key.merging(values) { _, new in new }
            return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
        }
        return status == errSecSuccess
    }

    static func remove(_ role: UserRole) -> Bool {
        let status = SecItemDelete(query(role) as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }
}

#Preview {
    LoginUIView()
        .withPreviewServices()
}
