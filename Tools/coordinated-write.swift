// Replaces a document file with a coordinated write, as another app does.
//
// Usage: swift Tools/coordinated-write.swift <path-to-document> [text]

import Foundation

let arguments = CommandLine.arguments
guard arguments.count >= 2 else {
    print("Usage: swift Tools/coordinated-write.swift <path-to-document> [text]")
    exit(1)
}
let documentURL = URL(fileURLWithPath: arguments[1])
let text = arguments.count >= 3 ? arguments[2] : "Changed by another process at \(Date())\n"

let coordinator = NSFileCoordinator(filePresenter: nil)
var coordinationError: NSError?
coordinator.coordinate(writingItemAt: documentURL, options: .forReplacing, error: &coordinationError) { url in
    do {
        let temporaryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension(url.pathExtension)
        try Data(text.utf8).write(to: temporaryURL)
        _ = try FileManager.default.replaceItemAt(url, withItemAt: temporaryURL)
        print("Replaced \(url.path)")
    } catch {
        print("Write failed: \(error)")
        exit(1)
    }
}
if let coordinationError {
    print("Coordination failed: \(coordinationError)")
    exit(1)
}
