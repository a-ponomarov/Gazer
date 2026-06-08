
import Foundation
import Observation
import SwiftUI

@MainActor
@Observable
final class AppCoordinator {

  enum Destination: Hashable {
    case journalList
    case journalDetail(UUID)
  }

  var path = NavigationPath()

  func openJournalList() {
    path.append(Destination.journalList)
  }

  func openJournalDetail(journalID: UUID) {
    path.append(Destination.journalDetail(journalID))
  }

  func openSavedJournal(journalID: UUID) {
    path = NavigationPath()
    path.append(Destination.journalDetail(journalID))
  }

}
