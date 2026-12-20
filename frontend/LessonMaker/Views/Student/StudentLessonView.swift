import SwiftUI

struct StudentLessonView: View {
    let lessonId: Int
    let courseCode: String
    let lessonTitle: String
    var studentName: String? = nil

    @EnvironmentObject private var lessonService: TeacherCourseLessonsService
    @State private var content: String?
    @State private var errorMessage: String?
    @State private var retry = 0

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(
                title: "Lesson Content",
                subtitle: "\(courseCode) • \(lessonTitle)",
                showBack: true
            )

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(lessonTitle)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Color.lmNavy)

                    LessonEditCredit(studentName: studentName)

                    if let errorMessage {
                        Text(errorMessage).foregroundStyle(Color.lmMuted)
                        Button("Try Again") { retry += 1 }
                    } else if let content {
                        if content.isEmpty {
                            Text("This lesson has no content yet.")
                        } else {
                            LessonPage(text: content)
                                .handlesYouTubeLinks()
                        }
                    } else {
                        ProgressView("Loading lesson...")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
            }
        }
        .background(Color.lmBackground)
        .toolbar(.hidden, for: .navigationBar)
        .task(id: "\(lessonId):\(retry)") {
            errorMessage = nil
            content = nil
            do {
                let detail = try await lessonService.details(lessonId: lessonId)
                guard !Task.isCancelled else { return }
                let html = detail.lessonContent
                content = LessonHTML.editorText(html) ?? plainText(html)
            } catch {
                if !Task.isCancelled { errorMessage = error.localizedDescription }
            }
        }
    }

    // Keep older lessons readable when their HTML differs from the editor's format.
    private func plainText(_ html: String) -> String {
        html.replacingOccurrences(of: #"(?i)<br\s*/?>|</(p|div|li|h[1-6])>"#,
                                  with: "\n", options: .regularExpression)
            .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&amp;", with: "&")
    }
}

#Preview {
    NavigationStack {
        StudentLessonView(lessonId: 1, courseCode: "CS101", lessonTitle: "Introduction to Programming")
    }
    .withPreviewServices()
}
