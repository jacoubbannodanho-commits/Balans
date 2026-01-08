//
//  BalansApp.swift
//  Balans
//
//  Created by Jacoub Banno Danho on 2025-12-23.
//

import SwiftUI
import SwiftData

@main
struct BalansApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: BalanceResult.self)
    }
}
