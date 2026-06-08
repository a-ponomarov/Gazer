
import Foundation
import Testing
@testable import Gazer

@MainActor
struct RecordingStateChangeCoordinatorTests {

  @Test func completedRecordingPersistsOpensSavedJournalAndResetsSession() async {
    let videoURL = URL(fileURLWithPath: "/tmp/completed.mov")
    let journalID = UUID()
    var persistedVideoURLs: [URL] = []
    var openedJournalIDs: [UUID] = []
    var didResetSessionState = false
    let coordinator = RecordingStateChangeCoordinator(
      persistJournalIfNeeded: { url in
        persistedVideoURLs.append(url)
        return journalID
      },
      openSavedJournal: { openedJournalIDs.append($0) },
      resetSessionState: { didResetSessionState = true }
    )

    await coordinator.handle(.completed(videoURL))

    #expect(persistedVideoURLs == [videoURL])
    #expect(openedJournalIDs == [journalID])
    #expect(didResetSessionState)
  }

  @Test func completedRecordingResetsSessionWhenPersistenceReturnsNil() async {
    let videoURL = URL(fileURLWithPath: "/tmp/completed-without-journal.mov")
    var openedJournalIDs: [UUID] = []
    var didResetSessionState = false
    let coordinator = RecordingStateChangeCoordinator(
      persistJournalIfNeeded: { _ in nil },
      openSavedJournal: { openedJournalIDs.append($0) },
      resetSessionState: { didResetSessionState = true }
    )

    await coordinator.handle(.completed(videoURL))

    #expect(openedJournalIDs.isEmpty)
    #expect(didResetSessionState)
  }

  @Test func interruptedRecordingPersistsPartialVideoWithoutOpeningOrResetting() async {
    let partialURL = URL(fileURLWithPath: "/tmp/partial.mov")
    var persistedVideoURLs: [URL] = []
    var openedJournalIDs: [UUID] = []
    var didResetSessionState = false
    let coordinator = RecordingStateChangeCoordinator(
      persistJournalIfNeeded: { url in
        persistedVideoURLs.append(url)
        return UUID()
      },
      openSavedJournal: { openedJournalIDs.append($0) },
      resetSessionState: { didResetSessionState = true }
    )

    await coordinator.handle(.interrupted(.default, partialVideoURL: partialURL))

    #expect(persistedVideoURLs == [partialURL])
    #expect(openedJournalIDs.isEmpty)
    #expect(!didResetSessionState)
  }

  @Test func nonTerminalStatesDoNothing() async {
    var didPersist = false
    var didOpen = false
    var didReset = false
    let coordinator = RecordingStateChangeCoordinator(
      persistJournalIfNeeded: { _ in
        didPersist = true
        return nil
      },
      openSavedJournal: { _ in didOpen = true },
      resetSessionState: { didReset = true }
    )

    await coordinator.handle(.idle)
    await coordinator.handle(.recording)
    await coordinator.handle(.finishing)
    await coordinator.handle(.failed("Failed"))
    await coordinator.handle(.interrupted(.default, partialVideoURL: nil))

    #expect(!didPersist)
    #expect(!didOpen)
    #expect(!didReset)
  }

}
