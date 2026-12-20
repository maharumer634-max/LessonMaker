//
//  ContentView.swift
//  LessonMaker
//
//  Created by MacBook Pro on 28/11/2026.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            Image(systemName: "globe")
                .imageScale(.large)
                .foregroundStyle(.tint)
            Text("Hello, world!")
        }
        .padding()
    }
}

#Preview {
    SplashView().withPreviewServices()
}
