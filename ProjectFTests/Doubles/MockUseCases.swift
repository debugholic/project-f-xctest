import Combine
import Foundation
@testable import ProjectF

/// UseCase가 추상이 된 덕분에 ViewModel 테스트는 Repository까지 내려가지 않고
/// 바로 UseCase를 갈아끼운다.

final class MockCreateTripUseCase: CreateTripUseCase {
  var error: Error?
  private(set) var receivedRequests: [CreateTripRequest] = []

  func execute(request: CreateTripRequest) async throws {
    receivedRequests.append(request)
    if let error { throw error }
  }
}

final class MockDeleteTripUseCase: DeleteTripUseCase {
  private(set) var deletedTrips: [Trip] = []
  var onExecute: (() -> Void)?

  func execute(request: Trip) {
    deletedTrips.append(request)
    onExecute?()
  }
}

final class MockObserveTripsUseCase: ObserveTripsUseCase {
  private let subject = CurrentValueSubject<[Trip], Never>([])

  func emit(_ trips: [Trip]) {
    subject.send(trips)
  }

  func execute(request: Void) -> AnyPublisher<[Trip], Never> {
    subject.eraseToAnyPublisher()
  }
}
