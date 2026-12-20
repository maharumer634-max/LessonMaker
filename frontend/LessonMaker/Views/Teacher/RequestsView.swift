//
//  RequestsView.swift
//  LessonMaker
//
//  Layer 3: UI – teacher: "Requests" tab with two lists:
//      Notes Requests = other teachers want my notes
//      Edit Requests  = students want to edit a note
//

import SwiftUI

struct RequestsView: View {
    private var incoming: [ColleagueRequest] { requestService.inbox(for: auth.userId) }
    @State private var answering = false
    @State private var loadingRequests = true
    @State private var inboxError: String?
    @State private var selectedSuggestion: EditSuggestion?

    @EnvironmentObject var auth: AuthService
    @EnvironmentObject var requestService: RequestService

    @State private var selectedList = 0     // 0 = Notes Requests, 1 = Edit Requests

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(
                title: "Requests",
                subtitle: "Notes access and student edit suggestions"
            )

            ScrollView {
                VStack(spacing: 14) {
                    // the two buttons at the top
                    HStack(spacing: 0) {
                        switchButton(title: "Notes Requests", count: incoming.count, number: 0)
                        switchButton(title: "Edit Requests", count: requestService.suggestions.count, number: 1)
                    }
                    .padding(4)
                    .background(Color.lmTrack)
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    if selectedList == 0 {
                        notesList
                    } else {
                        editList
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
            }
            .refreshable {
                if selectedList == 1 {
                    await requestService.loadTeacher(teacherId: auth.userId)
                } else if !answering {
                    await loadInbox()
                }
            }
        }
        .background(Color.lmBackground)
        .navigationDestination(item: $selectedSuggestion) { suggestion in
            ReviewEditView(suggestion: suggestion)
        }
        .task(id: selectedList) {
            if selectedList == 0 { await loadInbox(); return }
            await requestService.loadTeacher(teacherId: auth.userId)
        }
    }

    // One of the two buttons at the top
    func switchButton(title: String, count: Int, number: Int) -> some View {
        Button {
            selectedList = number
        } label: {
            HStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 14, weight: selectedList == number ? .semibold : .regular))
                    .foregroundStyle(selectedList == number ? Color.lmNavy : Color.lmMuted)

                if count > 0 {
                    CountBadge(count: count)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 42)
            .background(selectedList == number ? Color.white : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }

    private func loadInbox() async {
        let teacherId = auth.userId
        loadingRequests = true
        inboxError = nil
        defer { loadingRequests = false }
        do {
            try await requestService.refreshInbox(teacherId: teacherId)
        } catch {
            if !Task.isCancelled { inboxError = error.localizedDescription }
        }
    }

    private func respond(_ request: ColleagueRequest, accepted: Bool) {
        guard !answering else { return }
        answering = true
        Task {
            defer { answering = false }
            do {
                try await requestService.answerNotesRequest(request, accepted: accepted, teacherId: auth.userId)
            } catch {
                requestService.errorMessage = error.localizedDescription
            }
        }
    }

    // List 1: other teachers ask for my notes
    var notesList: some View {
        VStack(spacing: 14) {
            if loadingRequests {
                ProgressView()
            } else if let inboxError {
                Text(inboxError)
                Button("Try Again") { Task { await loadInbox() } }
            } else if incoming.isEmpty {
                Text("No notes requests")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.lmMuted)
                    .padding(.top, 40)
            }

            ForEach(loadingRequests || inboxError != nil ? [] : incoming) { request in
                VStack(alignment: .leading, spacing: 0) {
                    Text(request.requestingTeacherName)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.lmNavy)

                    Text("Requested your lecture notes for")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.lmMuted)
                        .padding(.top, 6)

                    Text(request.courseTitle)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.lmNavy)
                        .padding(.top, 2)

                    HStack(spacing: 12) {
                        ActionButton(title: "Reject", kind: .red) {
                            respond(request, accepted: false)
                        }
                        ActionButton(title: "Accept", kind: .blue) {
                            respond(request, accepted: true)
                        }
                    }
                    .disabled(answering)
                    .padding(.top, 14)
                }
                .cardStyle(radius: 16)
            }
        }
    }

    // List 2: students want to edit a note
    var editList: some View {
        VStack(spacing: 14) {
            if requestService.suggestions.count == 0 {
                Text("No edit requests")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.lmMuted)
                    .padding(.top, 40)
            }

            if !requestService.suggestions.isEmpty {
                Text("Open Review, then choose Approve or Reject. Later moves the request to Notes Approvals.")
                    .font(.footnote)
                    .foregroundStyle(Color.lmMuted)
            }
            ForEach(requestService.suggestions) { suggestion in
                EditSuggestionCard(
                    suggestion: suggestion,
                    showLater: true,
                    onReview: { selectedSuggestion = suggestion },
                    onLater: { Task { await requestService.postpone(suggestion, teacherId: auth.userId) } }
                )
            }
        }
    }
}

#Preview {
    NavigationStack {
        RequestsView()
    }
    .withPreviewServices()
}
