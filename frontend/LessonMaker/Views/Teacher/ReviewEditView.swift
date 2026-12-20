import SwiftUI

struct ReviewEditView: View {
    let suggestion: EditSuggestion
    @EnvironmentObject private var auth: AuthService
    @EnvironmentObject private var requestService: RequestService
    @EnvironmentObject private var lessons: TeacherCourseLessonsService
    @Environment(\.dismiss) private var dismiss
    @State private var proposed: String?
    @State private var loadError: String?
    @State private var retry = 0
    @State private var busy = false
    @State private var rejecting = false
    @State private var reason = ""
    @State private var failure = ""

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "Review Edit",
                         subtitle: "\(suggestion.courseCode) · \(suggestion.lessonTitle)",
                         showBack: true)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(suggestion.studentName).font(.headline).foregroundStyle(Color.lmRed)
                    Text("Approval publishes this student’s version separately. The teacher’s original stays unchanged.")
                        .font(.footnote)
                    if let loadError {
                        Text(loadError)
                        Button("Try Again") { retry += 1 }
                    } else if let proposed {
                        if let text = LessonHTML.editorText(proposed) {
                            LessonPage(text: text).handlesYouTubeLinks()
                        } else {
                            Text(proposed).textSelection(.enabled)
                        }
                    } else {
                        ProgressView("Loading student copy...")
                    }
                }
                .padding(20)
            }
            VStack(spacing: 12) {
                if !failure.isEmpty {
                    Text(failure).font(.footnote).foregroundStyle(Color.lmRed)
                }
                if busy {
                    ProgressView("Saving decision...")
                } else if rejecting {
                    TextField("Reason for the student", text: $reason, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(1...3)
                    HStack(spacing: 12) {
                        Button("Cancel") { rejecting = false; failure = "" }
                        ActionButton(title: "Confirm rejection", kind: .red, height: 48) {
                            answer(approve: false)
                        }
                        .disabled(reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                } else if proposed != nil {
                    HStack(spacing: 12) {
                        ActionButton(title: "Reject", kind: .red, height: 48) {
                            failure = ""
                            rejecting = true
                        }
                        ActionButton(title: "Approve", kind: .blue, height: 48) { answer(approve: true) }
                    }
                }
            }
            .padding(20)
        }
        .background(Color.lmBackground)
        .toolbar(.hidden, for: .navigationBar)
        .task(id: retry) {
            loadError = nil
            do {
                let detail = try await lessons.details(lessonId: suggestion.lessonId)
                proposed = detail.lessonContent
            } catch { loadError = error.localizedDescription }
        }
    }

    private func answer(approve: Bool) {
        guard !busy, proposed != nil else { return }
        failure = ""
        busy = true
        Task { @MainActor in
            defer { busy = false }
            do {
                try await requestService.review(suggestion, teacherId: auth.userId,
                                                approve: approve, reason: reason)
                dismiss()
            } catch {
                failure = error.localizedDescription
            }
        }
    }
}

#Preview {
    NavigationStack {
        ReviewEditView(suggestion: EditSuggestion(
            id: 1, studentId: 12, studentName: "Muhammad Ali", aridNo: "23-ARID-1089",
            program: "BSCS", lessonId: 1, lessonTitle: "Introduction to Programming",
            courseCode: "CS-101", courseTitle: "Programming Fundamentals",
            newContent: "# Sample\nSome text", status: .pending))
    }
    .withPreviewServices()
}
