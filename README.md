Ooo… this is an interesting problem. This is a bit of “wall of text” comment,  but it will explain why the OP code works on `actor` instances, but does not on the global actors. Yes, the type of the actor does matter in this case.

## Test code

I slightly modified OP problem, by adding `DatabaseState` that we provide to the consumers:

```swift
// State stored in `DatabaseActor`.
// Private, non-sendable, cannot escape the `DatabaseActor` isolation.
final class DatabaseState { … }

actor DatabaseActor {

  let state = DatabaseState()

  // Our goal is to make this work.
  func runOnThisActor(_ body: (DatabaseState) async -> Void) async {
    await body(self.state)
  }
}
```

The whole repository is available at [github.com/LiarPrincess/Swift-actor-run-method](https://github.com/LiarPrincess/Swift-actor-run-method). Tested on:
```
Swift version 6.3.2 (swift-6.3.2-RELEASE)
Target: x86_64-unknown-linux-gnu
```

## `nonisolated(nonsending)`

[quote="jamieQ"]
Is nonisolated(nonsending) on a function *parameter* mostly useless?
[/quote]

`nonisolated(nonsending)` is quite useful, as it means “run within the caller isolation” - in this case `DatabaseActor` is the caller.
The massive advantage is that the callers can capture their disconnected `non-Sendable` values and use them within the closure.

If we required the closure to be `@Sendable` then all of the arguments (including implicit captures like the `nonSendableArg`) would have to be `Sendable`.
In a way `@Sendable` closures are an anti-pattern, because they require everything to be `Sendable` which limits what our consumers can do.

```swift
// This is NOT marked as `Sendable`!
// I added a few methods to check which ones can be called from within the closure.
final class NonSendableArg {
  func functionSync() {}
  func functionSync_isolationArg(isolation: isolated (any Actor)? = #isolation) {}
  func functionAsync() async {}
  func functionAsync_isolationArg(isolation: isolated (any Actor)? = #isolation) async {}
  nonisolated(nonsending) func functionAsync_nonisolatedNonsending() async { }
  @concurrent func functionAsync_concurrent() async {}
}

actor DatabaseActor {
  // Without 'sending' the closure for now. I will get to that one later.
  func runAsync_nonisolatedNonsending(_ body: nonisolated(nonsending) (DatabaseState) async -> Void) async {
    await body(self.state)
  }
}

let db = DatabaseActor()
let nonSendableArg = NonSendableArg() // Disconnected, not a part of 'DatabaseActor' isolation.

await db.runAsync_nonisolatedNonsending { state in
  nonSendableArg.functionSync()
  nonSendableArg.functionSync_isolationArg()
  // await nonSendableArg.functionAsync() // 🟥 Compilation error
  await nonSendableArg.functionAsync_isolationArg()
  await nonSendableArg.functionAsync_nonisolatedNonsending()
  // await nonSendableArg.functionAsync_concurrent() // 🟥 Compilation error
}

// 🟥 Following will also not compile, as disconnected non-sendable value 'nonSendableArg'
// was send to 'db.runAsync_nonisolatedNonsending' and is no longer available in this isolation.
await nonSendableArg.functionAsync()
```

# `sending nonisolated(nonsending)`

[quote="jamieQ, post:8, topic:86649"]
I don't know if this actually helps with your problem, but you can to some extent "cut off" closure isolation inference like this by using `sending` or `@Sendable` in the type signature. For example:

```swift
actor DBActor {
  // yes, yes 'sending ... nonsending' is confusing...
  func run(_ work: sending nonisolated(nonsending) async () -> Void) async {
    await work()
  }
}
```
[/quote]


As far as I know this is the most correct answer, even though it looks like some eldrich invocation.
The reason why we need this are connected values - those that belong to a specific isolation context.
What happens depends on whether the value is `Sendable` or not:

```swift
final class SendableArg: Sendable { }
final class NonSendableArg { }

actor DatabaseActor {
  // Added 'sending'.
  func runAsync_sending_nonisolatedNonsending(
    _ body: sending nonisolated(nonsending) (DatabaseState) async -> Void
  ) async {
    await body(self.state)
  }
}

actor TEST_RUNNER {
  // Values connected to the `TEST_RUNNER` isolation
  private let sendableProperty = SendableArg()
  private let nonSendableProperty = NonSendableArg()

  func test_async() async {
    let db = DatabaseActor()
    let nonSendableArg = NonSendableArg()

    await db.runAsync_sending_nonisolatedNonsending { state in
      // 🟩 This is fine, as 'nonSendableArg' is disconnected.
      await nonSendableArg.operation()

      // 🟩 'sendableProperty' is 'Sendable', so we can send it to the 'DatabaseActor',
      // but the closure has to be marked as 'sending nonisolated(nonsending)'.
      await self.sendableProperty.functionAsync_nonisolatedNonsending()

      // 🟥 'nonSendableProperty' is not 'Sendable', so we can't send it to the 'DatabaseActor',
      // as then it would be available in 2 isolation contexts:
      // - TEST_RUNNER.nonSendableProperty - as a property
      // - DatabaseActor.runAsync_sending_nonisolatedNonsending - inside closure
      await self.nonSendableProperty.functionAsync_nonisolatedNonsending()
    }
  }
}
```

Reason why we need `sending` is that after accessing the connected value, the closure type is inferred to be
non-sendable `(DatabaseState) async -> ()` that belongs to the `TEST_RUNNER`.
We cannot pass a non-sendable value to another isolation:
- source: `TEST_RUNNER`
- destination: `DatabaseActor`
- value: non-sendable `(DatabaseState) async -> ()` closure

There are 2 solutions:
- mark the closure argument as `sending` in the `DatabaseActor` this will send the non-sendable closure to the `DatabaseActor`
- mark the closure as `@Sendable` in the client

To put is simply:
- `sending` is a part of the `DatabaseActor.run` signature meaning: move this non-sendable value from one isolation context to another
- `nonisolated(nonsending)` is the type of the closure we are sending


# Problem with the OP code

After all of this nonsense we finally get to the OP problem with `nonisolated(nonsending)` without `sending`.
Global actors (like `@MainActor`) are more viral than the custom defined `actors` like the `actor TEST_RUNNER` that I used above:
- global actors will always spread their isolation tentacles into the closure
- `actors` will only spread it only if they are used within the closure

```swift
actor DatabaseActor {
  // WITHOUT 'sending' the closure - the OP scenario.
  func runAsync_nonisolatedNonsending(_ body: nonisolated(nonsending) (DatabaseState) async -> Void) async {
    await body(self.state)
  }
}

@MainActor
func test_mainActor_virality() async {
  let db = DatabaseActor()
  // 🟥 This will not work!
  //
  // In the OP case this will compile, but because of the global actor virality
  // the closure will run on the '@MainActor'.
  //
  // In my case I specifically added the 'DatabaseState' to get the compilation error:
  // - non-sendable 'DatabaseState' belongs to the 'DatabaseActor'
  // - because of global actor virality the closure will try to run on the '@MainActor'
  await db.runAsync_nonisolatedNonsending { state in print("Hello") }
}

// The same code behaves differently on non-global actors.
actor TEST_RUNNER {
  // Connected to the `TEST_RUNNER` isolation.
  private let sendableProperty = SendableArg()

  func test_TEST_RUNNER_virality() async {
    let db = DatabaseActor()

    // 🟩 Works - we are not using any of the connected values
    await db.runAsync_nonisolatedNonsending { state in
      let i = #isolation
      print(i)  // Optional(swift_actor_testing.DatabaseActor)
    }

    // 🟥 Will not compile - we are using connected 'sendableProperty' value
    // |- error: sending value of non-Sendable type '(DatabaseState) async -> ()' risks causing data races [#SendingRisksDataRace]
    // `- note: sending 'self'-isolated value of non-Sendable type '(DatabaseState) async -> ()' to actor-isolated instance method 'runAsync_nonisolatedNonsending' risks causing races in between 'self'-isolated and actor-isolated uses
    await db.runAsync_nonisolatedNonsending { state in
      self.sendableProperty.functionSync()
    }
  }
}
```











## `@Sendable + isolated (any Actor)?`

Another option is to mark the closure as `@Sendable`, but this will not work:
- It is not possible to pass the non sendable `DatabaseState` argument to the closure - it is stored on the `DatabaseActor` and cannot leave its isolation context.
- Closure would run on the `@MainActor`. The end result would be that we switch to `DatabaseActor` which goes back to the `@MainActor` to call the closure. This is the OP problem.

We can fix this by adding the `isolated (DatabaseActor)` argument to the closure:

```swift
actor DatabaseActor {
  func runAsync_SendableIsolated(
    _ body: @Sendable (isolated (DatabaseActor)) async -> Void
  ) async {
    await body(self)
  }
}

actor TEST_RUNNER {
  func test_async() async {
    let db = DatabaseActor()

    await db.runAsync_SendableIsolated { dbActor in
      // We can access the state here, as we are on the 'DatabaseActor'.
      let state = dbActor.state
    }
  }
}
```

This is worse than `sending nonisolated(nonsending)`, as `@Sendable` closure prevents us from using non sendable values in the closure. The upside is that it can be used on older Swift versions - as far as I know `sending nonisolated(nonsending)` requires Swift 6.2+.
