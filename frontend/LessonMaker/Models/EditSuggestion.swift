//
//  EditSuggestion.swift
//  LessonMaker
//
//  Models: a student asked to edit a lesson.
//

import Foundation

enum SuggestionStatus: String, Hashable, Codable {
    case pending
    case approved
    case rejected
}

struct EditSuggestion: Identifiable, Hashable, Codable {
    var id: Int = 0
    var studentId: Int
    var studentName: String
    var aridNo: String
    var program: String
    var lessonId: Int
    var lessonTitle: String
    var courseCode: String
    var courseTitle: String
    var newContent: String       // the text the teacher reviews
    var status: SuggestionStatus
}
