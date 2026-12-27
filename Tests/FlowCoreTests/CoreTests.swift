import XCTest
import FlowCore
final class CoreTests: XCTestCase {
    func testDurations() { for (input, expected) in [("2.1",130),("2.5",170),("0.05",5),("2.59",179),("25",1500),("2:10",130)] { XCTAssertEqual(DurationInput.parse(input),expected) }; for input in ["2.60","0","-1","2.123","abc","1440.01"] { XCTAssertNil(DurationInput.parse(input)) } }
    func testPauseResumeExtend() { let now = Date(timeIntervalSince1970: 100); var s = Session(task: FlowTask(title:"Test",seconds:130),now:now); s.toggle(at:now.addingTimeInterval(10)); XCTAssertEqual(s.remaining(at:now.addingTimeInterval(100)),120); s.extend(by:30,at:now); XCTAssertEqual(s.phase,.paused); s.toggle(at:now); XCTAssertEqual(s.remaining(at:now.addingTimeInterval(20)),130) }
    func testExpiryAndRevival() { let now = Date(); var s = Session(task:FlowTask(title:"Test",seconds:5),now:now); s.reconcile(at:now.addingTimeInterval(6)); XCTAssertEqual(s.phase,.expired); s.extend(by:30,at:now); XCTAssertEqual(s.phase,.running); XCTAssertEqual(s.remaining(at:now),30) }
    func testPersistence() throws { var state = Snapshot(); let task = FlowTask(title:"Test",seconds:130); state.tasks = [task]; state.session = Session(task:task,now:Date()); let decoded = try JSONDecoder().decode(Snapshot.self,from:JSONEncoder().encode(state)); XCTAssertEqual(decoded.tasks,state.tasks); XCTAssertEqual(decoded.session,state.session) }
}
