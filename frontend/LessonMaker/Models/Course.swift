//
//  Course.swift
//  LessonMaker
//
//  Models: a course.
//  Every model is Codable: the JSON of the .NET API is decoded into it directly,
//  so the names of the fields must be the same as the names in the JSON (camelCase).
//

import Foundation

struct Course: Identifiable, Hashable, Codable {
    var id: Int = 0
    var code: String             // "CS-101"
    var title: String            // "Programming Fundamentals"
    var department: String
    var instructorId: Int
    var instructorName: String
    var isArchived: Bool
    var notesCount: Int          // how many lecture notes this course has
}

extension Course {
    // a sample course, only used in the previews
    static let sample = Course(
        id: 1, code: "CS-101", title: "Programming Fundamentals",
        department: "Computer Science", instructorId: 1,
        instructorName: "Dr. Adnan Ahmed", isArchived: false, notesCount: 3
    )
}
