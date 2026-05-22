func printIsolation(
  _ isolation: (any Actor)?,
  comment: String = "",
  indent: String = "    ",
  _ fn: StaticString = #function,
) {
  if let isolation {
    let s = String(describing: isolation)
    let minified = s.replacing("swift_actor_testing.", with: "")
    Swift.print("\(indent)\(fn): \(minified) \(comment)")
    // Swift.print("\(indent)\(minified) \(comment)")
  } else {
    Swift.print("\(indent)\(fn): nil \(comment)")
    // Swift.print("\(indent)nil \(comment)")
  }
}

// MARK: Functions

func functionSync() {
  let i = #isolation
  printIsolation(i)
}

func functionSync_isolationArg(isolation: isolated (any Actor)? = #isolation) {
  let i = #isolation
  printIsolation(i)
}

func functionAsync() async {
  let i = #isolation
  printIsolation(i)
}

func functionAsync_isolationArg(isolation: isolated (any Actor)? = #isolation) async {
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

// MARK: SendableArg

final class SendableArg: Sendable {
  func functionSync() {
    let i = #isolation
    printIsolation(i)
  }

  func functionSync_isolationArg(isolation: isolated (any Actor)? = #isolation) {
    let i = #isolation
    printIsolation(i)
  }

  func functionAsync() async {
    let i = #isolation
    printIsolation(i)
  }

  func functionAsync_isolationArg(isolation: isolated (any Actor)? = #isolation) async {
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

// MARK: NonSendableArg

final class NonSendableArg {
  func functionSync() {
    let i = #isolation
    printIsolation(i)
  }

  func functionSync_isolationArg(isolation: isolated (any Actor)? = #isolation) {
    let i = #isolation
    printIsolation(i)
  }

  func functionAsync() async {
    let i = #isolation
    printIsolation(i)
  }

  func functionAsync_isolationArg(isolation: isolated (any Actor)? = #isolation) async {
    let i = #isolation
    printIsolation(i)
  }

  nonisolated(nonsending) func functionAsync_nonisolatedNonsending() async {
    let i = #isolation
    printIsolation(i)
  }

  // Calling this in any isolation should result in compilation error:
  // sending 'self.nonSendableArg' risks causing data races
  //
  // It is fine to call this when NOT in any isolation context,
  // in which case it will print: NonSendableArg [ASYNC-concurrent]: nil
  @concurrent func functionAsync_concurrent() async {
    let i = #isolation
    printIsolation(i)
  }
}

// MARK: ActorArg

actor ActorArg {

  // Isolated

  func functionIsolated() {
    let i = #isolation
    printIsolation(i)
  }

  func functionIsolated_isolationArg(isolation: isolated (any Actor)? = #isolation) {
    let i = #isolation
    printIsolation(i)
  }

  nonisolated(nonsending) func functionIsolated_nonisolatedNonsending() async {
    let i = #isolation
    printIsolation(i)
  }

  @concurrent func functionIsolated_concurrent() async {
    let i = #isolation
    printIsolation(i)
  }

  // Nonisolated

  nonisolated func functionNonisolated() {
    let i = #isolation
    printIsolation(i)
  }

  // error: instance method with 'isolated' parameter cannot be 'nonisolated'
  // nonisolated func functionNonisolated_isolationArg(isolation: isolated (any Actor)? = #isolation) {
  //   let i = #isolation
  //   printIsolation(i)
  // }

  nonisolated(nonsending) func functionNonisolated_nonsending() async {
    let i = #isolation
    printIsolation(i)
  }

  @concurrent nonisolated func functionNonisolated_concurrent() async {
    let i = #isolation
    printIsolation(i)
  }
}
