//
//  Theme.swift
//  LessonMaker
//
//  Colors of the app.
//

import SwiftUI

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }

    static let lmNavy = Color(hex: 0x0F172A)         // dark blue: headings
    static let lmBlue = Color(hex: 0x3366E6)         // main blue: buttons
    static let lmBackground = Color(hex: 0xF8FAFC)   // light grey screen background
    static let lmFieldBorder = Color(hex: 0xE2E8F0)  // light border
    static let lmTrack = Color(hex: 0xE2E8F0)        // background of the Teacher/Student switch
    static let lmMuted = Color(hex: 0x64748B)        // grey text
    static let lmPlaceholder = Color(hex: 0x94A3B8)
    static let lmTagline = Color(hex: 0x94A3B8)
    static let lmRed = Color(hex: 0xDC2626)
    static let lmGreen = Color(hex: 0x16A34A)
}
