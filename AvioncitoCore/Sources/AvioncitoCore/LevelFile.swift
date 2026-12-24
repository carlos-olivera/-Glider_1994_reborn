import Foundation

/// Reads a level file. LEVELS.md explains the format to people who write one.
///
/// Every problem is collected and says where it is, so that a file can be fixed in one go.
public enum LevelFile {
    public struct Invalid: Error, Equatable, CustomStringConvertible {
        public let problems: [String]
        public var description: String { problems.joined(separator: "\n") }
    }

    /// The levels that come with the game.
    public static var builtIn: Data {
        get throws {
            guard let url = Bundle.module.url(forResource: "levels", withExtension: "json") else { throw CocoaError(.fileNoSuchFile) }
            return try Data(contentsOf: url)
        }
    }

    public static func rooms(from data: Data) throws -> [Room] {
        let json: Any
        do { json = try JSONSerialization.jsonObject(with: data) } catch {
            let detail = (error as NSError).userInfo["NSDebugDescription"] as? String
            throw Invalid(problems: ["This is not valid JSON. " + (detail ?? "Look for a missing comma, quote or bracket.")])
        }
        let log = Log()
        let file = Reader(json, at: "File", log)
        file.allow(["format", "rooms"])
        if let format = file.number("format"), format != 1 { file.report("\"format\" must be 1") }
        let list = file.list("rooms") ?? []
        if list.isEmpty { file.report("needs at least one room in \"rooms\"") }
        let rooms = list.enumerated().compactMap { i, json in room(Reader(json, at: "Room \(i + 1)", log)) }
        for id in repeated(rooms.map(\.id)) { file.report("two rooms have the id \"\(id)\"") }
        for id in repeated(log.elementIDs) { file.report("two elements have the id \"\(id)\"") }
        guard log.problems.isEmpty else { throw Invalid(problems: log.problems) }
        return rooms
    }

    // MARK: Rooms

    private static func room(_ r: Reader) -> Room? {
        r.allow(["id", "name", "width", "height", "background", "guide", "freeRetries", "start", "exit", "elements", "demoRoute"])
        let id = r.text("id"), name = r.text("name")
        if let name { r.place = name }
        guard let width = r.number("width", in: 8...40), let height = r.number("height", in: 7...10) else { return nil }
        let space = Space(width: width, height: height)
        let start = r.object("start").flatMap { point($0, space) }
        let exit = r.object("exit").flatMap { doorway($0, space) }
        var room = Room(id: id ?? "", name: name ?? "", width: width, height: height, start: start ?? Vec2(0, 0),
                        exit: exit ?? .init(bottom: 0, top: height, needsSpark: false),
                        lifts: [], obstacles: [], dew: [], spark: nil, instrument: nil, route: [])
        if r.has("background") { room.background = r.text("background", of: Room.Background.allCases.map(\.rawValue)).flatMap(Room.Background.init) }
        if r.has("guide") { room.lesson = r.text("guide", of: Room.Lesson.allCases.map(\.rawValue)).flatMap(Room.Lesson.init) }
        if r.has("freeRetries") { room.freeRetries = r.flag("freeRetries") ?? false }
        for (i, json) in (r.list("elements") ?? []).enumerated() {
            add(Reader(json, at: "\(r.place), element \(i + 1)", r.log), to: &room, space)
        }
        if r.has("demoRoute") {
            for (i, json) in (r.list("demoRoute") ?? []).enumerated() {
                let step = Reader(json, at: "\(r.place), demoRoute \(i + 1)", r.log)
                step.allow(["x", "minY"])
                if let x = step.number("x", in: 0...width), let y = step.number("minY", in: 0...height) { room.route.append(.init(x: x, minY: y)) }
            }
        }
        guard id != nil, name != nil, let start, let exit else { return nil }
        if exit.needsSpark, room.spark == nil || room.instrument == nil {
            r.report("the exit opens with the instrument, so the room needs a \"spark\" and an \"instrument\"")
        }
        if room.obstacles.contains(where: { $0.hits(start, radius: Flight.radius, at: 0) }) || start.y < Flight.radius {
            r.report("the plane starts inside something")
        }
        return room
    }

    private struct Space { var width: Double, height: Double }

    private static func point(_ r: Reader, _ space: Space, also keys: Set<String> = []) -> Vec2? {
        r.allow(keys.union(["x", "y"]))
        guard let x = r.number("x", in: 0...space.width), let y = r.number("y", in: 0...space.height) else { return nil }
        return Vec2(x, y)
    }

    private static func doorway(_ r: Reader, _ space: Space) -> Room.Exit? {
        r.allow(["bottom", "top", "opensWith"])
        let key = r.has("opensWith") ? r.text("opensWith", of: ["nothing", "instrument"]) : "nothing"
        guard let bottom = r.number("bottom", in: 0...space.height), let top = r.number("top", in: 0...space.height) else { return nil }
        if top - bottom < 1 { r.report("\"top\" must be at least 1 above \"bottom\", or the plane does not fit") }
        return .init(bottom: bottom, top: top, needsSpark: key == "instrument")
    }

    // MARK: Elements

    private static let airTypes: Set<String> = ["lamp", "vent", "bellows"]
    private static let pointTypes: Set<String> = ["dew", "spark", "instrument"]
    /// These do not stand on the floor by default, so their height has to be given.
    private static let raisedTypes: Set<String> = ["shelf", "basket", "pendulum", "gear", "arc", "moth"]
    private static let floorTypes: Set<String> = ["table", "coatStand", "planter", "coil"]
    /// Every value that "type" can have.
    public static let types = airTypes.union(pointTypes).union(raisedTypes).union(floorTypes).union(["candle"]).sorted()

    private static func add(_ r: Reader, to room: inout Room, _ space: Space) {
        let id = r.text("id")
        if let id {
            r.place = "\(room.name) \(id)"
            r.log.elementIDs.append(id)
        }
        guard let type = r.text("type", of: types) else { return }
        r.place += " (\(type))"

        if pointTypes.contains(type) {
            guard let p = point(r, space, also: ["id", "type"]) else { return }
            switch type {
            case "dew": room.dew.append(p)
            case "spark":
                if room.spark != nil { r.report("a room can have only one spark") }
                room.spark = p
            default:
                if room.instrument != nil { r.report("a room can have only one instrument") }
                room.instrument = p
            }
            return
        }

        let x = r.number("x", in: 0...space.width)
        if let kind = Room.Lift.Kind(rawValue: type), type != "candle" {
            r.allow(["id", "type", "x", "air", "pulse"])
            if type == "bellows", !r.has("pulse") { r.report("bellows need a \"pulse\"") }
            if let x, let lift = lift(r, kind, x: x, bottom: 0, space) { room.lifts.append(lift) }
            return
        }

        guard let kind = Room.Obstacle.Kind(rawValue: type) else { return }
        let isCandle = kind == .candle
        let shape: Set<String> = ["id", "type", "x", "y", "height", "moves"]
        r.allow(shape.union(isCandle ? ["air"] : ["width", "pulse"]))
        let y = r.has("y") || raisedTypes.contains(type) ? r.number("y", in: 0...space.height) : 0
        let width = isCandle ? 0.3 : r.number("width", in: 0.1...space.width)
        let height = r.number("height", in: 0.1...space.height)
        guard let x, let y, let width, let height else { return }
        if y + height > space.height + 0.001 { r.report("its top is at \(y + height), above the ceiling at \(space.height)") }
        var o = Room.Obstacle(kind: kind, x: x, y: y + height / 2, width: width, height: height, sway: nil, pulse: nil)
        if let moves = r.optional("moves") {
            moves.allow(["x", "y", "every"])
            if isCandle { r.report("a candle cannot move") }
            if let dx = moves.number("x", in: 0...space.width), let dy = moves.number("y", in: 0...space.height), let every = moves.number("every", in: 0.5...60) {
                o.sway = .init(dx: dx, dy: dy, period: every)
            }
        }
        if let (every, on) = pulse(r) { o.pulse = .init(period: every, duty: on / every) }
        room.obstacles.append(o)
        if isCandle, let lift = lift(r, .candle, x: x, bottom: y, space) { room.lifts.append(lift) }
    }

    private static func lift(_ r: Reader, _ kind: Room.Lift.Kind, x: Double, bottom: Double, _ space: Space) -> Room.Lift? {
        guard let air = r.object("air") else { return nil }
        air.allow(["width", "top", "strength"])
        let timing = pulse(r)
        guard let width = air.number("width", in: 0.3...space.width), let top = air.number("top", in: 0...space.height),
              let strength = air.number("strength", in: 0.5...10) else { return nil }
        return .init(kind: kind, x: x, width: width, bottom: bottom, top: top, strength: strength, period: timing?.every, duty: timing.map { $0.on / $0.every })
    }

    private static func pulse(_ r: Reader) -> (every: Double, on: Double)? {
        guard let p = r.optional("pulse") else { return nil }
        p.allow(["every", "on"])
        guard let every = p.number("every", in: 0.5...60), let on = p.number("on", in: 0.1...60) else { return nil }
        if on >= every { p.report("\"on\" must be shorter than \"every\"") }
        return (every, on)
    }

    private static func repeated(_ ids: [String]) -> [String] {
        Dictionary(grouping: ids) { $0 }.filter { $0.value.count > 1 }.keys.sorted()
    }

    // MARK: Reading

    private final class Log {
        var problems: [String] = []
        var elementIDs: [String] = []
    }

    /// One JSON object, with the words that tell a person where it is.
    private final class Reader {
        var place: String
        let log: Log
        private let values: [String: Any]

        init(_ json: Any, at place: String, _ log: Log) {
            self.place = place
            self.log = log
            values = json as? [String: Any] ?? [:]
            if !(json is [String: Any]) { report("must be written between { and }") }
        }

        func report(_ problem: String) { log.problems.append("\(place): \(problem)") }
        func has(_ key: String) -> Bool { values[key] != nil }

        func allow(_ keys: Set<String>) {
            for key in values.keys.sorted() where !keys.contains(key) {
                report("does not know \"\(key)\". It can have: \(keys.sorted().joined(separator: ", "))")
            }
        }

        private func value<T>(_ key: String, _ kind: String) -> T? {
            guard let any = values[key] else { report("needs \"\(key)\""); return nil }
            guard let value = any as? T else { report("\"\(key)\" must be \(kind)"); return nil }
            return value
        }

        func number(_ key: String, in range: ClosedRange<Double>? = nil) -> Double? {
            guard let n: Double = value(key, "a number, without quotes") else { return nil }
            if let range, !range.contains(n) {
                report("\"\(key)\" is \(n), but must be between \(range.lowerBound) and \(range.upperBound)")
                return nil
            }
            return n
        }

        func text(_ key: String, of choices: [String]? = nil) -> String? {
            guard let s: String = value(key, "text between quotes") else { return nil }
            if s.isEmpty { report("\"\(key)\" is empty"); return nil }
            if let choices, !choices.contains(s) {
                report("\"\(key)\" is \"\(s)\", but must be one of: \(choices.joined(separator: ", "))")
                return nil
            }
            return s
        }

        func flag(_ key: String) -> Bool? { value(key, "true or false") }
        func list(_ key: String) -> [Any]? { value(key, "a list between [ and ]") }
        func object(_ key: String) -> Reader? { (value(key, "written between { and }") as [String: Any]?).map { Reader($0, at: "\(place), \(key)", log) } }
        func optional(_ key: String) -> Reader? { has(key) ? object(key) : nil }
    }
}
