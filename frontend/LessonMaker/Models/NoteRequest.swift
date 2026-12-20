//
//  NotesRequest.swift
//  LessonMaker
//
//  Models: another teacher asked me for the lecture notes of one of my courses.
//

import Foundation

struct NotesRequest: Identifiable, Hashable, Codable {
    var id: Int = 0
    var courseId: Int
    var courseTitle: String
    var requesterName: String
}
