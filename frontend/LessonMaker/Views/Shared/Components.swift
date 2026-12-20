//
//  Components.swift
//  LessonMaker
//
//  Small views that are used on many screens.
//

import SwiftUI

// White box with a light border. Used for all cards.
extension View {
    func cardStyle(radius: CGFloat = 14) -> some View {
        self
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: radius))
            .overlay(
                RoundedRectangle(cornerRadius: radius)
                    .stroke(Color.lmFieldBorder, lineWidth: 1)
            )
    }
}

// Top bar of a screen: title, subtitle, optional back arrow, optional icon on the right
struct ScreenHeader: View {
    var title: String
    var subtitle: String = ""
    var showBack: Bool = false
    var rightIcon: String = ""
    var rightColor: Color = Color.lmNavy
    var onRightTap: () -> Void = {}

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 12) {
                    if showBack {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "arrow.left")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Color.lmNavy)
                                .frame(width: 36, height: 36)
                                .background(Color.lmBackground)
                                .clipShape(Circle())
                        }
                    }

                    Text(title)
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(Color.lmNavy)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Spacer()

                    if rightIcon != "" {
                        Button(action: onRightTap) {
                            Image(systemName: rightIcon)
                                .font(.system(size: 20))
                                .foregroundStyle(rightColor)
                                .frame(width: 40, height: 40)
                        }
                    }
                }

                if subtitle != "" {
                    Text(subtitle)
                        .font(.system(size: 14))
                        .foregroundStyle(Color.lmMuted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 14)
            .background(Color.white)

            Divider()
        }
    }
}

// Big blue button at the bottom of a screen
struct BottomButton: View {
    var title: String
    var icon: String = ""
    var isEnabled: Bool = true
    var action: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Divider()

            Button(action: action) {
                HStack(spacing: 8) {
                    if icon != "" {
                        Image(systemName: icon)
                    }
                    Text(title)
                }
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(isEnabled ? Color.lmBlue : Color.lmBlue.opacity(0.4))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(isEnabled == false)
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 16)
        }
        .background(Color.white)
    }
}

// Search box
struct SearchBox: View {
    var placeholder: String
    @Binding var text: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Color.lmMuted)

            TextField(placeholder, text: $text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
        .padding(.horizontal, 14)
        .frame(height: 48)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.lmFieldBorder, lineWidth: 1)
        )
    }
}

// Small blue "CS-101" label
struct CodeBadge: View {
    var code: String

    var body: some View {
        Text(code)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Color.lmBlue)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.lmBlue.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

// Round circle with the initials of a person
struct InitialsCircle: View {
    var initials: String
    var size: CGFloat = 40

    var body: some View {
        Text(initials)
            .font(.system(size: size * 0.32, weight: .semibold))
            .foregroundStyle(Color.lmBlue)
            .frame(width: size, height: size)
            .background(Color.lmBlue.opacity(0.12))
            .clipShape(Circle())
    }
}

// Small red circle with a number
struct CountBadge: View {
    var count: Int

    var body: some View {
        Text("\(count)")
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(.white)
            .frame(minWidth: 18, minHeight: 18)
            .background(Color.lmRed)
            .clipShape(Capsule())
    }
}

// Three looks for ActionButton
enum ButtonKind {
    case blue      // filled blue
    case red       // light red
    case outline   // white with border
}

// Normal button used for Accept, Reject, Review, Later, Approve ...
struct ActionButton: View {
    var title: String
    var kind: ButtonKind = .blue
    var height: CGFloat = 40
    var action: () -> Void

    var textColor: Color {
        if kind == .blue {
            return Color.white
        } else if kind == .red {
            return Color.lmRed
        } else {
            return Color.lmNavy
        }
    }

    var backgroundColor: Color {
        if kind == .blue {
            return Color.lmBlue
        } else if kind == .red {
            return Color.lmRed.opacity(0.12)
        } else {
            return Color.white
        }
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(textColor)
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .background(backgroundColor)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(kind == .outline ? Color.lmFieldBorder : Color.clear, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

// Small button with an icon, like "Delete" or "Edit"
struct PillButton: View {
    var title: String
    var icon: String
    var color: Color
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 12))
                Text(title)
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(color.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }
}

// Card that shows one course. Used on many screens.
struct CourseCard: View {
    var course: Course
    var showInstructor: Bool = false  // shows "Instructor: ..."
    var showViewNotes: Bool = false   // shows "View Notes >" on the right
    var buttonTitle: String = ""      // if not empty, a button is shown under the card text
    var buttonDone: Bool = false      // true = the button looks grey (already done)
    var onButtonTap: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                CodeBadge(code: course.code)
                Spacer()
                Text(course.department)
                    .font(.system(size: 12))
                    .foregroundStyle(Color.lmMuted)
            }

            Text(course.title)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color.lmNavy)
                .padding(.top, 14)

            if showInstructor {
                Text("Instructor: \(course.instructorName)")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.lmMuted)
                    .padding(.top, 8)
            }

            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "doc.text")
                    Text("\(course.notesCount) Lecture Notes")
                }
                .font(.system(size: 13))
                .foregroundStyle(Color.lmMuted)

                Spacer()

                if showViewNotes {
                    HStack(spacing: 4) {
                        Text("View Notes")
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.lmBlue)
                }
            }
            .padding(.top, 10)

            if buttonTitle != "" {
                Button(action: onButtonTap) {
                    HStack(spacing: 8) {
                        Image(systemName: buttonDone ? "checkmark" : "paperplane")
                        Text(buttonTitle)
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(buttonDone ? Color.lmMuted : Color.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(buttonDone ? Color.lmBackground : Color.lmBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(buttonDone ? Color.lmFieldBorder : Color.clear, lineWidth: 1)
                    )
                }
                .disabled(buttonDone)
                .padding(.top, 14)
            }
        }
        .cardStyle(radius: 16)
    }
}

// Card of a student's edit request (used in Requests and Notes Approvals)
struct EditSuggestionCard: View {
    var suggestion: EditSuggestion
    var showLater: Bool = false       // true = "Review" and "Later" buttons, false = one "Review Edit" button
    var onReview: () -> Void
    var onLater: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                InitialsCircle(initials: makeInitials(suggestion.studentName))

                VStack(alignment: .leading, spacing: 2) {
                    Text(suggestion.studentName)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.lmRed)
                    Text("\(suggestion.aridNo) · \(suggestion.program)")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.lmMuted)
                }
            }

            Text("Requested an edit in")
                .font(.system(size: 12))
                .foregroundStyle(Color.lmMuted)
                .padding(.top, 14)

            Text(suggestion.lessonTitle)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.lmNavy)
                .padding(.top, 2)

            HStack(spacing: 8) {
                CodeBadge(code: suggestion.courseCode)
                Text(suggestion.courseTitle)
                    .font(.system(size: 12))
                    .foregroundStyle(Color.lmMuted)
            }
            .padding(.top, 8)

            if showLater {
                HStack(spacing: 12) {
                    ActionButton(title: "Review", kind: .blue, action: onReview)
                    ActionButton(title: "Later", kind: .outline, action: onLater)
                }
                .padding(.top, 14)
            } else {
                ActionButton(title: "Review Edit", kind: .blue, height: 44, action: onReview)
                    .padding(.top, 14)
            }
        }
        .cardStyle(radius: 16)
    }
}

struct LessonEditCredit: View {
    let studentName: String?

    var body: some View {
        if let name = studentName?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty {
            Text("Edited by \(name)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.lmRed)
        }
    }
}
