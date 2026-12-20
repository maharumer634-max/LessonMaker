//
//  LessonService.swift
//  LessonMaker
//
//  Services: lecture notes (add, edit, delete) and the pictures inside them.
//  API:  GET    /api/courses/{id}/lessons
//        POST   /api/lessons
//        PUT    /api/lessons/{id}
//        DELETE /api/lessons/{id}
//        POST   /api/images        GET /api/images/{id}
//

import Foundation

private struct NewLessonBody: Encodable {
    var courseId: Int
    var title: String
    var content: String
}

private struct LessonChangeBody: Encodable {
    var title: String
    var content: String
}

private struct ImageBody: Encodable {
    var dataBase64: String       // the picture as text
}

private struct ImageAnswer: Decodable {
    var id: Int
}

@MainActor
final class LessonService: ObservableObject {
    @Published var lessons: [Lesson] = []                       // lessons of the course that is open now
    @Published var lessonsByCourse: [Int: [Lesson]] = [:]       // lessons of many courses (key = course id)
    @Published var errorMessage: String? = nil

    private let api = ApiClient.shared
    private var imageCache: [String: Data] = [:]                // pictures that were already loaded

    // MARK: - Read

    /// Fills the "lessons" list with the lessons of one course
    func load(courseId: Int) async {
        do {
            lessons = try await api.get("/api/courses/\(courseId)/lessons")
        } catch {
            errorMessage = ApiClient.message(for: error)
        }
    }

    /// Fills "lessonsByCourse" for several courses (used by the student's Edit Access screen)
    func loadMany(courseIds: [Int]) async {
        var result: [Int: [Lesson]] = [:]
        do {
            for id in courseIds {
                let list: [Lesson] = try await api.get("/api/courses/\(id)/lessons")
                result[id] = list
            }
            lessonsByCourse = result
        } catch {
            errorMessage = ApiClient.message(for: error)
        }
    }

    // MARK: - Teacher: add, edit, delete (they return true when it worked)

    func add(courseId: Int, title: String, content: String) async -> Bool {
        do {
            let body = NewLessonBody(courseId: courseId, title: title, content: content)
            try await api.postVoid("/api/lessons", body: body)
            await load(courseId: courseId)
            return true
        } catch {
            errorMessage = ApiClient.message(for: error)
            return false
        }
    }

    func update(_ lesson: Lesson, title: String, content: String) async -> Bool {
        do {
            let body = LessonChangeBody(title: title, content: content)
            try await api.put("/api/lessons/\(lesson.id)", body: body)
            await load(courseId: lesson.courseId)
            return true
        } catch {
            errorMessage = ApiClient.message(for: error)
            return false
        }
    }

    func delete(_ lesson: Lesson) async {
        do {
            try await api.delete("/api/lessons/\(lesson.id)")
            await load(courseId: lesson.courseId)
        } catch {
            errorMessage = ApiClient.message(for: error)
        }
    }

    // MARK: - Pictures

    /// Uploads a picture and returns its name, for example "IMG:3" (nil if it failed)
    func saveImage(_ imageData: Data) async -> String? {
        do {
            let body = ImageBody(dataBase64: imageData.base64EncodedString())
            let answer: ImageAnswer = try await api.post("/api/images", body: body)

            let name = "IMG:\(answer.id)"
            imageCache[name] = imageData
            return name
        } catch {
            errorMessage = ApiClient.message(for: error)
            return nil
        }
    }

    /// Loads the picture with this name (nil if there is none)
    func imageData(for name: String) async -> Data? {
        // New notes keep their photos locally until the teacher saves.
        let prefix = "data:image/jpeg;base64,"
        if name.hasPrefix(prefix) {
            return Data(base64Encoded: String(name.dropFirst(prefix.count)))
        }
        if let cached = imageCache[name] {
            return cached
        }

        let savedPrefix = "/api/Teacher/lessonImage?lessonImageId="
        if name.hasPrefix(savedPrefix), let id = Int(name.dropFirst(savedPrefix.count)) {
            let data = try? await NetworkLayer.shared.lessonImage(id: id)
            imageCache[name] = data
            return data
        }

        // only names like "IMG:3" are pictures of the server
        guard name.hasPrefix("IMG:"), let id = Int(name.dropFirst(4)) else {
            return nil
        }

        if let data = try? await api.getData("/api/images/\(id)") {
            imageCache[name] = data
            return data
        }
        return nil
    }
}
