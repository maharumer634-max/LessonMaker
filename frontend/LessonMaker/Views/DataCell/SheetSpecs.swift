//
//  SheetSpecs.swift
//  LessonMaker
//
//  Created by MacBook Pro on 11/12/2026.
//

//
//  SheetSpecs.swift
//  LessonMaker
//
//  Layer 2: Data – what an Excel sheet looks like, how rows become records (JSON).
//  Swift version of the KMP file "dataCellSheetSpecs".
//

import Foundation

// =====================================================================
// 1. COLUMN NAMES – the ONLY place where Excel header names are written.
//    If a header changes in Excel, change it here and nowhere else.
// =====================================================================
enum Col {
    static let courseCode  = "Course_Code"
    static let courseName  = "Course_Name"
    static let teacherId   = "Teacher_ID"
    static let teacherName = "Teacher_Name"
    static let studentId   = "Student_ID"
    static let studentName = "Student_Name"
    static let cgpa        = "CGPA"          // optional (blank for first-semester students)
    static let email       = "Email"
    static let password    = "Password"
}

// =====================================================================
// 2. SHEET FORMATS – which columns each Excel file must / may contain.
// =====================================================================
enum SheetKind: CaseIterable {
    case course
    case student
    case teacher

    // title shown on the card
    var cardTitle: String {
        switch self {
        case .course:  return "Course Records Upload"
        case .student: return "Student Records Upload"
        case .teacher: return "Teacher Records"
        }
    }

    // used in "No <noun> file selected"
    var noun: String {
        switch self {
        case .course:  return "course"
        case .student: return "student"
        case .teacher: return "teacher"
        }
    }

    // used in "Tap to upload <sampleFile>"
    var sampleFile: String {
        switch self {
        case .course:  return "Course.xlsx"
        case .student: return "Student.xlsx"
        case .teacher: return "Teacher.xlsx"
        }
    }

    // REQUIRED headers: the file is rejected if one is missing
    var columns: [String] {
        switch self {
        case .course:
            return [Col.courseCode, Col.courseName]
        case .student:
            return [Col.studentId, Col.studentName, Col.email, Col.password, Col.courseCode, Col.teacherId]
        case .teacher:
            return [Col.teacherId, Col.teacherName, Col.email, Col.password, Col.courseCode]
        }
    }

    // OPTIONAL headers: read if present, "" if missing, never an error
    var optional: [String] {
        switch self {
        case .student: return [Col.cgpa]
        default:       return []
        }
    }

    // every column the reader tries to read = required + optional
    var allColumns: [String] {
        return columns + optional
    }
}

// =====================================================================
// 3. RAW DATA HOLDERS – the Excel file as plain text, nothing converted.
// =====================================================================

// header = first non-blank row, rows = data rows under it. Every cell is a String.
struct ParsedSheet {
    var fileName: String
    var header: [String]
    var rows: [[String]]
}

// one data row as "header name -> cell value"
struct SheetRow {
    var values: [String: String]

    // row[Col.email] gives the email; "" when the column does not exist
    subscript(column: String) -> String {
        return values[column] ?? ""
    }
}

// =====================================================================
// 4. RECORDS – one object per row. These are exactly what is sent to the server.
//    CodingKeys must match the server (C#) property names.
// =====================================================================
struct CourseRecord: Codable {
    var courseCode: String
    var courseName: String

    enum CodingKeys: String, CodingKey {
        case courseCode = "CourseCode"
        case courseName = "CourseName"
    }
}

struct TeacherRecord: Codable {
    var teacherId: String
    var teacherName: String
    var email: String
    var password: String
    var courseCode: String

    enum CodingKeys: String, CodingKey {
        case teacherId = "TeacherId"
        case teacherName = "TeacherName"
        case email = "Email"
        case password = "Password"
        case courseCode = "CourseCode"
    }
}

struct StudentRecord: Codable {
    var studentId: String
    var studentName: String
    var email: String
    var password: String
    var courseCode: String
    var teacherId: String
    var cgpa: String?          // nil when the cell is blank

    enum CodingKeys: String, CodingKey {
        case studentId = "StudentId"
        case studentName = "StudentName"
        case email = "Email"
        case password = "Password"
        case courseCode = "CourseCode"
        case teacherId = "TeacherId"
        case cgpa = "CGPA"
    }

    // Swift normally LEAVES OUT a nil value. We write it as  "CGPA": null
    // so the server stores NULL (same as the Kotlin version).
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(studentId, forKey: .studentId)
        try c.encode(studentName, forKey: .studentName)
        try c.encode(email, forKey: .email)
        try c.encode(password, forKey: .password)
        try c.encode(courseCode, forKey: .courseCode)
        try c.encode(teacherId, forKey: .teacherId)
        try c.encode(cgpa, forKey: .cgpa)
    }
}

struct UploadBundle: Codable {
    var sessionTitle: String
    var courses: [CourseRecord]
    var teachers: [TeacherRecord]
    var students: [StudentRecord]

    enum CodingKeys: String, CodingKey {
        case sessionTitle = "SessionTitle"
        case courses = "Courses"
        case teachers = "Teachers"
        case students = "Students"
    }
}

// ---- row -> record converters ----
extension SheetRow {
    func toCourse() -> CourseRecord {
        return CourseRecord(courseCode: self[Col.courseCode],
                            courseName: self[Col.courseName])
    }

    func toTeacher() -> TeacherRecord {
        return TeacherRecord(teacherId: self[Col.teacherId],
                             teacherName: self[Col.teacherName],
                             email: self[Col.email],
                             password: self[Col.password],
                             courseCode: self[Col.courseCode])
    }

    func toStudent() -> StudentRecord {
        let gpa = self[Col.cgpa]
        return StudentRecord(studentId: self[Col.studentId],
                             studentName: self[Col.studentName],
                             email: self[Col.email],
                             password: self[Col.password],
                             courseCode: self[Col.courseCode],
                             teacherId: self[Col.teacherId],
                             cgpa: gpa.isEmpty ? nil : gpa)   // blank -> nil
    }
}

// =====================================================================
// 5. READER – raw cells -> rows -> records -> one UploadBundle.
// =====================================================================
enum SheetReader {

    // raw cells -> header + data rows (blank rows skipped)
    static func parse(fileName: String, raw: [[String]]) -> ParsedSheet {
        // header = first row that has at least one non-blank cell
        guard let headerIndex = raw.firstIndex(where: { row in
            row.contains { $0.trimmingCharacters(in: .whitespaces) != "" }
        }) else {
            // completely empty file (the format check reports it later)
            return ParsedSheet(fileName: fileName, header: [], rows: [])
        }

        // data rows = everything under the header, minus fully blank rows
        let rows = raw.dropFirst(headerIndex + 1).filter { row in
            row.contains { $0.trimmingCharacters(in: .whitespaces) != "" }
        }

        return ParsedSheet(fileName: fileName, header: raw[headerIndex], rows: Array(rows))
    }

    // each data row -> SheetRow. Columns are found by header NAME,
    // so the column ORDER in Excel does not matter.
    static func toRows(kind: SheetKind, sheet: ParsedSheet) -> [SheetRow] {
        // normalized headers of the file, e.g. "Course_Code" -> "coursecode"
        let have = sheet.header.map { SheetValidator.norm($0) }

        return sheet.rows.map { row in
            var values: [String: String] = [:]
            for column in kind.allColumns {
                if let i = have.firstIndex(of: SheetValidator.norm(column)), i < row.count {
                    values[column] = row[i].trimmingCharacters(in: .whitespacesAndNewlines)
                } else {
                    values[column] = ""      // missing column or short row
                }
            }
            return SheetRow(values: values)
        }
    }

    // builds the final lists. Call only after the checks passed.
    static func buildBundle(title: String, sheets: [SheetKind: ParsedSheet]) -> UploadBundle {
        let empty = ParsedSheet(fileName: "", header: [], rows: [])
        let course  = toRows(kind: .course,  sheet: sheets[.course]  ?? empty)
        let teacher = toRows(kind: .teacher, sheet: sheets[.teacher] ?? empty)
        let student = toRows(kind: .student, sheet: sheets[.student] ?? empty)

        return UploadBundle(sessionTitle: title,
                            courses: course.map { $0.toCourse() },
                            teachers: teacher.map { $0.toTeacher() },
                            students: student.map { $0.toStudent() })
    }
}

