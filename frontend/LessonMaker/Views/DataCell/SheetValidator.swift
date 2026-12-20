//
//  SheetValidator.swift
//  LessonMaker
//
//  Created by MacBook Pro on 11/12/2026.
//

//
//  SheetValidator.swift
//  LessonMaker
//
//  CHECK 1 (per file) and CHECK 2 (across files) before anything is uploaded.
//

import Foundation

enum SheetValidator {

    // something@something.tld
    private static let emailPattern = "^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$"

    static func isValidEmail(_ email: String) -> Bool {
        return email.range(of: emailPattern, options: .regularExpression) != nil
    }

    // lowercase letters/digits only, so "Course_Code" == "course code".
    // Used ONLY to compare headers.
    static func norm(_ text: String) -> String {
        return text.lowercased().filter { $0.isLetter || $0.isNumber }
    }

    // -----------------------------------------------------------------
    // CHECK 1 (per sheet): required headers exist + at least one data row.
    // Empty array = OK.
    // -----------------------------------------------------------------
    static func checkFormat(kind: SheetKind, sheet: ParsedSheet) -> [String] {
        // nothing could be read (empty file or unsupported format like old .xls)
        if sheet.header.isEmpty {
            return ["File is empty or not supported. Please use a .xlsx file (old .xls is not supported)."]
        }

        var errors: [String] = []
        let have = sheet.header.map { norm($0) }

        // only REQUIRED columns are checked; optional ones (CGPA) may be missing
        let missing = kind.columns.filter { have.contains(norm($0)) == false }
        if missing.isEmpty == false {
            errors.append("Missing column(s): " + missing.joined(separator: ", "))
            errors.append("Expected: " + kind.columns.joined(separator: ", "))
            let found = sheet.header.filter { $0.trimmingCharacters(in: .whitespaces) != "" }
            errors.append("Found: " + found.joined(separator: ", "))
        }

        if sheet.rows.isEmpty {
            errors.append("No data rows below the header.")
        }
        return errors
    }

    // -----------------------------------------------------------------
    // CHECK 2 (across sheets): ids, emails, passwords are consistent.
    // Run only after CHECK 1 passed for ALL sheets.
    // Returns [] per kind = fine (kinds without errors are not in the dictionary).
    // -----------------------------------------------------------------
    static func checkReferences(sheets: [SheetKind: ParsedSheet]) -> [SheetKind: [String]] {
        let empty = ParsedSheet(fileName: "", header: [], rows: [])
        let courses  = SheetReader.toRows(kind: .course,  sheet: sheets[.course]  ?? empty)
        let teachers = SheetReader.toRows(kind: .teacher, sheet: sheets[.teacher] ?? empty)
        let students = SheetReader.toRows(kind: .student, sheet: sheets[.student] ?? empty)

        let courseCodes = Set(courses.map { $0[Col.courseCode] })     // every course that exists
        let teacherIds  = Set(teachers.map { $0[Col.teacherId] })     // every teacher that exists

        // (teacher, course) pairs that exist in the teacher sheet
        var teaches = Set<String>()
        for t in teachers {
            teaches.insert(t[Col.teacherId] + "|" + t[Col.courseCode])
        }

        // ---------- Teacher sheet ----------
        var teacherErrors: [String] = []
        for t in teachers {
            let id = t[Col.teacherId]
            let email = t[Col.email]

            if email.isEmpty {
                teacherErrors.append("Teacher \(id): email is empty")
            } else if isValidEmail(email) == false {
                teacherErrors.append("Teacher \(id): invalid email \"\(email)\"")
            }
            if t[Col.password].isEmpty {
                teacherErrors.append("Teacher \(id): password is empty")
            }
            if courseCodes.contains(t[Col.courseCode]) == false {
                teacherErrors.append("Teacher \(id): unknown Course_Code \"\(t[Col.courseCode])\"")
            }
        }

        // ---------- Student sheet ----------
        var studentErrors: [String] = []
        for s in students {
            let id = s[Col.studentId]
            let email = s[Col.email]
            let course = s[Col.courseCode]
            let teacher = s[Col.teacherId]
            let cgpa = s[Col.cgpa]

            if email.isEmpty {
                studentErrors.append("Student \(id): email is empty")
            } else if isValidEmail(email) == false {
                studentErrors.append("Student \(id): invalid email \"\(email)\"")
            }
            if s[Col.password].isEmpty {
                studentErrors.append("Student \(id): password is empty")
            }

            // CGPA may be blank (first semester). Only a NON-blank value is checked.
            if cgpa.isEmpty == false {
                if let v = Double(cgpa), v >= 0, v <= 4 {
                    // ok
                } else {
                    studentErrors.append("Student \(id): CGPA \"\(cgpa)\" must be a number from 0 to 4")
                }
            }

            if courseCodes.contains(course) == false {
                studentErrors.append("Student \(id): unknown Course_Code \"\(course)\"")
            }
            if teacherIds.contains(teacher) == false {
                studentErrors.append("Student \(id): unknown Teacher_ID \"\(teacher)\"")
            } else if courseCodes.contains(course) && teaches.contains(teacher + "|" + course) == false {
                studentErrors.append("Student \(id): teacher \(teacher) does not teach \(course)")
            }
        }

        // show at most 8 messages per sheet, then "...and N more"
        func cap(_ list: [String]) -> [String] {
            if list.count > 8 {
                return Array(list.prefix(8)) + ["…and \(list.count - 8) more"]
            }
            return list
        }

        var out: [SheetKind: [String]] = [:]
        if teacherErrors.isEmpty == false { out[.teacher] = cap(teacherErrors) }
        if studentErrors.isEmpty == false { out[.student] = cap(studentErrors) }
        return out
    }
}

