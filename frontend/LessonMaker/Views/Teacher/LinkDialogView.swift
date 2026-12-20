//
//  LinkDialogView.swift
//  LessonMaker
//
//  Teacher: add / edit a link (YouTube links get 2 optional time-stamp parts).
//

import SwiftUI

struct LinkDraft: Identifiable {
    let id = UUID()
    var text = ""
    var url = ""
    var lineId: UUID? = nil        // edit mode: which line has the link
    var original: String = ""      // edit mode: the old "[text](url)"
    var isEdit: Bool { !url.isEmpty }
}

struct LinkDialogView: View {
    let draft: LinkDraft
    var onSave: (_ text: String, _ url: String) -> Void
    var onRemove: () -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var text = ""
    @State private var url = ""
    @State private var start1 = ""
    @State private var end1 = ""
    @State private var start2 = ""
    @State private var end2 = ""

    @State private var urlError: String? = nil
    @State private var s1Err: String? = nil
    @State private var e1Err: String? = nil
    @State private var s2Err: String? = nil
    @State private var e2Err: String? = nil

    @State private var previewPlay: YouTubePlay? = nil
    @State private var loaded = false

    private var isYouTube: Bool { YouTubeLinkUtils.isYouTube(url) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(draft.isEdit ? "Edit link" : "Add link")
                        .font(.system(size: 18, weight: .bold))
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                }
                Divider()

                field("Link text", $text)

                field("Link / YouTube URL", $url, error: urlError, isURL: true)
                    .onChange(of: url) { _, _ in urlError = nil }

                if isYouTube {
                    timeRow("Part 1 time stamps (optional)", $start1, $end1, s1Err, e1Err)
                    timeRow("Part 2 time stamps (optional)", $start2, $end2, s2Err, e2Err)
                }

                HStack(spacing: 8) {
                    Button(isYouTube ? "Play preview" : "Open") { preview() }
                        .buttonStyle(.bordered)
                        .frame(maxWidth: .infinity)

                    if draft.isEdit {
                        Button("Remove", role: .destructive) {
                            onRemove()
                            dismiss()
                        }
                        .buttonStyle(.bordered)
                        .frame(maxWidth: .infinity)
                    }
                }

                Button(action: save) {
                    Text("Save")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(20)
        }
        .scrollDismissesKeyboard(.interactively)
        .presentationDetents([.large])
        .onAppear { loadDraft() }
        .sheet(item: $previewPlay) { p in
            YouTubeSegmentPlayer(videoId: p.videoId, parts: p.parts)
                .aspectRatio(16 / 9, contentMode: .fit)
                .frame(maxHeight: .infinity, alignment: .top)
                .background(Color.black)
                .presentationDetents([.medium])
        }
    }

    // MARK: - Load old values (edit mode)

    private func loadDraft() {
        if loaded { return }
        loaded = true

        text = draft.text
        url = draft.url

        let t1 = YouTubeLinkUtils.readTimes(draft.url)
        let t2 = YouTubeLinkUtils.readTimes2(draft.url)
        start1 = YouTubeLinkUtils.formatTime(t1.0)
        end1 = YouTubeLinkUtils.formatTime(t1.1)
        start2 = YouTubeLinkUtils.formatTime(t2.0)
        end2 = YouTubeLinkUtils.formatTime(t2.1)
    }

    // MARK: - Save (same rules as the Android dialog)

    private func save() {
        let raw = url.trimmingCharacters(in: .whitespaces)
        urlError = raw.isEmpty ? "Please enter link" : nil
        s1Err = nil
        e1Err = nil
        s2Err = nil
        e2Err = nil

        var a: Int? = nil
        var b: Int? = nil
        var c: Int? = nil
        var d: Int? = nil

        if isYouTube {
            a = YouTubeLinkUtils.parseTime(start1)
            b = YouTubeLinkUtils.parseTime(end1)
            c = YouTubeLinkUtils.parseTime(start2)
            d = YouTubeLinkUtils.parseTime(end2)

            let fmt = "Use 2:00 or 1:02:30"
            if !isBlank(start1) && a == nil { s1Err = fmt }
            if !isBlank(end1) && b == nil { e1Err = fmt }
            if !isBlank(start2) && c == nil { s2Err = fmt }
            if !isBlank(end2) && d == nil { e2Err = fmt }

            let formatOk = s1Err == nil && e1Err == nil && s2Err == nil && e2Err == nil
            if formatOk {
                let part1Empty = (a == nil && b == nil)
                let part2Empty = (c == nil && d == nil)

                if part1Empty && !part2Empty {
                    // only part 2 filled -> it becomes part 1
                    a = c
                    b = d
                    c = nil
                    d = nil
                } else if !part2Empty {
                    if b == nil {
                        e1Err = "Set end of part 1"
                    } else if c == nil {
                        s2Err = "Set start of part 2"
                    } else if let c = c, let b = b, c < b {
                        s2Err = "Start after part 1 ends"
                    }
                }

                if let a = a, let b = b, b <= a { e1Err = "End must be after start" }
                if let c = c, let d = d, d <= c { e2Err = "End must be after start" }
            }
        }

        let hasError = urlError != nil || s1Err != nil || e1Err != nil || s2Err != nil || e2Err != nil
        if hasError { return }

        let finalUrl = isYouTube ? YouTubeLinkUtils.buildUrl(raw, a, b, c, d) : raw
        onSave(text.isEmpty ? finalUrl : text, finalUrl)
        dismiss()
    }

    // Plays the parts exactly like the student will see them (part 1, then part 2)
    private func preview() {
        let raw = url.trimmingCharacters(in: .whitespaces)
        if raw.isEmpty {
            urlError = "Please enter link"
            return
        }

        guard let id = YouTubeLinkUtils.videoId(raw) else {
            // not a YouTube link -> open normally
            let full = raw.contains("://") ? raw : "https://" + raw
            if let u = URL(string: full) { UIApplication.shared.open(u) }
            return
        }

        let part1 = YouTubeLinkUtils.Segment(start: YouTubeLinkUtils.parseTime(start1),
                                             end: YouTubeLinkUtils.parseTime(end1))
        let part2 = YouTubeLinkUtils.Segment(start: YouTubeLinkUtils.parseTime(start2),
                                             end: YouTubeLinkUtils.parseTime(end2))
        let parts = [part1, part2].filter { !$0.isEmpty }

        previewPlay = YouTubePlay(videoId: id, parts: parts)
    }

    // MARK: - Small views (you can replace these with your own input component)

    private func isBlank(_ s: String) -> Bool {
        return s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func field(_ hint: String,
                       _ binding: Binding<String>,
                       error: String? = nil,
                       isURL: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            TextField(hint, text: binding)
                .keyboardType(isURL ? .URL : .default)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(error == nil ? Color.gray.opacity(0.3) : Color.lmRed)
                )

            if let error = error {
                Text(error)
                    .font(.system(size: 11))
                    .foregroundStyle(Color.lmRed)
            }
        }
    }

    private func timeRow(_ title: String,
                         _ start: Binding<String>,
                         _ end: Binding<String>,
                         _ startError: String?,
                         _ endError: String?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)

            HStack(alignment: .top, spacing: 8) {
                field("Start (2:00)", start, error: startError)
                field("End (3:00)", end, error: endError)
            }
        }
    }
}
