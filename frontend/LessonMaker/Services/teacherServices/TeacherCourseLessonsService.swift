import Foundation
import Combine

struct TeacherCourseLessonsResponse: Decodable {
    let status: String
    let message: String?
    let data: [TeacherCourseLesson]?
}

struct TeacherCourseLesson: Decodable, Identifiable {
    let lessonId: Int
    let lessonTitle: String?
    let studentName: String?
    let createdAt: String?

    var id: Int { lessonId }
}

@MainActor
final class TeacherCourseLessonsService: ObservableObject {
    @Published private(set) var lessons: [TeacherCourseLesson] = []
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage = ""

    // Only the latest search should update the screen.
    private var requestNumber = 0

    func load(teacherId: Int, courseId: Int, search: String = "") async {
        requestNumber += 1
        let currentRequest = requestNumber
        isLoading = true
        errorMessage = ""
        lessons = []
        defer {
            if currentRequest == requestNumber { isLoading = false }
        }

        var query = ["teacherId": String(teacherId), "courseId": String(courseId)]
        let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
        if !term.isEmpty {
            query["search"] = term
        }

        do {
            let response: TeacherCourseLessonsResponse = try await NetworkLayer.shared.get(
                "Student/getStudentCoursesLesson",
                query: query
            )
            guard currentRequest == requestNumber, !Task.isCancelled else { return }

            if response.status == "1" {
                lessons = response.data ?? []
            } else if response.status != "0" || response.data?.isEmpty != true {
                errorMessage = response.message ?? "Unable to load lessons."
            }
        } catch {
            guard currentRequest == requestNumber, !Task.isCancelled else { return }
            errorMessage = error.localizedDescription
        }
    }
}

private struct LessonWriteBody: Encodable {
    let title: String
    let content: String
}

struct LessonDetails: Decodable {
    let lessonId: Int
    let lessonTitle: String?
    let lessonContent: String
}

private struct DetailResponse: Decodable {
    let status: String
    let message: String?
    let data: LessonDetails?
}

private struct LessonWriteResponse: Decodable {
    let status: String
    let message: String?
}

extension TeacherCourseLessonsService {
    func details(lessonId: Int) async throws -> LessonDetails {
        guard lessonId > 0 else { throw NetworkError.server("Invalid lesson ID.") }
        let result: DetailResponse = try await NetworkLayer.shared.get(
            "Student/getLessonContent", query: ["lessonId": String(lessonId)]
        )
        guard result.status == "1", let data = result.data, data.lessonId == lessonId else {
            throw NetworkError.server(result.message ?? "Could not load this lesson.")
        }
        return data
    }

    func saveLesson(teacherId: Int, courseId: Int, lessonId: Int?, title: String, html: String) async throws {
        let path: String
        if let lessonId {
            guard lessonId > 0 else { throw NetworkError.server("Invalid lesson ID.") }
            path = "Teacher/editLesson?lessonId=\(lessonId)"
        } else {
            guard teacherId > 0, courseId > 0 else {
                throw NetworkError.server("Please sign in again and select a valid course.")
            }
            path = "Teacher/addLesson?teacherId=\(teacherId)&courseId=\(courseId)"
        }
        try await post(path, body: LessonWriteBody(title: title, content: html))
    }

    func deleteLesson(lessonId: Int) async throws {
        guard lessonId > 0 else { throw NetworkError.server("Invalid lesson ID.") }
        try await post("Teacher/deleteLesson?lessonId=\(lessonId)", body: [String: String]())
    }

    private func post<Body: Encodable>(_ path: String, body: Body) async throws {
        let result: LessonWriteResponse = try await NetworkLayer.shared.send(path, method: "POST", body: body)
        guard result.status == "1" else {
            throw NetworkError.server(result.message ?? "Could not complete the request.")
        }
    }
}

// Convert the editor's Markdown into the HTML used by the lesson helpers.
enum LessonHTML {
    static func render(_ text: String) -> String {
        var result = [String]()
        var inList = false
        for line in text.components(separatedBy: "\n") {
            if line.hasPrefix("- ") {
                if !inList { result.append("<ul>") }
                inList = true
                result.append("<li>\(inline(String(line.dropFirst(2))))</li>")
                continue
            }
            if inList {
                result.append("</ul>")
                inList = false
            }
            let saved = "![photo](/api/Teacher/lessonImage?lessonImageId="
            if line.hasPrefix(saved), line.hasSuffix(")"),
               let id = Int(line.dropFirst(saved.count).dropLast()), id > 0 {
                result.append("<img src=\"/api/Teacher/lessonImage?lessonImageId=\(id)\" alt=\"photo\">")
                continue
            }
            let prefix = "![photo](data:image/jpeg;base64,"
            if line.hasPrefix(prefix), line.hasSuffix(")") {
                let encoded = String(line.dropFirst(prefix.count).dropLast())
                if Data(base64Encoded: encoded) != nil {
                    result.append("<img src=\"data:image/jpeg;base64,\(encoded)\" alt=\"photo\">")
                    continue
                }
            }
            let level = line.prefix { $0 == "#" }.count
            if (1...3).contains(level), line.dropFirst(level).first == " " {
                let heading = inline(String(line.dropFirst(level + 1)))
                result.append("<h\(level)>\(heading)</h\(level)>")
            } else {
                result.append(line.isEmpty ? "<br>" : "<p>\(inline(line))</p>")
            }
        }
        if inList { result.append("</ul>") }
        return result.joined(separator: "\n")
    }

    private static func escape(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    private static func inline(_ text: String) -> String {
        let pattern = #"\[([^\]]*)\]\((https?://[^\s)]+)\)|\*\*([^*]+)\*\*|\*([^*]+)\*"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
            return escape(text)
        }
        let source = text as NSString
        var html = ""
        var start = 0
        for match in regex.matches(in: text, range: NSRange(location: 0, length: source.length)) {
            html += escape(source.substring(with: NSRange(location: start, length: match.range.location - start)))
            func value(_ i: Int) -> String { escape(source.substring(with: match.range(at: i))) }
            if match.range(at: 1).location != NSNotFound {
                html += "<a href=\"\(value(2))\">\(value(1))</a>"
            } else if match.range(at: 3).location != NSNotFound {
                html += "<strong>\(value(3))</strong>"
            } else {
                html += "<em>\(value(4))</em>"
            }
            start = NSMaxRange(match.range)
        }
        return html + escape(source.substring(from: start))
    }
}

extension LessonHTML {
    // Only convert HTML that the editor can reproduce without losing formatting.
    static func editorText(_ html: String) -> String? {
        if html.isEmpty { return "" }
        if !html.contains("<") && !html.contains("&") { return html }
        let normalized = html.replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: #"<h([123]) id="[^"]*">"#, with: "<h$1>", options: .regularExpression)
        var text = normalized
        let rules = [
            (#"<img src="(/api/Teacher/lessonImage\?lessonImageId=\d+)" alt="photo">"#, "![photo]($1)"),
            (#"<a href="([^"]+)">([^<]*)</a>"#, "[$2]($1)"),
            ("<strong>(.*?)</strong>", "**$1**"),
            ("<em>(.*?)</em>", "*$1*"),
            ("<h1>(.*?)</h1>", "# $1"),
            ("<h2>(.*?)</h2>", "## $1"),
            ("<h3>(.*?)</h3>", "### $1"),
            ("<ul>\n", ""), ("\n</ul>", ""),
            ("<li>(.*?)</li>", "- $1"),
            ("<p>(.*?)</p>", "$1"), ("<br>", "")
        ]
        for (pattern, replacement) in rules {
            text = text.replacingOccurrences(of: pattern, with: replacement, options: .regularExpression)
        }
        text = text.replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&amp;", with: "&")
        return render(text) == normalized ? text : nil
    }
}
