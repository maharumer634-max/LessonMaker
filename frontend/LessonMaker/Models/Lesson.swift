//
//  Lesson.swift
//  LessonMaker
//
//  Models: one lecture note of a course.
//

import Foundation

struct Lesson: Identifiable, Hashable, Codable {
    var id: Int = 0
    var courseId: Int
    var courseCode: String
    var title: String
    var date: String             // text that is already formatted by the server: "Oct 12, 2025"
    var content: String          // the text written in the editor
}
