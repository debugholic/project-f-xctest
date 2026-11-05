import Combine
import XCTest
@testable import ProjectF

final class TripCalendarViewModelTests: XCTestCase {

  private var cancellables = Set<AnyCancellable>()

  override func tearDown() {
    cancellables.removeAll()
    super.tearDown()
  }

  private func makeCalendar(firstWeekday: Int) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    calendar.firstWeekday = firstWeekday
    return calendar
  }

  private func date(_ calendar: Calendar, _ year: Int, _ month: Int, _ day: Int) -> Date {
    calendar.date(from: DateComponents(year: year, month: month, day: day))!
  }

  private func makeTrip(calendar: Calendar, start: Date, end: Date? = nil) -> Trip {
    let outbound = Fixtures.flightLeg(departure: Fixtures.movement(date: start))
    let returnLeg = end.map { Fixtures.flightLeg(departure: Fixtures.movement(date: $0), flightNumber: "KE706") }
    return Trip(outbound: outbound, returnLeg: returnLeg)
  }

  // 2023년 10월 1일은 일요일이다.

  func test_days_mondayFirstCalendar_monthStartingOnSunday_fillsSixLeadingDays() {
    let calendar = makeCalendar(firstWeekday: 2)
    let sut = TripCalendarViewModel(
      calendar: calendar,
      trip: makeTrip(calendar: calendar, start: date(calendar, 2023, 10, 10))
    )

    XCTAssertEqual(sut.days.count, 42)
    XCTAssertEqual(calendar.component(.weekday, from: sut.days[0].date), 2)
    XCTAssertEqual(sut.days.prefix(6).filter(\.isInCurrentMonth).count, 0)
    XCTAssertEqual(sut.days[6].date, date(calendar, 2023, 10, 1))
    XCTAssertTrue(sut.days[6].isInCurrentMonth)
  }

  func test_days_sundayFirstCalendar_monthStartingOnSunday_hasNoLeadingDays() {
    let calendar = makeCalendar(firstWeekday: 1)
    let sut = TripCalendarViewModel(
      calendar: calendar,
      trip: makeTrip(calendar: calendar, start: date(calendar, 2023, 10, 10))
    )

    XCTAssertEqual(sut.days.count, 42)
    XCTAssertEqual(sut.days[0].date, date(calendar, 2023, 10, 1))
  }

  func test_weekdays_followCalendarFirstWeekday() {
    let calendar = makeCalendar(firstWeekday: 2)
    let sut = TripCalendarViewModel(
      calendar: calendar,
      trip: makeTrip(calendar: calendar, start: date(calendar, 2023, 10, 10))
    )

    XCTAssertEqual(sut.weekdays.map(\.weekday), [2, 3, 4, 5, 6, 7, 1])
    XCTAssertEqual(sut.weekdays.first?.symbol, "Mon")
  }

  func test_rangeState_roundTrip_marksStartMiddleAndEnd() {
    let calendar = makeCalendar(firstWeekday: 1)
    let sut = TripCalendarViewModel(
      calendar: calendar,
      trip: makeTrip(
        calendar: calendar,
        start: date(calendar, 2023, 10, 10),
        end: date(calendar, 2023, 10, 12)
      )
    )
    func state(_ day: Int) -> CalendarDayCell.RangeState? {
      sut.days.first { $0.isInCurrentMonth && $0.dayNumber == day }.map(sut.rangeState(for:))
    }

    XCTAssertEqual(state(9), CalendarDayCell.RangeState.none)
    XCTAssertEqual(state(10), .start)
    XCTAssertEqual(state(11), .middle)
    XCTAssertEqual(state(12), .end)
    XCTAssertEqual(state(13), CalendarDayCell.RangeState.none)
  }

  func test_daysPublisher_emitsNewMonthAfterGoToNextMonth() {
    let calendar = makeCalendar(firstWeekday: 1)
    let sut = TripCalendarViewModel(
      calendar: calendar,
      trip: makeTrip(calendar: calendar, start: date(calendar, 2023, 10, 10))
    )

    var emitted: [[CalendarDay]] = []
    sut.daysPublisher
      .sink { emitted.append($0) }
      .store(in: &cancellables)

    sut.goToNextMonth()

    let firstInMonth = emitted.last?.first(where: \.isInCurrentMonth)?.date
    XCTAssertEqual(firstInMonth, date(calendar, 2023, 11, 1))
  }
}
