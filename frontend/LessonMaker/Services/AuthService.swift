//
//  AuthService.swift
//  LessonMaker
//
//  Services: login and logout. It talks to AuthFlowController of the .NET backend:
//      POST /api/auth/login?email=..&password=..&role=Student      (teacher and student)
//      POST /api/auth/datacell-login?email=..&password=..           (data cell)
//

import Foundation

// What the backend answers (status "1" = login correct, "0" = wrong)
private struct LoginAnswer: Decodable {
    var status: String
    var message: String
    var type: String?
    var data: LoginData?
}

private struct LoginData: Decodable {
    var id: Int
    var aridNo: String?          // only students have it
    var name: String?
    var email: String?
}

@MainActor
final class AuthService: ObservableObject {
    @Published var currentUser: AppUser? = nil
    @Published var loginError = ""       // the text shown on the login screen when the login fails
    @Published var dataCellloginError = ""

    private let api = ApiClient.shared

    // the id of the logged in person (0 if nobody is logged in)
    var userId: Int {
        return currentUser?.id ?? 0
    }

    /// role is "teacher", "student" or "admin" (data cell). Returns true when the login is correct.
    
    func login(role: String, email: String, password: String) async -> Bool {

        loginError = ""

        let typedText = email.trimmingCharacters(in: .whitespaces)

        do {
            let backendRole = (role.lowercased() == "student") ? "Student" : "Teacher"

            let answer: LoginAnswer = try await NetworkLayer.shared.get(
                "AuthFlow/Login",
                query: [
                    "email": typedText,
                    "password": password,
                    "role": backendRole
                ]
            )

            guard answer.status == "1", let data = answer.data else {
                loginError = answer.message
                return false
            }

            currentUser = AppUser(
                id: data.id,
                role: role,
                identifier: data.aridNo ?? (data.email ?? typedText),
                name: data.name ?? "",
                designation: "",
                email: data.email ?? typedText,
                department: "",
                program: "",
                semester: 0
            )

            return true

        } catch {
            loginError = error.localizedDescription
            return false
        }
    }
    
  
    func dataCellLogin(email: String, password: String) async -> Bool {
        dataCellloginError = ""

        let typedText = email.trimmingCharacters(in: .whitespaces)

        do {
            let answer: LoginAnswer = try await NetworkLayer.shared.get(
                "AuthFlow/dataCellLogin",
                query: [
                    "email": typedText,
                    "password": password
                ]
            )

            if answer.status == "1" {
                return true
            } else {
                dataCellloginError = answer.message
                return false
            }

        } catch {
            dataCellloginError = error.localizedDescription
            return false
        }
    }


    
    


    func logout() {
        currentUser = nil
        api.token = ""
    }
}
