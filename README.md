# Project F — XCTest

[Project A-Z](#project-a-z) 의 F 단계.

단계마다 새로운 기술 스택을 하나씩 더해가며, 조금씩 다른 기능을 구현해 나갑니다.
F 단계는 기능을 **D/E(항공편 조회 → 일정 생성)와 동일하게 두고**, **XCTest**로 Domain·Presentation 계층에 단위 테스트를 추가하는 **순수 확장**입니다 —
E가 만든 Clean Architecture 덕분에 Repository를 Mock으로 갈아끼워, UIKit·실제 네트워킹 없이 UseCase와 ViewModel을 검증합니다.

## 다루는 기술

- UIKit (Programmatic, Storyboard 없음)
- MVVM
- Diffable Data Source
- Combine (상태 바인딩)
- async/await (`URLSession`/`Codable` 실제 API 호출)
- Clean Architecture (계층 분리 · 의존성 역전 · Use Case · DI 컨테이너)
- **XCTest** (Mock Repository · 비동기/Combine 테스트) ← 이번 단계 추가분

## 기능 (D/E와 동일)

1. **내 일정 목록** — 생성된 일정을 보여줍니다. `+` 로 추가를, 왼쪽으로 밀어 **삭제**합니다.
2. **편명·날짜 입력** — **편도/왕복**을 고르고 편명(예: `KE705`)과 날짜를 넣어 `조회`하면 **실제 API를 비동기 호출**합니다.
3. **일정 자동 생성** — 조회된 항공편(도착 도시·날짜·시각·항공사)으로 일정을 만들어 목록에 저장합니다.
4. **읽기 전용 달력** — 일정을 탭하면 기간을 표시하는 달력으로 이동합니다(왕복은 범위 표시).

## 왜 XCTest인가

E는 Repository뿐 아니라 **UseCase까지 프로토콜로 뒤집었습니다**(`Domain/Interface` ↔ `Domain/Implementation`). F는 그 두 경계를 각각 다른 방식으로 이용합니다.

- **Domain/UseCase — Repository를 Mock으로.** `CreateTripUseCaseImpl`·`DeleteTripUseCaseImpl`·`ObserveTripsUseCaseImpl`은 프로토콜에만 의존하는 순수 로직이라, Mock Repository로 편도/왕복/에러 전파 분기를 정확히 검증합니다.
- **Presentation/ViewModel — UseCase를 Mock으로.** ViewModel이 구체 타입이 아니라 `any CreateTripUseCase`를 받으므로, 테스트는 Repository까지 내려가지 않고 UseCase를 통째로 갈아끼웁니다. UseCase 추상화가 없었다면 ViewModel 테스트가 Repository를 조립해야 해서 사실상 통합 테스트가 됩니다.

`Actions`(FlowCoordinator로 나가는 출구)도 클로저라 그대로 검증 대상입니다 — `didTapAddReservation`/`didSelectTrip`이 흐름 전환을 요청하는지 확인합니다.

ViewController(UI)와 `TripFormatter`, 실제 네트워킹을 타는 `AeroDataBoxReservationRepositoryImpl`은 범위 밖입니다 — UI 테스트는 Q 단계(UI Test) 몫입니다.

## 구조

```
project-f-xctest/
├── Config.xcconfig                  # base config — RAPIDAPI_KEY 를 Info.plist 로 주입
├── Secrets.local.xcconfig           # 실제 키 (gitignore — 직접 생성)
├── Info.plist                       # RapidAPIKey = $(RAPIDAPI_KEY)
├── ProjectF/                        # 앱 타깃 (E와 동일한 소스)
│   ├── App/                         # 컴포지션 루트
│   ├── Domain/                      # 순수 Swift (UIKit·네트워킹 의존 0)
│   ├── Data/                        # Domain 프로토콜의 구현
│   └── Presentation/                # View + ViewModel
└── ProjectFTests/                   # 유닛 테스트 타깃 ← 이번 단계 추가분
    ├── Doubles/
    │   ├── MockTripRepository.swift         # TripRepository 준수, add/remove 호출 기록
    │   ├── MockReservationRepository.swift  # ReservationRepository 준수, 편명별 성공/실패 스텁
    │   ├── MockUseCases.swift               # Create/Delete/ObserveTrips UseCase 대역
    │   └── Fixtures.swift                   # Airport → Movement → FlightLeg 샘플 조립
    ├── Domain/
    │   ├── CreateTripUseCaseTests.swift     # 편도/왕복/빈 returnNumber/에러 전파
    │   ├── DeleteTripUseCaseTests.swift     # 삭제 호출 위임
    │   └── ObserveTripsUseCaseTests.swift   # Repository publisher 구독 전달
    └── Presentation/
        ├── TripListViewModelTests.swift         # 목록 갱신·삭제 위임·흐름 전환 요청
        └── AddReservationViewModelTests.swift   # 조회 성공/실패, 빈 편명 무시
```

`ProjectF/`, `ProjectFTests/` 모두 Xcode 16+ 의 **파일 시스템 동기화 그룹**(`PBXFileSystemSynchronizedRootGroup`) 방식이라, 폴더에 파일을 추가·삭제하면 pbxproj를 손대지 않아도 타깃에 자동 반영됩니다.

## E 단계와 달라진 점

| | E (Clean Architecture) | F (+ XCTest) |
|---|---|---|
| 기능 | — | **동일** |
| 앱 소스 | `ProjectE/` | **동일 코드, `ProjectF/`로 이름만 변경** |
| 새 타깃 | — | **`ProjectFTests`(Unit Test Bundle)** — `ProjectF` 앱을 TEST_HOST로 호스팅 |
| 검증 방법 | 수동 실행 확인 | **Mock으로 Domain/ViewModel을 자동 검증(14개)** |
| Mock 대상 | — | Domain은 **Repository**, Presentation은 **UseCase** |

## 테스트

| 클래스 | 개수 | 내용 |
|---|---|---|
| `CreateTripUseCaseTests` | 5 | 편도/왕복 조립, 빈 복편 번호 처리, 출발·복편 조회 실패 시 저장 안 함 |
| `DeleteTripUseCaseTests` | 1 | 저장소에서 해당 Trip 제거 |
| `ObserveTripsUseCaseTests` | 1 | 저장소 퍼블리셔 값 전달 |
| `TripListViewModelTests` | 4 | 목록 갱신, 삭제 위임, `didTapAddReservation`·`didSelectTrip` 흐름 요청 |
| `AddReservationViewModelTests` | 3 | 조회 성공→완료, 빈 편명 무시, 실패 상태 |

### 순서에 기대는 테스트를 만들지 않기

`TripListViewModel`은 `init` 안에서 unstructured `Task`로 구독을 시작합니다. 이 Task가 언제 구독을 마쳤는지 밖에서 알 방법이 없어서, "SUT를 만들고 → 값을 흘리고 → 반영을 기다린다" 순서로 쓴 테스트가 타임아웃으로 실패했습니다.

값을 **SUT보다 먼저** 넣어두고(`CurrentValueSubject`가 현재값을 들고 있으므로 구독 시점과 무관), `dropFirst()` 대신 값 자체로 판정하도록 바꿔 순서 의존성을 없앴습니다.

```swift
observeTripsUseCase.emit([trip])          // SUT보다 먼저
let sut = makeSUT(observeTripsUseCase: observeTripsUseCase)

sut.$trips
  .filter { $0 == [trip] }                // dropFirst 대신 값으로 판정
  .first()
  .sink { _ in received.fulfill() }
  .store(in: &cancellables)
```

## 알아둘 것 — 빌드 설정 두 개가 E와 다릅니다

E의 앱 타깃은 `SWIFT_APPROACHABLE_CONCURRENCY`와 `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`를 둘 다 켜 두지만, F는 **앞의 것만 켜고 뒤의 것은 껐습니다**. 하나씩 이유가 다릅니다.

**`SWIFT_APPROACHABLE_CONCURRENCY = YES` — 켜야 합니다.** 이 설정이 붙이는 `-enable-upcoming-feature InferSendableFromCaptures`가 `MemberImportVisibility` 검사 결과를 바꿉니다. 이게 없으면 E에서 멀쩡하던 코드가 F에서 갑자기 깨집니다 — 실제로 `InMemoryTripStorageImpl`의 `$0.id == trip.id`가 "`==` 연산자를 쓰려면 Foundation을 직접 import하라"는 에러를 냈습니다(`UUID`의 `==`가 Foundation 소속인데, `import Combine`은 Foundation을 재수출하지 않습니다). 같은 소스가 단계마다 빌드되기도 안 되기도 하는 원인이라, 이식할 때 이 설정부터 맞추는 게 좋습니다.

**`SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` — XCTest 타깃이 있으면 끕니다.** 켜면 클래스들이 MainActor 격리가 되면서 컴파일러가 isolated deinit을 자동 생성하는데, 배포 타깃이 iOS 16이라 런타임 심볼 대신 백디플로이 셈(`swift_task_deinitOnExecutorMainActorBackDeploy`)을 씁니다. 이게 동기 XCTest 메서드 안에서 해제될 때 malloc abort로 죽습니다 — ViewModel 테스트 7개가 전부 이걸로 크래시했습니다. 소스에 `deinit`은 한 줄도 없습니다.

```
abort ← malloc_report
swift_task_deinitOnExecutorImpl
swift_task_deinitOnExecutorMainActorBackDeploy   (ProjectFTests)
MockDeleteTripUseCase.__deallocating_deinit
...
TripListViewModel.__isolated_deallocating_deinit (ProjectF.debug.dylib)
```

Swift에 보고된 미해결 버그입니다 — [swiftlang/swift#87316](https://github.com/swiftlang/swift/issues/87316). 회피책은 테스트를 `async`로 바꾸거나 클래스마다 `nonisolated deinit {}`를 넣는 것인데, 둘 다 컴파일러 버그 때문에 코드 모양을 비트는 일이라 **F는 설정을 끄는 쪽**을 택했습니다(소스 무변경). 앱 동작에는 차이가 없고, 테스트 프로세스에서만 나타납니다.

## API 키 설정

실제 데이터는 **[AeroDataBox](https://rapidapi.com/aedbx-aedbx/api/aerodatabox)**(RapidAPI, HTTPS, 무료 티어)를 씁니다. **키는 빌드 구성(xcconfig)으로 주입**하고 커밋되지 않습니다.

레포 루트에 `Secrets.local.xcconfig`(`.gitignore` 대상)를 만들고 키를 넣으세요:

```
RAPIDAPI_KEY = your_rapidapi_key
```

주입 흐름: `Secrets.local.xcconfig` → `Config.xcconfig`(base configuration, `#include?`) → `Info.plist`의 `RapidAPIKey`(`$(RAPIDAPI_KEY)`) → 런타임 `AppConfig.rapidAPIKey`.

> 키 파일이 없어도 빌드·실행은 됩니다(`#include?`). 키가 비어 있으면 조회 시 "RapidAPI 키가 없어요" 에러가 표시됩니다.

## 빌드 · 테스트

Xcode 16+ / iOS 16.0+ / Swift 5.0. 외부 의존성 없음(시스템 `URLSession`만 사용).

```
open ProjectF.xcodeproj
```

커맨드라인 테스트:

```
xcodebuild test -project ProjectF.xcodeproj -scheme ProjectF -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

## Project A-Z

실무에서 다뤄온 기술을 단계별로 정리하는 프로젝트입니다.

| | 추가 스택 |
|---|---|
| A | UIKit + MVVM |
| B | Diffable Data Source |
| C | Combine |
| D | async/await |
| E | Clean Architecture |
| **F** | **XCTest** |
| G | SwiftUI |
| H | SPM 모듈화 |
| I | Micro Feature Architecture |
| J | Tuist |
| K | Core Data |
| L | CloudKit |
| M | APNs |
| N | SwiftData |
| O | Objective-C + libexif |
| P | Swift Testing |
| Q | UI Test |
| R | CI/CD (GitHub Actions) |

각 단계는 별도 레포로 관리합니다.
