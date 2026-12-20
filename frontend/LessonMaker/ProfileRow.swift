//
//  ProfileRow.swift
//  LessonMaker
//
//  Models: one line on a profile screen, like "Email" -> "abc@biit.edu.pk".
//

import Foundation

struct ProfileRow: Identifiable {
    var label: String
    var value: String
    var id: String { label }
}
