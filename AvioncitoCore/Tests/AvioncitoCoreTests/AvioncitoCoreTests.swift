import XCTest
@testable import AvioncitoCore

final class AvioncitoCoreTests: XCTestCase {
    private func rooms() throws -> [Room] { try LevelFile.rooms(from: LevelFile.builtIn) }

    private func fly(_ room: Room, seconds: Double = 60, frame: Double = 1.0 / 60) -> (Flight, [Flight.Event]) {
        var flight = Flight(room: room), pilot = Pilot(), events: [Flight.Event] = []
        while flight.status == .flying, flight.time < seconds {
            events += flight.advance(by: frame, controls: pilot.controls(for: flight))
        }
        return (flight, events)
    }

    func testEveryRoomCanBeFinished() throws {
        for room in try rooms() {
            let (flight, _) = fly(room)
            XCTAssertEqual(flight.status, .escaped, "\(room.id) ended at \(flight.position), t=\(flight.time)")
        }
    }

    func testDoingNothingCrashes() throws {
        // The first room holds the plane up until the player is ready.
        for room in try rooms().dropFirst() {
            var flight = Flight(room: room), events: [Flight.Event] = []
            for _ in 0..<1200 { events += flight.advance(by: 1.0 / 60, controls: Controls()) }
            XCTAssertEqual(flight.status, .crashed, room.id)
            XCTAssertEqual(events.last, .crashed)
        }
    }

    func testTheFirstRoomWaitsForThePlayer() throws {
        var flight = Flight(room: try rooms()[0])
        for _ in 0..<1200 { _ = flight.advance(by: 1.0 / 60, controls: Controls()) }
        XCTAssertEqual(flight.status, .flying)
    }

    /// Tilting fully to the right must not solve the rooms that teach something.
    func testHoldingRightIsNotEnough() throws {
        var previous: Flight?
        for (i, room) in try rooms().enumerated() {
            var pilot = Pilot(), held = previous.map { Flight(room: room, continuing: $0) } ?? Flight(room: room), good = held
            while good.status == .flying { _ = good.advance(by: 1.0 / 60, controls: pilot.controls(for: good)) }
            for _ in 0..<1800 { _ = held.advance(by: 1.0 / 60, controls: Controls(lean: 1)) }
            XCTAssertEqual(held.status == .escaped, i < 2, room.id)
            previous = good
        }
    }

    func testRoomsStartClearAndStayInBounds() throws {
        for room in try rooms() {
            for o in room.obstacles {
                XCTAssertFalse(o.hits(room.start, radius: Flight.radius, at: 0), room.id)
            }
            for p in room.dew + [room.spark, room.instrument].compactMap({ $0 }) {
                XCTAssertTrue((0...room.width).contains(p.x) && (0...room.height).contains(p.y), room.id)
                XCTAssertFalse(room.obstacles.contains { $0.sway == nil && $0.hits(p, radius: 0, at: 0) }, room.id)
            }
            XCTAssertEqual(room.exit.needsSpark, room.spark != nil && room.instrument != nil, room.id)
        }
    }

    func testResultDoesNotDependOnFrameRate() throws {
        let room = try rooms()[0]
        var slow = Flight(room: room), fast = Flight(room: room)
        let lean = Controls(lean: 0.4)
        for _ in 0..<30 { _ = slow.advance(by: 1.0 / 30, controls: lean) }
        for _ in 0..<120 { _ = fast.advance(by: 1.0 / 120, controls: lean) }
        XCTAssertEqual(slow.position.x, fast.position.x, accuracy: 0.05)
        XCTAssertEqual(slow.position.y, fast.position.y, accuracy: 0.05)
    }

    func testDivingFallsFaster() throws {
        let room = try rooms()[1]
        var glide = Flight(room: room), dive = Flight(room: room)
        for _ in 0..<60 {
            _ = glide.advance(by: 1.0 / 60, controls: Controls())
            _ = dive.advance(by: 1.0 / 60, controls: Controls(dive: true))
        }
        XCTAssertLessThan(dive.position.y, glide.position.y - 1)
    }

    func testLockedExitHoldsUntilInstrumentIsLit() throws {
        var room = try rooms()[0]
        room.exit.needsSpark = true
        XCTAssertNotEqual(fly(room).0.status, .escaped)
        let spark = try XCTUnwrap(rooms().first { $0.exit.needsSpark })
        XCTAssertTrue(fly(spark).1.contains(.instrumentLit))
    }

    func testSessionWinsThroughAllRooms() throws {
        var session = Session(rooms: try rooms()), pilot = Pilot(), frames = 0
        while !session.isOver, frames < 20_000 {
            frames += 1
            _ = session.advance(by: 1.0 / 60, controls: pilot.controls(for: session.flight))
            if session.flight.status != .flying { session.proceed(); pilot = Pilot() }
        }
        XCTAssertTrue(session.isWon)
        XCTAssertEqual(session.lives, Session.livesPerRun)
        XCTAssertEqual(session.score, 1000 + 10 * session.deliveredDew.values.reduce(0, +))
    }

    func testCrossingARoomKeepsHeightAndSpeed() throws {
        var session = Session(rooms: try rooms()), pilot = Pilot()
        while session.flight.status == .flying {
            _ = session.advance(by: 1.0 / 60, controls: pilot.controls(for: session.flight))
        }
        let before = session.flight
        session.proceed()
        XCTAssertEqual(session.roomIndex, 1)
        XCTAssertEqual(session.flight.position.y, before.position.y)
        XCTAssertEqual(session.flight.velocity, before.velocity)
        XCTAssertEqual(before.position.x, before.room.width, accuracy: 0.05)
    }

    func testArcOnlyHurtsWhileLive() throws {
        let arc = try XCTUnwrap(rooms().flatMap(\.obstacles).first { $0.pulse != nil })
        let pulse = try XCTUnwrap(arc.pulse), p = Vec2(arc.x, arc.y)
        XCTAssertTrue(arc.hits(p, radius: Flight.radius, at: pulse.period * pulse.duty * 0.5))
        XCTAssertFalse(arc.hits(p, radius: Flight.radius, at: pulse.period * (pulse.duty + 0.01)))
    }

    func testThreeCrashesEndTheRun() throws {
        var session = Session(rooms: try rooms(), startAt: 1), frames = 0
        while !session.isOver, frames < 20_000 {
            frames += 1
            _ = session.advance(by: 1.0 / 60, controls: Controls(dive: true))
            session.proceed()
        }
        XCTAssertEqual(session.lives, 0)
        XCTAssertFalse(session.isWon)
        XCTAssertEqual(session.score, 0)
    }

    func testShakeFadesAndCanBeTurnedOff() {
        var shake = Shake()
        shake.hit(5)
        XCTAssertEqual(shake.trauma, 1)
        for _ in 0..<120 { _ = shake.advance(by: 1.0 / 60) }
        XCTAssertEqual(shake.advance(by: 0.01), Shake.Offset())
        var off = Shake(intensity: 0)
        off.hit(1)
        let offset = off.advance(by: 0.05)
        XCTAssertEqual(abs(offset.x) + abs(offset.y) + abs(offset.roll), 0)
    }

    private func problems(_ change: (String) -> String) throws -> [String] {
        let text = change(String(decoding: try LevelFile.builtIn, as: UTF8.self))
        do { _ = try LevelFile.rooms(from: Data(text.utf8)) } catch let error as LevelFile.Invalid { return error.problems }
        return []
    }

    func testMovingAnElementInTheFileMovesItInTheRoom() throws {
        let text = String(decoding: try LevelFile.builtIn, as: UTF8.self)
            .replacingOccurrences(of: #""id": "C2", "type": "candle", "x": 8.3"#, with: #""id": "C2", "type": "candle", "x": 6.9"#)
        let room = try LevelFile.rooms(from: Data(text.utf8))[2]
        XCTAssertTrue(room.obstacles.contains { $0.kind == .candle && $0.x == 6.9 })
        XCTAssertTrue(room.lifts.contains { $0.kind == .candle && $0.x == 6.9 }, "The warm air moves with the candle")
    }

    func testMistakesSayWhereTheyAre() throws {
        XCTAssertEqual(try problems { $0.replacingOccurrences(of: #""A1", "type": "lamp", "x": 1.5"#, with: #""A1", "type": "lamp", "x": 99"#) },
                       ["Vestibule A1 (lamp): \"x\" is 99.0, but must be between 0.0 and 16.0"])
        XCTAssertTrue(try problems { $0.replacingOccurrences(of: #""A1", "type": "lamp""#, with: #""A1", "type": "lmap""#) }[0].hasPrefix("Vestibule A1: \"type\" is \"lmap\""))
        XCTAssertTrue(try problems { $0.replacingOccurrences(of: #""id": "A2""#, with: #""id": "A1""#) }.contains("File: two elements have the id \"A1\""))
        XCTAssertTrue(try problems { $0.replacingOccurrences(of: #""strength": 3.4"#, with: #""strenght": 3.4"#) }.contains { $0.contains("needs \"strength\"") })
        XCTAssertTrue(try problems { String($0.dropLast(4)) }[0].hasPrefix("This is not valid JSON"))
        XCTAssertTrue(try problems { $0.replacingOccurrences(of: #""type": "spark""#, with: #""type": "dew""#) }.contains { $0.contains("needs a \"spark\"") })
    }

    func testFreeRetriesAndPracticeKeepEveryPlane() throws {
        let rooms = try rooms()
        for var session in [Session(rooms: rooms), Session(rooms: rooms, startAt: 4, practice: true)] {
            for _ in 0..<3000 {
                _ = session.advance(by: 1.0 / 60, controls: Controls(lean: -1, dive: true))
                session.proceed()
            }
            XCTAssertGreaterThan(session.crashesHere, 3)
            XCTAssertEqual(session.lives, Session.livesPerRun)
        }
    }

    func testPracticeEndsAfterItsRoomWithoutPoints() throws {
        var session = Session(rooms: try rooms(), startAt: 3, practice: true), pilot = Pilot()
        while !session.isOver, session.flight.time < 60 {
            _ = session.advance(by: 1.0 / 60, controls: pilot.controls(for: session.flight))
            session.proceed()
        }
        XCTAssertTrue(session.isWon)
        XCTAssertEqual(session.score, 0)
        XCTAssertEqual(session.roomIndex, 3)
    }

    func testDewLeftBehindIsListed() throws {
        var session = Session(rooms: try rooms(), startAt: 2), pilot = Pilot()
        while session.roomIndex == 2 {
            _ = session.advance(by: 1.0 / 60, controls: pilot.controls(for: session.flight))
            session.proceed()
        }
        XCTAssertEqual(session.dewLeftBehind.map(\.room), [2])
        XCTAssertEqual(session.dewLeftBehind.first?.count, 2)
    }

    func testArcWarnsBeforeItChanges() throws {
        let arc = try XCTUnwrap(rooms().flatMap(\.obstacles).first { $0.kind == .arc }), pulse = try XCTUnwrap(arc.pulse)
        let stop = pulse.period * pulse.duty
        XCTAssertEqual(arc.cue(at: stop - 0.6), .live)
        guard case .ending = arc.cue(at: stop - 0.1) else { return XCTFail("No warning before it stops") }
        XCTAssertTrue(arc.isLive(at: stop - 0.1), "It still hurts while it is seen")
        XCTAssertEqual(arc.cue(at: stop + 0.1), .quiet)
        guard case .charging = arc.cue(at: pulse.period - 0.1) else { return XCTFail("No warning before it strikes") }
    }

    /// Flies with fixed controls for a while and returns every hint in the order it came.
    private func hints(_ session: inout Session, _ guide: inout Guide, _ lean: Double, seconds: Double) -> (hints: [Guide.Hint], braked: Bool) {
        var seen: [Guide.Hint] = [], braked = false
        for _ in 0..<Int(seconds * 60) {
            _ = session.advance(by: 1.0 / 60, controls: Controls(lean: lean))
            if guide.advance(by: 1.0 / 60, controls: Controls(lean: lean), session: session) { braked = true }
            if let hint = guide.hint, hint != seen.last { seen.append(hint) }
        }
        return (seen, braked)
    }

    func testGuideFollowsTheGestures() throws {
        var session = Session(rooms: try rooms()), guide = Guide(teachSteering: true)
        XCTAssertEqual(hints(&session, &guide, 0, seconds: 1).hints, [.center, .right])
        XCTAssertEqual(guide.replays, 0)
        _ = hints(&session, &guide, 0, seconds: 2)
        XCTAssertEqual(guide.replays, 1, "Shown again after two seconds without moving")
        XCTAssertEqual(hints(&session, &guide, 1, seconds: 1.7).hints, [.right, .level])
        let last = hints(&session, &guide, 0, seconds: 1.5)
        XCTAssertTrue(last.braked)
        XCTAssertTrue(guide.hasLearned)
        XCTAssertNil(guide.hint)
    }

    func testGuideSkipsTheCentreAfterATiltedTakeOffAndCanBeOff() throws {
        var session = Session(rooms: try rooms()), guide = Guide(teachSteering: true)
        XCTAssertEqual(hints(&session, &guide, 1, seconds: 0.3).hints, [.right])
        session = Session(rooms: try rooms())
        guide = Guide(teachSteering: false)
        XCTAssertEqual(hints(&session, &guide, 1, seconds: 2).hints, [])
    }

    func testGuideShowsDivingAfterTwoCrashes() throws {
        // Two falls to the floor: dropping sooner is the last thing to suggest.
        var session = Session(rooms: try rooms(), startAt: 1, practice: true), guide = Guide(teachSteering: false)
        crashTwice(&session, lean: 0)
        XCTAssertEqual(hints(&session, &guide, 0, seconds: 0.1).hints, [])

        // Two crashes into the hanging basket.
        var room = try rooms()[1]
        room.start = Vec2(9.5, 7)
        session = Session(rooms: [room], practice: true)
        crashTwice(&session, lean: 1)
        XCTAssertEqual(hints(&session, &guide, 0, seconds: 0.1).hints, [.dive])
        _ = guide.advance(by: 1.0 / 60, controls: Controls(dive: true), session: session)
        XCTAssertNil(guide.hint)
    }

    private func crashTwice(_ session: inout Session, lean: Double) {
        while session.crashesHere < 2 {
            _ = session.advance(by: 1.0 / 60, controls: Controls(lean: lean))
            session.proceed()
        }
    }

    func testGuidePointsAtTheSparkThenTheInstrument() throws {
        var session = Session(rooms: try rooms(), startAt: 3), guide = Guide(teachSteering: false), pilot = Pilot(), seen: [Guide.Hint] = []
        while session.roomIndex == 3 {
            let controls = pilot.controls(for: session.flight)
            _ = session.advance(by: 1.0 / 60, controls: controls)
            _ = guide.advance(by: 1.0 / 60, controls: controls, session: session)
            if let hint = guide.hint, hint != seen.last { seen.append(hint) }
            session.proceed()
        }
        XCTAssertEqual(seen, [.findSpark(1), .carrySpark(1)])
    }
}
