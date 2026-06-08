
import SwiftData

enum GazerMigrationPlan: SchemaMigrationPlan {

  static var schemas: [any VersionedSchema.Type] {
    [GazerSchemaV1.self]
  }

  static var stages: [MigrationStage] {
    []
  }

}
