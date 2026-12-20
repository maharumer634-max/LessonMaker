//
//  ExcelReader.swift
//  LessonMaker
//
//  Reads an .xlsx file and gives back the cells as plain text.
//  This is the iOS replacement for the KMP functions
//  readSpreadsheet() / SharedExcel / toByteArray().
//
//  Needs the Swift package:  https://github.com/CoreOffice/CoreXLSX
//

import Foundation
import CoreXLSX

enum ExcelReader {

    // Main function: file URL -> ParsedSheet (header + rows).
    // NEVER fails: if anything goes wrong it returns an EMPTY sheet,
    // and CHECK 1 later shows "File is empty or not supported".
    static func readSheet(url: URL) -> ParsedSheet {
        let name = url.lastPathComponent

        guard let data = readBytes(url) else {
            return ParsedSheet(fileName: name, header: [], rows: [])
        }

        let raw = readCells(data: data)
        return SheetReader.parse(fileName: name, raw: raw)
    }

    // Step 1: file -> bytes.
    // Your ExcelPicker uses asCopy: true, so the file is already a copy inside the app
    // and no special permission is needed (startAccessing simply returns false).
    // We keep the two lines anyway: they are harmless and protect you if the picker
    // is ever changed to asCopy: false.
    private static func readBytes(_ url: URL) -> Data? {
        let gotAccess = url.startAccessingSecurityScopedResource()
        defer {
            if gotAccess { url.stopAccessingSecurityScopedResource() }
        }
        return try? Data(contentsOf: url)
    }

    // Step 2: bytes -> table of text (first sheet of the workbook only)
    // Step 2: bytes -> table of text (first sheet of the workbook only)
    static func readCells(data: Data) -> [[String]] {
        do {
            // newer CoreXLSX: this call can throw, so it needs "try" and is NOT optional
            let file = try XLSXFile(data: data)

            // first sheet of the workbook
            guard let workbook = try file.parseWorkbooks().first,
                  let sheetPath = try file.parseWorksheetPathsAndNames(workbook: workbook).first?.path
            else { return [] }

            // Excel stores repeated text in one shared list; cells only hold a number into it
            let sharedStrings = try? file.parseSharedStrings()

            let worksheet = try file.parseWorksheet(at: sheetPath)
            let rows = worksheet.data?.rows ?? []

            var table: [[String]] = []

            for row in rows {
                var line: [String] = []

                for cell in row.cells {
                    // Excel SKIPS empty cells, so we place each cell by its column letter
                    let index = columnIndex(cell.reference.column.value)
                    while line.count <= index { line.append("") }
                    line[index] = text(of: cell, sharedStrings: sharedStrings)
                }
                table.append(line)
            }
            return table
        } catch {
            // any problem (broken file, not a real xlsx) -> empty table
            // CHECK 1 will then show "File is empty or not supported"
            return []
        }
    }

    // text of one cell (shared string / inline string / number / plain value)
    private static func text(of cell: Cell, sharedStrings: SharedStrings?) -> String {
        if let strings = sharedStrings, let value = cell.stringValue(strings) {
            return value
        }
        if let inline = cell.inlineString?.text {
            return inline
        }
        return cell.value ?? ""
    }

    // "A" -> 0, "B" -> 1, "Z" -> 25, "AA" -> 26 ...
    private static func columnIndex(_ letters: String) -> Int {
        var number = 0
        for scalar in letters.uppercased().unicodeScalars {
            number = number * 26 + Int(scalar.value) - 64      // "A" is 65 in ASCII
        }
        return number - 1
    }
}
