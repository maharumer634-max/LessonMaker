//
//  LessonBodyView.swift
//  LessonMaker
//
//  Shows the text of a lesson nicely.
//  The text is read line by line:
//      "# text"   big heading        "## text"  medium heading     "### text" small heading
//      "- text"   list item         "![x](IMG:1)"  a picture
//      anything else is a normal paragraph. **bold**, *italic* and [text](link) work inside a line.
//

import SwiftUI

// "![photo](IMG:1)" -> "IMG:1"
func captionOf(_ line: String) -> String {
    let parts = line.components(separatedBy: "](")
    if parts.count < 2 {
        return "Image"
    }
    var caption = parts[1]
    if caption.hasSuffix(")") {
        caption = String(caption.dropLast())
    }
    return caption
}

// A picture. If the name is a saved picture ("IMG:1") the picture is loaded from the server.
// While it loads (or if there is none) a grey box with the name is shown.
struct NotePicture: View {
    var caption: String

    @EnvironmentObject var lessonService: LessonService
    @State private var imageData: Data? = nil

    var body: some View {
        picture
            .task(id: caption) {
                imageData = await lessonService.imageData(for: caption)
            }
    }

    @ViewBuilder
    var picture: some View {
        if let imageData = imageData, let uiImage = UIImage(data: imageData) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        } else {
            VStack(spacing: 8) {
                Image(systemName: "photo")
                    .font(.system(size: 18))
                Text(caption)
                    .font(.system(size: 11))
            }
            .foregroundStyle(Color.lmMuted)
            .frame(maxWidth: .infinity)
            .frame(height: 120)
            .background(Color.lmBackground)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.lmFieldBorder, lineWidth: 1)
            )
        }
    }
}

// ONE line of a lesson (heading, list item, picture or normal text)
struct LessonLine: View {
    var line: String

    // true inside the editor: links are blue and underlined but cannot be tapped,
    // so a tap on the line starts editing it
    var editing: Bool = false

    var body: some View {
        if line.hasPrefix("### ") {
            Text(String(line.dropFirst(4)))
                .font(.system(size: 16, weight: .bold))
        } else if line.hasPrefix("## ") {
            Text(String(line.dropFirst(3)))
                .font(.system(size: 18, weight: .bold))
        } else if line.hasPrefix("# ") {
            Text(String(line.dropFirst(2)))
                .font(.system(size: 22, weight: .bold))
        } else if line.hasPrefix("- ") {
            HStack(alignment: .top, spacing: 10) {
                Circle()
                    .fill(Color.lmBlue)
                    .frame(width: 5, height: 5)
                    .padding(.top, 6)
                styledText(String(line.dropFirst(2)))
                    .font(.system(size: 13))
            }
        } else if line.hasPrefix("![") {
            NotePicture(caption: captionOf(line))
        } else if line.trimmingCharacters(in: .whitespaces) == "" {
            EmptyView()
        } else {
            styledText(line)
                .font(.system(size: 13))
        }
    }

    // Text with **bold**, *italic* and links
    func styledText(_ text: String) -> Text {
        if var styled = try? AttributedString(markdown: text) {
            if editing {
                // show links in blue, but do not make them tappable
                for run in styled.runs {
                    if run.link != nil {
                        styled[run.range].foregroundColor = Color.lmBlue
                        styled[run.range].underlineStyle = .single
                        styled[run.range].link = nil
                    }
                }
            }
            return Text(styled)
        }
        return Text(text)
    }
}

// The whole lesson: table of contents + all lines
struct LessonPage: View {
    var text: String

    // the text split into lines
    var lines: [String] {
        return text.components(separatedBy: "\n")
    }

    // the lines that start with "# " or "## " (used for the table of contents)
    var headings: [String] {
        var result: [String] = []
        for line in lines {
            if line.hasPrefix("## ") {
                result.append(String(line.dropFirst(3)))
            } else if line.hasPrefix("# ") {
                result.append(String(line.dropFirst(2)))
            }
        }
        return result
    }

    var body: some View {
        VStack(spacing: 14) {
            if headings.count > 0 {
                tableOfContents
            }

            VStack(alignment: .leading, spacing: 10) {
                ForEach(0..<lines.count, id: \.self) { i in
                    LessonLine(line: lines[i])
                }
            }
            .foregroundStyle(Color.lmNavy)
            .cardStyle()
        }
    }

    var tableOfContents: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("TABLE OF CONTENTS")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.lmBlue)

            ForEach(0..<headings.count, id: \.self) { i in
                HStack(alignment: .top, spacing: 10) {
                    Text(String(format: "%02d", i + 1))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.lmBlue)
                    Text(headings[i])
                        .font(.system(size: 12))
                        .foregroundStyle(Color.lmNavy)
                }
            }
        }
        .cardStyle()
    }
}

#Preview {
    ScrollView {
        LessonPage(text: "# Sample heading\nSome text with **bold** and a [link](https://example.com).\n- first point\n- second point")
            .padding()
    }
    .withPreviewServices()
}
