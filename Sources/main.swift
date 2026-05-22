// Wrapper isolation.
// It should not appear in `Database.run`.
actor TEST_RUNNER {

  // Values connected to the `TEST_RUNNER` isolation
  private let sendableProperty = SendableArg()
  private let nonSendableProperty = NonSendableArg()

  func test_async() async {
    print("Passing async closure")
    let db = DatabaseActor()
    let sendableArg = SendableArg()
    let nonSendableArg = NonSendableArg()
    let actorArg = ActorArg()

    // await db.runAsync_nonisolatedNonsending { state in
    // await db.runAsync_sending_nonisolatedNonsending { state in
    await db.runAsync_SendableIsolated { dbActor in
      let state = dbActor.state

      print("  Function")
      functionSync()
      functionSync_isolationArg()
      await functionAsync()
      await functionAsync_isolationArg()
      await functionAsync_nonisolatedNonsending()
      await functionAsync_concurrent()

      print("  DatabaseState")
      state.functionSync()
      state.functionSync_isolated()
      await state.functionAsync()
      await state.functionAsync_nonisolatedNonsending()
      // await state.functionAsync_concurrent() // Compilation error

      print("  SendableArg")
      sendableArg.functionSync()
      sendableArg.functionSync_isolationArg()
      await sendableArg.functionAsync()
      await sendableArg.functionAsync_isolationArg()
      await sendableArg.functionAsync_nonisolatedNonsending()
      await sendableArg.functionAsync_concurrent()

      // TODO: This is where `sendng` is required
      print("  SendableProperty - connected to TEST_RUNNER")
      self.sendableProperty.functionSync()
      self.sendableProperty.functionSync_isolationArg()
      await self.sendableProperty.functionAsync()
      await self.sendableProperty.functionAsync_isolationArg()
      await self.sendableProperty.functionAsync_nonisolatedNonsending()
      await self.sendableProperty.functionAsync_concurrent()

      // print("  NonSendableArg")
      // nonSendableArg.functionSync()
      // nonSendableArg.functionSync_isolationArg()
      // await nonSendableArg.functionAsync() // Compilation error
      // await nonSendableArg.functionAsync_isolationArg()
      // await nonSendableArg.functionAsync_nonisolatedNonsending()
      // await nonSendableArg.functionAsync_concurrent() // Compilation error

      // print("  NonSendableProperty")
      // self.nonSendableProperty.functionSync()
      // self.nonSendableProperty.functionSync_isolationArg()
      // await self.nonSendableProperty.functionAsync() // Compilation error
      // await self.nonSendableProperty.functionAsync_isolationArg()
      // await self.nonSendableProperty.functionAsync_nonisolatedNonsending()
      // await self.nonSendableProperty.functionAsync_concurrent() // Compilation error

      print("  ActorArg")
      await actorArg.functionIsolated()
      actorArg.functionIsolated_isolationArg()
      await actorArg.functionIsolated_nonisolatedNonsending()
      await actorArg.functionIsolated_concurrent()
      actorArg.functionNonisolated()
      await actorArg.functionNonisolated_nonsending()
      await actorArg.functionNonisolated_concurrent()
      print()
    }

    // Following line will not compile.
    // Disconnected value 'nonSendableArg' was send to 'db.runOnThisActor'
    // and is no longer available in this isolation.
    // await nonSendableArg.functionAsync()

    /*
    Passing async closure
      runAsync(_:): DatabaseActor
      Function
        functionSync(): nil
        functionSync_isolationArg(isolation:): DatabaseActor
        functionAsync(): nil
        functionAsync_isolationArg(isolation:): DatabaseActor
        functionAsync_nonisolatedNonsending(): DatabaseActor
        functionAsync_concurrent(): nil
      DatabaseState
        functionSync(): nil
        functionSync_isolated(isolation:): DatabaseActor
        functionAsync(): DatabaseActor
        functionAsync_nonisolatedNonsending(): DatabaseActor
      SendableArg
        functionSync(): nil
        functionSync_isolationArg(isolation:): DatabaseActor
        functionAsync(): nil
        functionAsync_isolationArg(isolation:): DatabaseActor
        functionAsync_nonisolatedNonsending(): DatabaseActor
        functionAsync_concurrent(): nil
      NonSendableArg
        functionSync(): nil
        functionSync_isolationArg(isolation:): DatabaseActor
        functionAsync_isolationArg(isolation:): DatabaseActor
        functionAsync_nonisolatedNonsending(): DatabaseActor
      ActorArg
        functionIsolated(): ActorArg
        functionIsolated_isolationArg(isolation:): DatabaseActor
        functionIsolated_nonisolatedNonsending(): DatabaseActor
        functionIsolated_concurrent(): nil
        functionNonisolated(): nil
        functionNonisolated_nonsending(): DatabaseActor
        functionNonisolated_concurrent(): nil
*/
  }

  // MARK: Actor - virality

  func test_virality() async {
    let db = DatabaseActor()

    // 🟩 Works
    await db.runAsync_nonisolatedNonsending { state in
      let i = #isolation
      print(i)  // Optional(swift_actor_testing.DatabaseActor)
    }

    // 🟥 Will not compile
    // |- error: sending value of non-Sendable type '(DatabaseState) async -> ()' risks causing data races [#SendingRisksDataRace]
    // `- note: sending 'self'-isolated value of non-Sendable type '(DatabaseState) async -> ()' to actor-isolated instance method 'runAsync_nonisolatedNonsending' risks causing races in between 'self'-isolated and actor-isolated uses
    // await db.runAsync_nonisolatedNonsending { state in
    //   self.sendableProperty.functionSync()
    // }
  }

  // MARK: Actor - other

  func test_arguments() async {
    print("Arguments")
    let sendableArg = SendableArg()
    let nonSendableArg = NonSendableArg()
    let actorArg = ActorArg()

    print("  Function")
    functionSync()  // nil
    functionSync_isolationArg()  // TEST_RUNNER
    await functionAsync()  // nil
    await functionAsync_isolationArg()  // TEST_RUNNER
    await functionAsync_nonisolatedNonsending()  // TEST_RUNNER
    await functionAsync_concurrent()  // nil

    print("  SendableArg")
    sendableArg.functionSync()  //  nil
    sendableArg.functionSync_isolationArg()  //  TEST_RUNNER
    await sendableArg.functionAsync()  //  nil
    await sendableArg.functionAsync_isolationArg()  // TEST_RUNNER
    await sendableArg.functionAsync_nonisolatedNonsending()  //  TEST_RUNNER
    await sendableArg.functionAsync_concurrent()  //  nil

    print("  NonSendableArg")
    nonSendableArg.functionSync()  // nil
    nonSendableArg.functionSync_isolationArg()  // TEST_RUNNER
    // await nonSendableArg.functionAsync()// Compilation error
    await nonSendableArg.functionAsync_isolationArg()  // TEST_RUNNER
    await nonSendableArg.functionAsync_nonisolatedNonsending()  // TEST_RUNNER
    // await nonSendableArg.functionAsync_concurrent() // Compilation error

    print("  ActorArg")
    await actorArg.functionIsolated()  // ActorArg
    actorArg.functionIsolated_isolationArg()  // TEST_RUNNER, No await needed
    await actorArg.functionIsolated_nonisolatedNonsending()  // TEST_RUNNER
    await actorArg.functionIsolated_concurrent()  // nil
    actorArg.functionNonisolated()  // nil, No await needed
    await actorArg.functionNonisolated_nonsending()  // TEST_RUNNER
    await actorArg.functionNonisolated_concurrent()  // nil
  }

  func test_sync() async {
    print("Passing sync closure")
    let db = DatabaseActor()
    let sendableArg = SendableArg()
    let nonSendableArg = NonSendableArg()
    let actorArg = ActorArg()

    await db.runSync { state in
      // DatabaseActor.runSync(_:) // DatabaseActor

      print("  Function")
      functionSync()  // nil
      functionSync_isolationArg()  // nil
      // await functionAsync()
      // await functionAsync_isolationArg()
      // await functionAsync_nonisolatedNonsending()
      // await functionAsync_concurrent()

      print("  DatabaseState")
      state.functionSync()
      state.functionSync_isolated()
      // await state.functionAsync()
      // await state.functionAsync_nonisolatedNonsending()
      // await state.functionAsync_concurrent()

      print("  SendableArg")
      sendableArg.functionSync()  // nil
      sendableArg.functionSync_isolationArg()  // nil
      // await sendableArg.functionAsync()
      // await sendableArg.functionAsync_isolationArg()
      // await sendableArg.functionAsync_nonisolatedNonsending()
      // await sendableArg.functionAsync_concurrent()

      print("  NonSendableArg")
      nonSendableArg.functionSync()  // nil
      nonSendableArg.functionSync_isolationArg()  // nil
      // await nonSendableArg.functionAsync()// Compilation error
      // await nonSendableArg.functionAsync_isolationArg()
      // await nonSendableArg.functionAsync_nonisolatedNonsending()
      // await nonSendableArg.functionAsync_concurrent() // Compilation error

      print("  ActorArg")
      // await actorArg.functionIsolated()
      actorArg.functionIsolated_isolationArg()  // nil
      // await actorArg.functionIsolated_nonisolatedNonsending()
      // await actorArg.functionIsolated_concurrent()
      actorArg.functionNonisolated()  // nil
      // await actorArg.functionNonisolated_nonsending()
      // await actorArg.functionNonisolated_concurrent()
      print()
    }
  }
}

// MARK: Global - virality

@MainActor
func test_mainActor_virality() async {
  // Will not compile
  // let db = DatabaseActor()
  // await db.runAsync_nonisolatedNonsending { state in
  //   let i = #isolation
  //   print(i)  // Optional(swift_actor_testing.DatabaseActor)
  // }
}

// MARK: Global

@MainActor
func test_mainActor() async {
  print("@MainActor")
  let sendableArg = SendableArg()
  let nonSendableArg = NonSendableArg()
  let actorArg = ActorArg()

  print("  Function")
  functionSync()
  functionSync_isolationArg()
  await functionAsync()
  await functionAsync_isolationArg()
  await functionAsync_nonisolatedNonsending()
  await functionAsync_concurrent()

  print("  SendableArg")
  sendableArg.functionSync()
  sendableArg.functionSync_isolationArg()
  await sendableArg.functionAsync()
  await sendableArg.functionAsync_isolationArg()
  await sendableArg.functionAsync_nonisolatedNonsending()
  await sendableArg.functionAsync_concurrent()

  print("  NonSendableArg")
  nonSendableArg.functionSync()
  nonSendableArg.functionSync_isolationArg()
  // await nonSendableArg.functionAsync()// Compilation error
  await nonSendableArg.functionAsync_isolationArg()
  await nonSendableArg.functionAsync_nonisolatedNonsending()
  // await nonSendableArg.functionAsync_concurrent() // Compilation error

  print("  ActorArg")
  await actorArg.functionIsolated()
  actorArg.functionIsolated_isolationArg()
  await actorArg.functionIsolated_nonisolatedNonsending()
  await actorArg.functionIsolated_concurrent()
  actorArg.functionNonisolated()
  await actorArg.functionNonisolated_nonsending()
  await actorArg.functionNonisolated_concurrent()
  print()
}

// MARK: Main

let runner = TEST_RUNNER()
// await runner.test_arguments()
// await runner.test_sync()
await runner.test_async()
// await test_mainActor()

// await test_mainActor_virality()
// await runner.test_virality()
