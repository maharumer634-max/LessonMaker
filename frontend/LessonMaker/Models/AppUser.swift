//
//  AppUser.swift
//  LessonMaker
//
//  Models: the person who is logged in (teacher, student or data cell admin).
//

import Foundation

struct AppUser: Identifiable, Hashable, Codable {
    var id: Int = 0
    var role: String             // "teacher", "student" or "admin"
    var identifier: String       // email (teacher, admin) or ARID number (student)
    var name: String
    var designation: String
    var email: String
    var department: String
    var program: String          // "BSCS" (students)
    var semester: Int            // students
}

// Takes the first letter of the first two words of a name ("Dr. Adnan" -> "DA")
func makeInitials(_ name: String) -> String {
    let words = name.split(separator: " ")
    var result = ""
    for word in words.prefix(2) {
        result += String(word.prefix(1))
    }
    return result
}
