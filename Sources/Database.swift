// State stored in `DatabaseActor`.
// Private, non-sendable, cannot escape the `DatabaseActor` isolation.
final class DatabaseState {

  func functionSync() {
    let i = #isolation
    printIsolation(i)
  }

  func functionSync_isolated(isolation: isolated (any Actor)? = #isolation) {
    let i = #isolation
    printIsolation(i)
  }

  nonisolated(nonsending) func functionAsync() async {
    let i = #isolation
    printIsolation(i)
  }

  nonisolated(nonsending) func functionAsync_nonisolatedNonsending() async {
    let i = #isolation
    printIsolation(i)
  }

  @concurrent func functionAsync_concurrent() async {
    let i = #isolation
    printIsolation(i)
  }
}

actor DatabaseActor {

  let state = DatabaseState()

  func runSync(_ body: (DatabaseState) -> Void) {
    let i = #isolation
    printIsolation(i, indent: "  ")
    body(self.state)
  }

  func runAsync_nonisolatedNonsending(
    _ body: nonisolated(nonsending) (DatabaseState) async -> Void
  ) async {
    let i = #isolation
    printIsolation(i, indent: "  ")
    await body(self.state)
  }

  func runAsync_sending_nonisolatedNonsending(
    _ body: sending nonisolated(nonsending) (DatabaseState) async -> Void
  ) async {
    let i = #isolation
    printIsolation(i, indent: "  ")
    await body(self.state)
  }

  func runAsync_SendableIsolated(
    _ body: @Sendable (isolated (DatabaseActor)) async -> Void
  ) async {
    let i = #isolation
    printIsolation(i, indent: "  ")
    await body(self)
  }
}
