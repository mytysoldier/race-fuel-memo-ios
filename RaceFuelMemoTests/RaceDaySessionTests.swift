import XCTest
@testable import RaceFuelMemo

final class RaceDaySessionTests: XCTestCase {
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
