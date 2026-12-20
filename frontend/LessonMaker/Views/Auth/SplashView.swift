//
//  SplashView.swift
//  LessonMaker
//
//  First screen of the app. Open login after two seconds.
//

import SwiftUI

struct SplashView: View {
    @State private var showLogin = false

    var body: some View {
        Group {
            if showLogin {
                LoginUIView()
            } else {
                splashContent
                    .task {
                        try? await Task.sleep(for: .seconds(2))
                        guard !Task.isCancelled else { return }
                        showLogin = true
                    }
            }
        }
        .animation(.easeInOut(duration: 0.3), value: showLogin)
    }

    private var splashContent: some View {
        ZStack {
            Color.lmNavy.ignoresSafeArea()

            VStack(spacing: 0) {
                // blue square with the cap icon
                Image(systemName: "graduationcap")
                    .font(.system(size: 44))
                    .foregroundStyle(.white)
                    .frame(width: 108, height: 108)
                    .background(Color.lmBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 28))
                    .shadow(color: Color.lmBlue.opacity(0.35), radius: 20, y: 10)
                    .padding(.bottom, 32)

                Text("Lesson Maker")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(.white)

                Text("A Smarter Way to Create and Learn")
                    .font(.system(size: 15))
                    .foregroundStyle(Color.lmTagline)
                    .padding(.top, 8)
            }
        }
    }
}

#Preview {
    SplashView().withPreviewServices()
}
