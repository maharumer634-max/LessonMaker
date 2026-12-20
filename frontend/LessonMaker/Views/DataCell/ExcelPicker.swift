//
//  ExcelPicker.swift
//  LessonMaker
//
//  Layer 3: UI – opens the Files screen of the iPhone so the user can choose an Excel sheet (.xlsx).
//  It gives back a COPY of the chosen file (so the app can read it without any special permission).
//
//  NOTE: only .xlsx is supported now. The reader (ExcelReader + CoreXLSX) cannot open the old
//  .xls format, so the picker no longer offers it.
//

import SwiftUI
import UniformTypeIdentifiers
import UIKit

// The kinds of files the picker shows
enum ExcelTypes {
    static var all: [UTType] {
        var types: [UTType] = []

        // the official name of the .xlsx type
        if let type = UTType("org.openxmlformats.spreadsheetml.sheet") {
            types.append(type)
        }
        // and the file ending, just to be sure
        if let type = UTType(filenameExtension: "xlsx") {
            types.append(type)
        }
        // if the iPhone knows none of them, show all files (the check below still stops other files)
        if types.isEmpty {
            types.append(.data)
        }
        return types
    }

    // true if the file is an .xlsx Excel sheet
    static func isExcel(_ url: URL) -> Bool {
        return url.pathExtension.lowercased() == "xlsx"
    }
}

struct ExcelPicker: UIViewControllerRepresentable {
    var onPick: (URL) -> Void            // called with the chosen file
    var onCancel: () -> Void = {}        // called when the user closes the picker

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        // asCopy: true -> iOS hands us a copy inside our own app folder
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: ExcelTypes.all, asCopy: true)
        picker.allowsMultipleSelection = false
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        return Coordinator(onPick: onPick, onCancel: onCancel)
    }

    // receives the answer of the picker
    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        var onPick: (URL) -> Void
        var onCancel: () -> Void

        init(onPick: @escaping (URL) -> Void, onCancel: @escaping () -> Void) {
            self.onPick = onPick
            self.onCancel = onCancel
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            if let url = urls.first {
                onPick(url)
            }
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            onCancel()
        }
    }
}
