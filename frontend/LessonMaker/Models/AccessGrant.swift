//
//  AccessGrant.swift
//  LessonMaker
//
//  Models: the teacher allowed a student to edit a course.
//

import Foundation

struct AccessGrant: Identifiable, Hashable, Codable {
    var id: Int = 0
    var studentId: Int
    var studentName: String
    var aridNo: String
    var program: String
    var courseId: Int
    var courseCode: String
    var courseTitle: String
}
