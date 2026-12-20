//
//  Student.swift
//  LessonMaker
//
//  Models: a student in the list where the teacher gives access.
//

import Foundation

struct Student: Identifiable, Hashable, Codable {
    var id: Int = 0
    var name: String
    var aridNo: String
    var program: String
}
