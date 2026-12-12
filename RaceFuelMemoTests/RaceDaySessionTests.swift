import XCTest
@testable import RaceFuelMemo

final class RaceDaySessionTests: XCTestCase {
    @MainActor
    func testRefreshingActivityUsesCurrentSessionAndDoesNotRestartIt() async {
        let suite = "RaceDaySessionTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let plan = RacePlan(name: "Race", raceDate: start, startTime: start, distanceKm: 10,
                            targetHours: 1, targetMinutes: 0, gelCount: 0)
        var session = RaceDaySession(plan: plan, pacePlanID: nil, now: start)
        session.pause(at: start.addingTimeInterval(90))
        defaults.set(try! JSONEncoder().encode(session), forKey: "raceDay.activeSession.v1")
        var calls: [(RaceDaySession, Bool)] = []
        let store = RaceDayStore(defaults: defaults) { session, allowStart in
            calls.append((session, allowStart))
            return nil
        }
        await store.refreshActivity()
        XCTAssertEqual(calls.count, 1)
        XCTAssertEqual(calls.first?.0, session)
        XCTAssertEqual(calls.first?.1, false)
    }

    func testPauseResumeAndFinishPreserveElapsedTime() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let plan = RacePlan(name: "Race", raceDate: start, startTime: start, distanceKm: 10,
                            targetHours: 1, targetMinutes: 0, gelCount: 0)
        var session = RaceDaySession(plan: plan, pacePlanID: nil, now: start)
        session.pause(at: start.addingTimeInterval(120))
        XCTAssertEqual(session.elapsed(at: start.addingTimeInterval(300)), 120)
        session.resume(at: start.addingTimeInterval(300))
        XCTAssertEqual(session.elapsed(at: start.addingTimeInterval(330)), 150)
        session.finish(at: start.addingTimeInterval(330))
        session.resume(at: start.addingTimeInterval(340))
        XCTAssertEqual(session.status, .finished)
        XCTAssertEqual(session.elapsed(at: start.addingTimeInterval(500)), 150)
    }

    func testBaseTargetWorksWhenOtherPacePlansExist() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let checkpoint = RaceCheckpoint(order: 0, name: "5km", distanceKm: 5)
        var plan = RacePlan(name: "Race", raceDate: start, startTime: start, distanceKm: 10,
                            targetHours: 1, targetMinutes: 0, gelCount: 0,
                            checkpoints: [checkpoint],
                            fuelingEvents: [RaceFuelingEvent(order: 0, name: "Gel", quantity: 1,
                                                            checkpointID: checkpoint.id)])
        let fast = RacePacePlan(order: 0, name: "A", targetSeconds: 3000)
        plan.pacePlans = [fast]
        plan.selectedPacePlanID = fast.id
        plan.normalizePacePlans()

        let base = RaceDaySession.planForSession(plan, pacePlanID: nil)
        XCTAssertNil(RaceCheckpointValidator.error(for: base))
        let session = RaceDaySession(plan: plan, pacePlanID: nil, now: start)
        XCTAssertEqual(session.next(.checkpoint, at: start)?.elapsedSeconds, 1800)
        XCTAssertEqual(session.next(.fueling, at: start)?.elapsedSeconds, 1800)
        XCTAssertEqual(plan.pacePlans.count, 1)
        XCTAssertEqual(plan.selectedPacePlanID, fast.id)
    }

    func testEventsUseSelectedPlanAndSurviveEncoding() throws {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let checkpoint = RaceCheckpoint(order: 0, name: "5km", distanceKm: 5,
                                        cutoffTime: start.addingTimeInterval(2400), kind: .cutoff)
        var plan = RacePlan(name: "Race", raceDate: start, startTime: start, distanceKm: 10,
                            targetHours: 1, targetMinutes: 0, gelCount: 0,
                            checkpoints: [checkpoint],
                            fuelingEvents: [RaceFuelingEvent(order: 0, name: "Gel", quantity: 1,
                                                            checkpointID: checkpoint.id)])
        let fast = RacePacePlan(order: 0, name: "A", targetSeconds: 3000)
        plan.pacePlans = [fast]
        plan.normalizePacePlans()
        let session = RaceDaySession(plan: plan, pacePlanID: fast.id, now: start)
        XCTAssertEqual(session.next(.checkpoint, at: start)?.elapsedSeconds, 1500)
        XCTAssertEqual(session.next(.fueling, at: start)?.elapsedSeconds, 1500)
        XCTAssertEqual(session.next(.cutoff, at: start)?.elapsedSeconds, 2400)
        let encoded = try JSONEncoder().encode(session)
        XCTAssertEqual(try JSONDecoder().decode(RaceDaySession.self, from: encoded), session)
        XCTAssertNil(session.next(.fueling, at: start.addingTimeInterval(1501)))
        var paused = session
        paused.pause(at: start.addingTimeInterval(10))
        XCTAssertNil(paused.next(.cutoff, at: start.addingTimeInterval(2401)))
        XCTAssertNotNil(paused.next(.fueling, at: start.addingTimeInterval(2401)))
        let runningNotifications = RaceDayNotifications.scheduledEvents(for: session, now: start)
        XCTAssertEqual(runningNotifications.map { $0.0.kind }, [.fueling, .cutoff])
        let pausedNotifications = RaceDayNotifications.scheduledEvents(for: paused, now: start.addingTimeInterval(20))
        XCTAssertEqual(pausedNotifications.map { $0.0.kind }, [.cutoff])
        XCTAssertEqual(pausedNotifications.first?.1, start.addingTimeInterval(2400))
    }
}
