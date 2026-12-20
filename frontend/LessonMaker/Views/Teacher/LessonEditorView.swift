//
//  LessonEditorView.swift
//  LessonMaker

import SwiftUI
import PhotosUI

// One line of the note
struct NoteLine: Identifiable {
    var id = UUID()
    var text: String

    // Keep the Markdown prefix for preview and HTML export, but hide it while typing.
    var headingPrefix: String {
        for prefix in ["### ", "## ", "# "] where text.hasPrefix(prefix) {
            return prefix
        }
        return ""
    }

    var displayText: String {
        String(text.dropFirst(headingPrefix.count))
    }

    mutating func toggleHeading(_ level: Int) {
        let prefix = String(repeating: "#", count: level) + " "
        let body = displayText
        text = headingPrefix == prefix ? body : prefix + body
    }

    // Return starts a normal paragraph. Pasted Markdown keeps its own headings.
    mutating func replaceText(_ input: String) -> [NoteLine] {
        let parts = input.split(omittingEmptySubsequences: false, whereSeparator: { $0.isNewline })
        let first = String(parts.first ?? "")
        let prefix = NoteLine(text: first).headingPrefix.isEmpty ? headingPrefix : ""
        text = prefix + first
        return parts.dropFirst().map { NoteLine(text: String($0)) }
    }
}

struct LessonEditorView: View {
    let teacherId: Int
    let courseId: Int
    let courseCode: String
    let courseName: String
    var lessonId: Int? = nil
    var editingStudentId: Int? = nil
    @EnvironmentObject private var access: AccessService
    @EnvironmentObject private var auth: AuthService
    var onSaved: () -> Void = {}

    @EnvironmentObject var courseLessons: TeacherCourseLessonsService
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var lines: [NoteLine] = [NoteLine(text: "")]
    @State private var didLoad = false
    @State private var loadError: String?
    @State private var retry = 0
    @State private var confirmDelete = false
    @State private var originalHTML = ""
    @State private var originalText = ""
    @State private var useSource = false
    @State private var source = ""
    @State private var showPreview = false
    @State private var isSaving = false
    @State private var errorMessage = ""
    @State private var showError = false

    // which line the cursor is in
    @State private var pendingFocus: UUID?
    @FocusState private var focusedLine: UUID?
    @State private var lastFocusedLine: UUID? = nil    // remembers the line, even when the keyboard closes

    @State private var pickedPhoto: PhotosPickerItem? = nil   // photo chosen from the library
    @State private var photoMessage = ""                      // shows a message if the photo cannot be read
    @State private var linkDraft: LinkDraft? = nil            // link dialog (add / edit)

    // markdown link: [text](url)
    private static let linkRegex = try! NSRegularExpression(pattern: #"\[([^\]]*)\]\(([^)\s]+)\)"#)

    // the whole note as one text (this is what is saved)
    var content: String {
        return lines.map { $0.text }.joined(separator: "\n")
    }

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(
                title: editingStudentId != nil ? "Suggest an Edit" : (lessonId == nil ? "New Lecture Note" : "Edit Lecture Note"),
                subtitle: "Course: \(courseCode) \(courseName)",
                showBack: true
            )

            if let loadError {
                Spacer()
                Text(loadError).padding()
                Button("Try Again") { self.loadError = nil; retry += 1 }
                Spacer()
            } else if lessonId != nil && !didLoad {
                Spacer()
                ProgressView("Loading lesson...")
                Spacer()
            } else {
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Lesson title").font(.subheadline.bold())
                        TextField("Enter lesson title", text: $title)
                            .textFieldStyle(.roundedBorder)
                            .disabled(editingStudentId != nil)
                    }
                    if lessonId != nil && editingStudentId == nil {
                        Button(role: .destructive) { confirmDelete = true } label: {
                            Image(systemName: "trash").frame(width: 40, height: 40)
                        }
                        .accessibilityLabel("Delete lesson")
                        .disabled(pickedPhoto != nil)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)

                if useSource {
                    Text("This lesson uses custom formatting. Edit its HTML below.")
                        .font(.footnote).padding(.horizontal)
                    TextEditor(text: $source)
                        .font(.system(.body, design: .monospaced))
                        .padding(.horizontal)
                } else {
                    noteEditor
                }

                BottomButton(
                    title: isSaving ? "Please wait..." : (editingStudentId != nil ? "Send for Review" : (lessonId == nil ? "Add Lesson" : "Update Lesson")),
                    isEnabled: !isSaving && pickedPhoto == nil,
                    action: save
                )
            }
        }
        .disabled(isSaving)
        .background(Color.white)
        .toolbar(.hidden, for: .navigationBar)
        .task(id: retry) { await loadLesson() }
        .alert("Delete this lesson?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) { deleteLesson() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently removes the lesson and discards unsaved changes.")
        }
        // remember the last line the cursor was in
        .onChange(of: focusedLine) { _, newLine in
            if newLine != nil {
                lastFocusedLine = newLine
            }
        }
        // when a photo is chosen, add it to the note
        .onChange(of: pickedPhoto) { _, newPhoto in
            loadPhoto(newPhoto)
        }
        // add / edit link dialog (with YouTube time stamps)
        .sheet(item: $linkDraft) { draft in
            LinkDialogView(
                draft: draft,
                onSave:   { text, url in applyLink(draft, text: text, url: url) },
                onRemove: { removeLink(draft) }
            )
        }
        .alert("Lesson error", isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
    }

    @ViewBuilder
    private var noteEditor: some View {
        toolbar

        if photoMessage != "" {
            Text(photoMessage)
                .font(.system(size: 12))
                .foregroundStyle(Color.lmRed)
                .padding(.horizontal, 24)
                .padding(.vertical, 6)
        }

        Divider()

        if showPreview {
            // how the students will see the note (YouTube links play in the in-app player)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(title)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Color.lmNavy)
                    LessonPage(text: content)
                        .handlesYouTubeLinks()
                }
                .padding(24)
            }
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    // every line of the note
                    ForEach(lines) { line in
                        if isImage(line.text) {
                            // a picture
                            imageRow(line)
                        } else {
                            let showStyle = focusedLine != line.id && !line.displayText.isEmpty
                            ZStack(alignment: .leading) {
                                TextField(
                                    line.headingPrefix.isEmpty ? "Write here..." : "Heading",
                                    text: lineBinding(line),
                                    axis: .vertical
                                )
                                .font(fontFor(line.text))
                                .focused($focusedLine, equals: line.id)
                                .onSubmit { startParagraph(after: line.id) }
                                .onAppear {
                                    guard pendingFocus == line.id else { return }
                                    pendingFocus = nil
                                    focusedLine = line.id
                                }
                                .opacity(showStyle ? 0 : 1)

                                if showStyle {
                                    LessonLine(line: line.text, editing: true)
                                        .allowsHitTesting(false)
                                }
                            }
                            .foregroundStyle(Color.lmNavy)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                            .onTapGesture { focusedLine = line.id }
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    // MARK: - Picture row

    // a picture line: the real picture and an X button
    func imageRow(_ line: NoteLine) -> some View {
        ZStack(alignment: .topTrailing) {
            NotePicture(caption: captionOf(line.text))

            Button {
                lines.removeAll { $0.id == line.id }
                // the note must always have at least one line
                if lines.count == 0 {
                    lines = [NoteLine(text: "")]
                }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(Color.lmRed, Color.white)
            }
            .padding(6)
        }
    }

    func isImage(_ text: String) -> Bool {
        return text.hasPrefix("![") && text.hasSuffix(")")
    }

    // A keyboard can send Return as a submit event or as a newline.
    private func startParagraph(after id: UUID) {
        guard pendingFocus == nil, lastFocusedLine == id || focusedLine == id,
              let index = lines.firstIndex(where: { $0.id == id }) else { return }
        let paragraph = NoteLine(text: "")
        insertLines([paragraph], after: index)
    }

    private func insertLines(_ added: [NoteLine], after index: Int) {
        guard let last = added.last else { return }
        lines.insert(contentsOf: added, at: index + 1)
        lastFocusedLine = last.id
        if !isImage(last.text) {
            pendingFocus = last.id
        }
    }

    func lineBinding(_ line: NoteLine) -> Binding<String> {
        Binding(
            get: { lines.first(where: { $0.id == line.id })?.displayText ?? "" },
            set: { value in
                guard let index = lines.firstIndex(where: { $0.id == line.id }) else { return }
                if value == lines[index].displayText + "\n" {
                    startParagraph(after: line.id)
                    return
                }
                let added = lines[index].replaceText(value)
                insertLines(added, after: index)
            }
        )
    }

    func applyHeading(_ level: Int) {
        var index = cursorIndex()
        if isImage(lines[index].text) {
            index += 1
            lines.insert(NoteLine(text: ""), at: index)
        }
        lines[index].toggleHeading(level)
        let id = lines[index].id
        lastFocusedLine = id
        showPreview = false
        DispatchQueue.main.async { focusedLine = id }
    }

    // headings are shown bigger while typing
    func fontFor(_ text: String) -> Font {
        if text.hasPrefix("### ") {
            return .system(size: 16, weight: .bold)
        } else if text.hasPrefix("## ") {
            return .system(size: 18, weight: .bold)
        } else if text.hasPrefix("# ") {
            return .system(size: 22, weight: .bold)
        }
        return .system(size: 13)
    }

    // MARK: - Toolbar

    var toolbar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                iconButton("bold") { addToLine("**bold text**") }
                iconButton("italic") { addToLine("*italic text*") }
                textButton("H1") { applyHeading(1) }
                textButton("H2") { applyHeading(2) }
                textButton("H3") { applyHeading(3) }

                PhotosPicker(selection: $pickedPhoto, matching: .images) {
                    Image(systemName: "photo")
                        .font(.system(size: 15))
                        .foregroundStyle(Color.lmNavy)
                        .frame(width: 38, height: 34)
                }

                iconButton("link") { openLinkDialog() }
                iconButton("list.bullet") { addNewLine("- list item") }
                iconButton(showPreview ? "pencil" : "eye") { showPreview.toggle() }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .background(Color.white)
    }

    func iconButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundStyle(Color.lmNavy)
                .frame(width: 38, height: 34)
        }
    }

    func textButton(_ text: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Color.lmNavy)
                .frame(width: 38, height: 34)
        }
    }

    // MARK: - Adding things to the note

    // The number of the line where the cursor is (the last line if no line was tapped yet)
    func cursorIndex() -> Int {
        if let id = focusedLine ?? lastFocusedLine {
            for i in 0..<lines.count {
                if lines[i].id == id {
                    return i
                }
            }
        }
        return lines.count - 1
    }

    // Adds symbols (like **bold text** or a link) to the SAME line where the cursor is
    func addToLine(_ symbols: String) {
        let i = cursorIndex()

        // a picture line cannot hold text, so the symbols go to a new line below it
        if isImage(lines[i].text) {
            lines.insert(NoteLine(text: symbols), at: i + 1)
            return
        }

        // put a space before the new part if the line already has text
        if lines[i].text != "" && lines[i].text.hasSuffix(" ") == false {
            lines[i].text += " "
        }
        lines[i].text += symbols
    }

    // Adds a new list item below the line where the cursor is
    func addNewLine(_ text: String) {
        let i = cursorIndex()

        if lines[i].text == "" {
            lines[i].text = text         // use the empty line
        } else {
            lines.insert(NoteLine(text: text), at: i + 1)
        }
    }

    // Adds a picture line below the line where the cursor is, and an empty line after it
    func addPicture(_ text: String) {
        let i = cursorIndex()

        if lines[i].text == "" {
            lines[i].text = text
            lines.insert(NoteLine(text: ""), at: i + 1)
        } else {
            lines.insert(NoteLine(text: text), at: i + 1)
            lines.insert(NoteLine(text: ""), at: i + 2)
        }
    }

    // Reads the chosen photo, saves it and adds it to the note
    func loadPhoto(_ photo: PhotosPickerItem?) {
        guard let photo = photo else { return }

        photoMessage = "Loading photo..."

        Task { @MainActor in
            do {
                if let imageData = try await photo.loadTransferable(type: Data.self) {
                    // make the picture smaller so the app stays fast
                    guard let jpeg = UIImage(data: imageData)?.jpegData(compressionQuality: 0.7) else {
                        photoMessage = "Could not convert this photo."
                        pickedPhoto = nil
                        return
                    }
                    addPicture("![photo](data:image/jpeg;base64,\(jpeg.base64EncodedString()))")
                    photoMessage = ""
                } else {
                    photoMessage = "Could not read this photo. Please try another one."
                }
            } catch {
                photoMessage = "Photo error: \(error.localizedDescription)"
            }

            pickedPhoto = nil
        }
    }

    // MARK: - Link dialog (add / edit / remove)

    // finds the first [text](url) in a line
    func findLink(in s: String) -> (full: String, text: String, url: String)? {
        let ns = s as NSString
        guard let m = Self.linkRegex.firstMatch(in: s, range: NSRange(location: 0, length: ns.length)) else {
            return nil
        }
        return (ns.substring(with: m.range), ns.substring(with: m.range(at: 1)), ns.substring(with: m.range(at: 2)))
    }

    // If the cursor line already has a link -> EDIT it, otherwise ADD a new one
    func openLinkDialog() {
        let i = cursorIndex()
        if isImage(lines[i].text) == false, let l = findLink(in: lines[i].text) {
            linkDraft = LinkDraft(text: l.text, url: l.url, lineId: lines[i].id, original: l.full)
        } else {
            linkDraft = LinkDraft()
        }
    }

    // Save pressed in the dialog
    func applyLink(_ draft: LinkDraft, text: String, url: String) {
        let markdown = "[\(text)](\(url))"

        if draft.isEdit,
           let id = draft.lineId,
           let i = lines.firstIndex(where: { $0.id == id }),
           let r = lines[i].text.range(of: draft.original) {
            lines[i].text.replaceSubrange(r, with: markdown)     // replace the old link
        } else {
            addToLine(markdown)                                  // new link on the cursor line
        }
    }

    // Remove pressed in the dialog: the link goes, only its text stays
    func removeLink(_ draft: LinkDraft) {
        guard let id = draft.lineId,
              let i = lines.firstIndex(where: { $0.id == id }),
              let r = lines[i].text.range(of: draft.original) else { return }
        lines[i].text.replaceSubrange(r, with: draft.text)
    }

    @MainActor
    private func loadLesson() async {
        guard let lessonId, !didLoad else { return }
        do {
            let detail = try await courseLessons.details(lessonId: lessonId)
            guard !Task.isCancelled else { return }
            title = detail.lessonTitle ?? ""
            originalHTML = detail.lessonContent
            if let text = LessonHTML.editorText(originalHTML) {
                originalText = text
                lines = text.components(separatedBy: "\n").map { NoteLine(text: $0) }
            } else {
                useSource = true
                source = originalHTML
            }
            didLoad = true
        } catch {
            if !Task.isCancelled { loadError = error.localizedDescription }
        }
    }

    private func deleteLesson() {
        guard editingStudentId == nil, let lessonId, didLoad, !isSaving else { return }
        isSaving = true
        Task { @MainActor in
            defer { isSaving = false }
            do {
                try await courseLessons.deleteLesson(lessonId: lessonId)
                onSaved()
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                showError = true
            }
        }
    }

    // MARK: - Save

    func save() {
        guard !isSaving, pickedPhoto == nil else { return }
        let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            errorMessage = "Please enter a lecture title before saving."
            showError = true
            return
        }

        guard lessonId == nil || didLoad else { return }
        let html: String
        if useSource {
            html = source
        } else if lessonId != nil && content == originalText {
            html = originalHTML
        } else {
            html = LessonHTML.render(content)
        }
        isSaving = true
        Task { @MainActor in
            defer { isSaving = false }
            do {
                if let studentId = editingStudentId {
                    guard let lessonId, studentId == auth.userId, auth.currentUser?.role == "student" else {
                        throw NetworkError.server("Please sign in as the student again.")
                    }
                    guard html != originalHTML else {
                        throw NetworkError.server("Make a change before sending your request.")
                    }
                    try await access.submit(teacherId: teacherId, courseId: courseId,
                                            studentId: studentId, copyId: lessonId, title: name, html: html)
                } else {
                    try await courseLessons.saveLesson(
                        teacherId: teacherId, courseId: courseId, lessonId: lessonId,
                        title: name, html: html
                    )
                }
                onSaved()
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                showError = true
            }
        }
    }
}

#Preview {
    NavigationStack {
        LessonEditorView(teacherId: 1, courseId: 1, courseCode: "CS101", courseName: "Programming")
    }
    .withPreviewServices()
}
