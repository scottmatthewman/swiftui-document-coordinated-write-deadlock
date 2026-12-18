//
//  swiftui_document_coordinated_write_deadlockApp.swift
//  swiftui-document-coordinated-write-deadlock
//
//  Created by Scott Matthewman on 18/12/2026.
//

import SwiftUI

@main
struct swiftui_document_coordinated_write_deadlockApp: App {
    var body: some Scene {
        DocumentGroup { document in
            ContentView(document: document)
        } makeDocument: { configuration, context in
            swiftui_document_coordinated_write_deadlockDocument()
        }
    }
}
