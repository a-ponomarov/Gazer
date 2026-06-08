
import OSLog
import SwiftData
import SwiftUI

@main
struct GazerApp: App {

  private enum AppLoadState {
    case ready(ModelContainer)
    case failed(String)
  }

  private let appLoadState: AppLoadState
  @State private var applicationContainer = AppContainer()

  init() {
    do {
#if DEBUG
      if AppContainer.processArgumentsRequireInMemoryStore {
        appLoadState = .ready(
          try ModelContainer(
            for: GazerSchemaV1.Journal.self,
            migrationPlan: GazerMigrationPlan.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
          )
        )
      } else {
        appLoadState = .ready(
          try ModelContainer(
            for: GazerSchemaV1.Journal.self,
            migrationPlan: GazerMigrationPlan.self
          )
        )
      }
#else
      appLoadState = .ready(
        try ModelContainer(
          for: GazerSchemaV1.Journal.self,
          migrationPlan: GazerMigrationPlan.self
        )
      )
#endif
    } catch {
      AppLog.persistence.error("Failed to create SwiftData model container: \(error.localizedDescription, privacy: .public)")
      appLoadState = .failed(error.localizedDescription)
    }
  }

  var body: some Scene {
    WindowGroup {
      switch appLoadState {
      case let .ready(modelContainer):
        rootView(modelContainer: modelContainer)
      case let .failed(message):
        InfoView(
          systemImageName: "externaldrive.badge.exclamationmark",
          title: String.storageUnavailableTitle,
          message: String.storageUnavailableMessage,
          debugMessage: message
        )
      }
    }
  }

  @MainActor
  private func rootView(modelContainer: ModelContainer) -> some View {
    @Bindable var coordinator = applicationContainer.coordinator

    return NavigationStack(path: $coordinator.path) {
      FaceTrackingView(
        viewModel: applicationContainer.makeFaceTrackingViewModel(
          modelContext: modelContainer.mainContext
        )
      )
        .navigationDestination(for: AppCoordinator.Destination.self) { destination in
          switch destination {
          case .journalList:
            JournalView()
          case let .journalDetail(journalID):
            JournalDetailLoaderView(journalID: journalID)
          }
        }
    }
    .modelContainer(modelContainer)
    .environment(applicationContainer)
    .environment(applicationContainer.coordinator)
    .task {
#if DEBUG
      if applicationContainer.uiTestOverrides.isActive {
        applicationContainer.seedUITestDataIfNeeded(modelContext: modelContainer.mainContext)
        if let seededID = applicationContainer.seededUITestJournalID {
          applicationContainer.coordinator.openSavedJournal(journalID: seededID)
        }
        return
      }
#endif
      cleanupOrphanVideos(modelContainer: modelContainer)
    }
  }

  @MainActor
  private func cleanupOrphanVideos(modelContainer: ModelContainer) {
    let journalCleaner = applicationContainer.journalCleaner(
      modelContext: modelContainer.mainContext
    )

    do {
      try journalCleaner.cleanupOrphanVideos()
    } catch {
      AppLog.persistence.warning("Failed to clean up orphan videos: \(error.localizedDescription, privacy: .public)")
    }
  }

}

#if DEBUG
extension AppContainer {

  static var processArgumentsRequireInMemoryStore: Bool {
    UITestOverrides.fromProcessArguments.isActive
  }

}
#endif
