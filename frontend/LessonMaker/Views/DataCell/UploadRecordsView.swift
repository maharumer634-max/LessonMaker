//
//  UploadRecordsView.swift
//  LessonMaker
//
//  Layer 3: UI – Data Cell Portal: choose Excel files for courses, students and teachers.
//

import SwiftUI

struct UploadRecordsView: View {
    var onLogout: () -> Void = {}

    @EnvironmentObject var recordService: RecordService

    @State private var sessionTitle = ""

    // the 3 files as read from Excel (no key = no file chosen yet)
    @State private var sheets: [SheetKind: ParsedSheet] = [:]
    // error lines per file (filled when the button is pressed)
    @State private var errors: [SheetKind: [String]] = [:]

    @State private var pickingFor: SheetKind? = nil   // which card was tapped
    @State private var showPicker = false
    @State private var showWrongFile = false
    @State private var showDone = false
    @State private var isSending = false

    @State private var statusMessage: String? = nil   // message from the server / network
    @State private var statusIsError = false

    // the button works when the title is written and ALL 3 files are chosen
    // (all 3 are needed because the checks compare ids between the files)
    var canSubmit: Bool {
        let titleOk = sessionTitle.trimmingCharacters(in: .whitespaces) != ""
        return titleOk && sheets.count == SheetKind.allCases.count
    }

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(
                title: "Upload Records",
                subtitle: "Data Cell Management System",
                rightIcon: "rectangle.portrait.and.arrow.right",
                rightColor: Color.lmRed,
                onRightTap: onLogout
            )

            ScrollView {
                VStack(spacing: 16) {
                    AppTextField(title: "Session Title", placeholder: "e.g. Fall 2026", text: $sessionTitle)

                    ForEach(SheetKind.allCases, id: \.self) { kind in
                        UploadCard(
                            kind: kind,
                            sheet: sheets[kind],
                            errors: errors[kind],
                            onPick: { pickFile(for: kind) },
                            onClear: { clear(kind) }
                        )
                    }

                    // once all 3 files are read, show what will be sent
                    if sheets.count == SheetKind.allCases.count {
                        BundlePreview(bundle: SheetReader.buildBundle(title: "", sheets: sheets))
                    }

                    if let message = statusMessage {
                        Text(message)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(statusIsError ? Color.lmRed : Color.lmGreen)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
            }

            BottomButton(
                title: isSending ? "Uploading..." : "Process & Commit Records",
                isEnabled: canSubmit && isSending == false,
                action: submit
            )
        }
        .background(Color.lmBackground)
        // the Files screen where the Excel sheet is chosen
        .sheet(isPresented: $showPicker) {
            ExcelPicker(
                onPick: { url in
                    showPicker = false
                    fileChosen(url)
                },
                onCancel: {
                    showPicker = false
                }
            )
            .ignoresSafeArea()
        }
        .alert("Not an Excel file", isPresented: $showWrongFile) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Please choose an Excel sheet (.xlsx).")
        }
        .alert("Records Submitted", isPresented: $showDone) {
            Button("OK") {
                sheets = [:]
                errors = [:]
                sessionTitle = ""
                statusMessage = nil
            }
        } message: {
            Text(statusMessage ?? "Records were uploaded.")
        }
    }

    // ---------------------------------------------------------------
    // A file was chosen: it is only READ here. Checking happens in submit().
    // ---------------------------------------------------------------
    func fileChosen(_ url: URL) {
        if ExcelTypes.isExcel(url) == false {
            showWrongFile = true
            return
        }
        guard let kind = pickingFor else { return }

        Task {
            // heavy work (unzip + read) runs OFF the main thread
            let parsed = await Task.detached { ExcelReader.readSheet(url: url) }.value

            sheets[kind] = parsed        // an empty sheet is also stored; CHECK 1 will explain it
            errors[kind] = nil           // clear old errors of this card
            statusMessage = nil          // clear old server message
        }
    }

    func pickFile(for kind: SheetKind) {
        pickingFor = kind
        showPicker = true
    }

    func clear(_ kind: SheetKind) {
        sheets[kind] = nil
        errors[kind] = nil
        statusMessage = nil
    }

    // ---------------------------------------------------------------
    // Runs BOTH checks, and only if everything is fine sends the data.
    // ---------------------------------------------------------------
    func submit() {
        errors = [:]
        statusMessage = nil

        // CHECK 1: every file has the required headers and at least one data row
        var formatErrors: [SheetKind: [String]] = [:]
        for kind in SheetKind.allCases {
            if let sheet = sheets[kind] {
                let problems = SheetValidator.checkFormat(kind: kind, sheet: sheet)
                if problems.isEmpty == false { formatErrors[kind] = problems }
            }
        }
        if formatErrors.isEmpty == false {
            errors = formatErrors        // red boxes appear on the cards
            return
        }

        // CHECK 2: ids, emails, passwords, teacher-teaches-course
        let refErrors = SheetValidator.checkReferences(sheets: sheets)
        if refErrors.isEmpty == false {
            errors = refErrors
            return
        }

        // all good: build the JSON bundle and upload
        let bundle = SheetReader.buildBundle(
            title: sessionTitle.trimmingCharacters(in: .whitespaces),
            sheets: sheets
        )

        isSending = true
        Task {
            let result = await recordService.uploadRecords(bundle: bundle)
            isSending = false
            statusMessage = result.message
            statusIsError = (result.success == false)

            if result.success {
                showDone = true
            }
        }
    }
}

// Box for ONE Excel file: shows the empty / error / selected state
struct UploadCard: View {
    var kind: SheetKind
    var sheet: ParsedSheet?          // nil = nothing chosen
    var errors: [String]?
    var onPick: () -> Void
    var onClear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(kind.cardTitle)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.lmNavy)

            if let sheet = sheet {
                if let errors = errors, errors.isEmpty == false {
                    errorBox(sheet: sheet, errors: errors)
                } else {
                    selectedBox(sheet: sheet)
                }
            } else {
                emptyBox
            }
        }
        .cardStyle(radius: 16)
    }

    // nothing chosen: dashed box, tap to choose a file
    var emptyBox: some View {
        Button(action: onPick) {
            HStack(spacing: 12) {
                Image(systemName: "doc.text")
                    .font(.system(size: 22))

                VStack(alignment: .leading, spacing: 2) {
                    Text("No \(kind.noun) file selected")
                        .font(.system(size: 13, weight: .semibold))
                    Text("Tap to upload \(kind.sampleFile)")
                        .font(.system(size: 11))
                    Text(columnsText)
                        .font(.system(size: 11))
                        .multilineTextAlignment(.leading)
                }
                Spacer()
            }
            .foregroundStyle(Color.lmMuted)
            .padding(14)
            .frame(maxWidth: .infinity)
            .background(Color.lmBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(Color.lmFieldBorder, style: StrokeStyle(lineWidth: 1, dash: [5]))
            )
        }
        .buttonStyle(.plain)
    }

    // "Columns: A, B, C  (optional: D)"
    var columnsText: String {
        var text = "Columns: " + kind.columns.joined(separator: ", ")
        if kind.optional.isEmpty == false {
            text += "  (optional: " + kind.optional.joined(separator: ", ") + ")"
        }
        return text
    }

    // file chosen and no errors: green box
    func selectedBox(sheet: ParsedSheet) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(Color.lmGreen)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(sheet.fileName)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                Text("\(sheet.rows.count) rows read")
                    .font(.system(size: 11))
            }
            .foregroundStyle(Color.lmGreen)

            Spacer()
            clearButton
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(Color.lmGreen.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    // file has problems: red box with one bullet per problem
    func errorBox(sheet: ParsedSheet, errors: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text((sheet.fileName.isEmpty ? "File" : sheet.fileName) + " – needs fixing")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color.lmRed)
                    .lineLimit(1)
                Spacer()
                clearButton
            }

            ForEach(errors, id: \.self) { line in
                Text("• " + line)
                    .font(.system(size: 11))
                    .foregroundStyle(Color.lmRed)
            }

            Button(action: onPick) {
                Text("Choose another file")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.lmNavy)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.lmRed.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    var clearButton: some View {
        Button(action: onClear) {
            Text("Clear")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.lmRed)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
    }
}

// Shows the courses / teachers / students that are about to be sent.
struct BundlePreview: View {
    var bundle: UploadBundle

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("Courses (\(bundle.courses.count))")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Color.lmNavy)
            ForEach(Array(bundle.courses.enumerated()), id: \.offset) { _, c in
                Text("\(c.courseCode) · \(c.courseName)")
                    .font(.system(size: 12))
            }

            Text("Teachers (\(bundle.teachers.count))")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Color.lmNavy)
                .padding(.top, 8)
            ForEach(Array(bundle.teachers.enumerated()), id: \.offset) { _, t in
                Text("\(t.teacherId) · \(t.teacherName)")
                    .font(.system(size: 12, weight: .semibold))
                Text("   • \(t.courseCode)")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.lmMuted)
            }

            Text("Students (\(bundle.students.count))")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Color.lmNavy)
                .padding(.top, 8)
            ForEach(Array(bundle.students.enumerated()), id: \.offset) { _, s in
                Text("\(s.studentId) · \(s.studentName)")
                    .font(.system(size: 12, weight: .semibold))
                // CGPA shows "-" when blank, so you can see it will be sent as null
                Text("   • \(s.courseCode)  →  \(s.teacherId)   (CGPA: \(s.cgpa ?? "-"))")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.lmMuted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white)
        .overlay(
            RoundedRectangle(cornerRadius: 12).stroke(Color.lmFieldBorder, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    UploadRecordsView()
        .withPreviewServices()
}
