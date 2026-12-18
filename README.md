# SwiftUI Document: deadlock on a coordinated write with unsaved changes

Apple Feedback: **FB26036264**

A document app that uses the SwiftUI `Document` protocol stops (spinning cursor) when another process makes a coordinated write to the document file while the document has unsaved changes.

This project is the macOS **Document App** template from Xcode 27, with no changes. The only addition is `Tools/coordinated-write.swift`, which writes to the file in the same way as another app.

## Environment

- macOS 27.4
- Xcode 27.3 (27C47)
- MacOSX27.3 SDK

## Steps to reproduce

1. Build and run the app from Xcode.
2. Make a text file for the app to open:

   ```sh
   mkdir -p ~/Documents/DeadlockTest
   printf 'Hello.\n' > ~/Documents/DeadlockTest/Test.exampletext
   ```

3. In the app, open `Test.exampletext`.
4. In Terminal, start a coordinated write that runs after 15 seconds:

   ```sh
   (sleep 15; swift Tools/coordinated-write.swift ~/Documents/DeadlockTest/Test.exampletext) &
   ```

5. Change to the app at once, and type text until the write occurs. Keep the app active. If the app is not active, macOS autosaves, and the document has no unsaved changes.

## Expected result

The app keeps the unsaved changes as a version and shows the new file content, or it shows a conflict choice.

## Actual result

The app stops. The main thread waits for ever. The file on disk has the new content from the other process.

## Cause

The stack sample shows this sequence on the main thread:

1. `NSDocument` starts a revert because of the coordinated write (`relinquishPresentedItemToWriter:`).
2. Before the revert, `NSDocument` keeps the unsaved changes as a version: `_preserveCurrentVersionForReason:error:` calls `writeSafelyToURL:ofType:forSaveOperation:error:`.
3. SwiftUI's `URLPlatformDocument.write(to:ofType:for:originalContentsURL:)` waits on a semaphore on the main thread.
4. It waits for `snapshot(contentType:)`, which is `@MainActor`. The main thread is blocked, so `snapshot(contentType:)` never runs.

The same deadlock occurs with a package document that uses `FileWrapperDocumentReader` and `FileWrapperDocumentWriter`.

<details>
<summary>Main thread stack sample</summary>

```
    1742 Thread_1657115   DispatchQueue_1: com.apple.main-thread  (serial)
    + 1742 start  (in dyld) + 6652
    +   1742 __debug_main_executable_dylib_entry_point  (in swiftui-document-coordinated-write-deadlock.debug.dylib) + 12  swiftui_document_coordinated_write_deadlockApp.swift:0
    +     1742 static swiftui_document_coordinated_write_deadlockApp.$main()  (in swiftui-document-coordinated-write-deadlock.debug.dylib) + 40  /<compiler-generated>:0
    +       1742 static App.main()  (in SwiftUI) + 224
    +         1742 runApp<A>(_:)  (in SwiftUI) + 108
    +           1742 specialized runApp(_:)  (in SwiftUI) + 140
    +             1742 NSApplicationMain  (in AppKit) + 880
    +               1742 -[NSApplication run]  (in AppKit) + 396
    +                 1742 -[NSApplication(NSEventRouting) nextEventMatchingMask:untilDate:inMode:dequeue:]  (in AppKit) + 344
    +                   1742 -[NSApplication(NSEventRouting) _nextEventMatchingEventMask:untilDate:inMode:dequeue:]  (in AppKit) + 832
    +                     1742 _DPSNextEvent  (in AppKit) + 600
    +                       1742 _DPSBlockUntilNextEventMatchingListInMode  (in AppKit) + 292
    +                         1742 _BlockUntilNextEventMatchingListInMode  (in HIToolbox) + 48
    +                           1742 ReceiveNextEventCommon  (in HIToolbox) + 492
    +                             1742 RunCurrentEventLoopInMode  (in HIToolbox) + 320
    +                               1742 _CFRunLoopRunSpecificWithOptions  (in CoreFoundation) + 536
    +                                 1742 __CFRunLoopRun  (in CoreFoundation) + 2396
    +                                   1742 __CFRunLoopDoBlocks  (in CoreFoundation) + 396
    +                                     1742 __CFRUNLOOP_IS_CALLING_OUT_TO_A_BLOCK__  (in CoreFoundation) + 28
    +                                       1742 __62-[NSDocumentController(NSInternal) _onMainThreadInvokeWorker:]_block_invoke_3  (in AppKit) + 196
    +                                         1742 __46-[NSDocument relinquishPresentedItemToWriter:]_block_invoke_8  (in AppKit) + 920
    +                                           1742 -[NSDocument(NSDocumentSerializationAPIs) continueFileAccessUsingBlock:]  (in AppKit) + 204
    +                                             1742 __46-[NSDocument relinquishPresentedItemToWriter:]_block_invoke.1662  (in AppKit) + 64
    +                                               1742 -[NSDocument _revertToVersion:preservingFirst:error:]  (in AppKit) + 236
    +                                                 1742 -[NSDocument performSynchronousFileAccessUsingBlock:]  (in AppKit) + 132
    +                                                   1742 -[NSDocument(NSDocumentSerializationAPIs) _performFileAccessSynchronously:accessingFileURLOnly:usingBlock:]  (in AppKit) + 580
    +                                                     1742 -[NSDocument(NSDocumentSerializationAPIs) _continueCurrentFileAccessDuringBlock:]  (in AppKit) + 232
    +                                                       1742 __53-[NSDocument performSynchronousFileAccessUsingBlock:]_block_invoke  (in AppKit) + 48
    +                                                         1742 __53-[NSDocument _revertToVersion:preservingFirst:error:]_block_invoke  (in AppKit) + 296
    +                                                           1742 -[NSFileCoordinator coordinateReadingItemAtURL:options:error:byAccessor:]  (in Foundation) + 112
    +                                                             1742 -[NSFileCoordinator(NSPrivate) _coordinateReadingItemAtURL:options:error:byAccessor:]  (in Foundation) + 868
    +                                                               1742 -[NSFileCoordinator(NSPrivate) _withAccessArbiter:invokeAccessor:orDont:andRelinquishAccessClaim:]  (in Foundation) + 540
    +                                                                 1742 __85-[NSFileCoordinator(NSPrivate) _coordinateReadingItemAtURL:options:error:byAccessor:]_block_invoke.216  (in Foundation) + 160
    +                                                                   1742 __73-[NSFileCoordinator coordinateReadingItemAtURL:options:error:byAccessor:]_block_invoke  (in Foundation) + 124
    +                                                                     1742 -[NSFileCoordinator _invokeAccessor:thenCompletionHandler:]  (in Foundation) + 96
    +                                                                       1742 __53-[NSDocument _revertToVersion:preservingFirst:error:]_block_invoke.123  (in AppKit) + 104
    +                                                                         1742 -[NSDocument(NSDocument_Versioning) _preserveCurrentVersionForReason:error:]  (in AppKit) + 548
    +                                                                           1742 -[NSDocument writeSafelyToURL:ofType:forSaveOperation:error:]  (in AppKit) + 312
    +                                                                             1742 -[NSDocument(NSDocumentSaving) _writeSafelyToURL:ofType:forSaveOperation:forceTemporaryDirectory:error:]  (in AppKit) + 856
    +                                                                               1742 @objc URLPlatformDocument.write(to:ofType:for:originalContentsURL:)  (in SwiftUI) + 392
    +                                                                                 1742 specialized URLPlatformDocument.write(to:ofType:for:originalContentsURL:)  (in SwiftUI) + 1824
    +                                                                                   1742 _dispatch_semaphore_wait_slow  (in libdispatch.dylib) + 132
    +                                                                                     1742 _dispatch_sema4_wait  (in libdispatch.dylib) + 28
    +                                                                                       1742 semaphore_wait_trap  (in libsystem_kernel.dylib) + 8
```

</details>
