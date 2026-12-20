//
//  RecordService.swift
//  LessonMaker
//
//  Services: Data Cell. Sends the Excel files to the server.
//  API:  POST /api/upload-sessions   (multipart/form-data)
//        fields: title      files: courseFile, studentFile, teacherFile (all optional)
//

import Foundation

@MainActor
final class RecordService: ObservableObject {
    @Published var errorMessage: String? = nil

    private let api = ApiClient.shared

    /// Returns true when the server accepted the upload
    func saveSession(title: String, courseFile: URL?, studentFile: URL?, teacherFile: URL?) async -> Bool {
        var files: [UploadFile] = []

        if let url = courseFile, let file = readFile(url, field: "courseFile") {
            files.append(file)
        }
        if let url = studentFile, let file = readFile(url, field: "studentFile") {
            files.append(file)
        }
        if let url = teacherFile, let file = readFile(url, field: "teacherFile") {
            files.append(file)
        }

        do {
            try await api.upload("/api/upload-sessions", fields: ["title": title], files: files)
            return true
        } catch {
            errorMessage = ApiClient.message(for: error)
            return false
        }
    }

    // reads a file that the user picked
    private func readFile(_ url: URL, field: String) -> UploadFile? {
        let opened = url.startAccessingSecurityScopedResource()
        defer {
            if opened {
                url.stopAccessingSecurityScopedResource()
            }
        }

        guard let data = try? Data(contentsOf: url) else {
            return nil
        }
        return UploadFile(field: field, filename: url.lastPathComponent, data: data)
    }
}
