import AppKit

// Check only the bundle installed by this job, even if another copy is open.
let expected = URL(fileURLWithPath: CommandLine.arguments[1]).resolvingSymlinksInPath()
let deadline = Date().addingTimeInterval(30)
while Date() < deadline {
    let apps = NSRunningApplication.runningApplications(withBundleIdentifier: "com.viasnake.agent")
    if let app = apps.first(where: { $0.bundleURL?.resolvingSymlinksInPath().path == expected.path }),
       app.isFinishedLaunching, !app.isTerminated {
        print("Launched \(expected.path) (pid \(app.processIdentifier))")
        app.terminate()
        exit(0)
    }
    RunLoop.current.run(until: Date().addingTimeInterval(0.5))
}
print("Agent did not finish launching within 30 seconds")
exit(1)
