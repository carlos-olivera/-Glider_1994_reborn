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
        for room in try rooms() {
            var flight = Flight(room: room), events: [Flight.Event] = []
            for _ in 0..<1200 { events += flight.advance(by: 1.0 / 60, controls: Controls()) }
            XCTAssertEqual(flight.status, .crashed, room.id)
            XCTAssertEqual(events.last, .crashed)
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
        let room = try rooms()[0]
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
        XCTAssertGreaterThanOrEqual(session.score, 350)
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
        var session = Session(rooms: try rooms()), frames = 0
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
            .replacingOccurrences(of: #""id": "B5", "type": "candle", "x": 7.2"#, with: #""id": "B5", "type": "candle", "x": 6.9"#)
        let room = try LevelFile.rooms(from: Data(text.utf8))[1]
        XCTAssertTrue(room.obstacles.contains { $0.kind == .candle && $0.x == 6.9 })
        XCTAssertTrue(room.lifts.contains { $0.kind == .candle && $0.x == 6.9 }, "The warm air moves with the candle")
    }

    func testMistakesSayWhereTheyAre() throws {
        XCTAssertEqual(try problems { $0.replacingOccurrences(of: #""A1", "type": "lamp", "x": 4"#, with: #""A1", "type": "lamp", "x": 99"#) },
                       ["Vestibule A1 (lamp): \"x\" is 99.0, but must be between 0.0 and 16.0"])
        XCTAssertTrue(try problems { $0.replacingOccurrences(of: #""A1", "type": "lamp""#, with: #""A1", "type": "lmap""#) }[0].hasPrefix("Vestibule A1: \"type\" is \"lmap\""))
        XCTAssertTrue(try problems { $0.replacingOccurrences(of: #""id": "A2""#, with: #""id": "A1""#) }.contains("File: two elements have the id \"A1\""))
        XCTAssertTrue(try problems { $0.replacingOccurrences(of: #""strength": 3.4"#, with: #""strenght": 3.4"#) }.contains { $0.contains("needs \"strength\"") })
        XCTAssertTrue(try problems { String($0.dropLast(4)) }[0].hasPrefix("This is not valid JSON"))
        XCTAssertTrue(try problems { $0.replacingOccurrences(of: #""type": "spark""#, with: #""type": "dew""#) }.contains { $0.contains("needs a \"spark\"") })
    }
}
