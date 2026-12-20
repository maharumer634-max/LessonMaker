//
//  UploadRecordService.swift
//  LessonMaker
//
//  Created by MacBook Pro on 11/12/2026.
//

import Foundation

// ---------------------------------------------------------------
// What the screen gets back after an upload
// ---------------------------------------------------------------
struct UploadResult {
    var success: Bool
    var message: String
}

// ---------------------------------------------------------------
// The server answer (friend's CommonAPIResponse): { "status": ..., "message": "..." }
// Every field is optional and "status" may be text, true/false or a number,
// so a small difference in the server answer will NOT crash the app.
// ---------------------------------------------------------------
struct CommonAPIResponse: Decodable {
    var status: String?
    var message: String?

    enum CodingKeys: String, CodingKey {
        case status
        case message
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)

        message = try? c.decode(String.self, forKey: .message)

        if let text = try? c.decode(String.self, forKey: .status) {
            status = text
        } else if let flag = try? c.decode(Bool.self, forKey: .status) {
            status = flag ? "true" : "false"
        } else if let number = try? c.decode(Int.self, forKey: .status) {
            status = String(number)
        } else {
            status = nil
        }
    }

    // like friend's  status.checkForSuccess()
    // No status sent at all -> we trust the HTTP code (NetworkLayer already throws on non-2xx)
    var isSuccess: Bool {
        guard let status = status?.lowercased() else { return true }
        return ["success", "true", "ok", "1", "200"].contains(status)
    }
}

// ---------------------------------------------------------------
// The upload itself
// ---------------------------------------------------------------
extension RecordService {

    func uploadRecords(bundle: UploadBundle) async -> UploadResult {
        do {
            // POST  <baseURL>DataCell/importData   (JSON body = the bundle)
            let response: CommonAPIResponse = try await NetworkLayer.shared.send(
                "DataCell/importData",
                method: "POST",
                body: bundle
            )

            if response.isSuccess {
                return UploadResult(success: true, message: response.message ?? "Upload successful")
            } else {
                return UploadResult(success: false, message: response.message ?? "Upload failed")
            }
        } catch {
            // NetworkError gives readable text like "Error 400: ..." (your errorDescription)
            return UploadResult(success: false, message: error.localizedDescription)
        }
    }
}
