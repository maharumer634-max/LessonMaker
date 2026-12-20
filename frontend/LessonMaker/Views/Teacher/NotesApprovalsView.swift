//
//  NotesApprovalsView.swift
//  LessonMaker
//
//  Layer 3: UI – teacher: edit suggestions of students that wait for a review.
//

import SwiftUI

struct NotesApprovalsView: View {
    @State private var selectedSuggestion: EditSuggestion?

    @EnvironmentObject var auth: AuthService
    @EnvironmentObject var requestService: RequestService

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(
                title: "Notes Approvals",
                subtitle: "Student edit suggestions waiting for your review",
                showBack: true
            )

            ScrollView {
                VStack(spacing: 14) {
                    if requestService.deferred.count == 0 {
                        Text("No pending edit suggestions")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.lmMuted)
                            .padding(.top, 40)
                    }

                    ForEach(requestService.deferred) { suggestion in
                        EditSuggestionCard(
                            suggestion: suggestion,
                            onReview: { selectedSuggestion = suggestion }
                        )
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
            }
        }
        .background(Color.lmBackground)
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(item: $selectedSuggestion) { suggestion in
            ReviewEditView(suggestion: suggestion)
        }
        .task {
            await requestService.loadTeacher(teacherId: auth.userId)
        }
    }
}

#Preview {
    NavigationStack {
        NotesApprovalsView()
    }
    .withPreviewServices()
}
