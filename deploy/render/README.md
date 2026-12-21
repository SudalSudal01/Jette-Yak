# 제때약 포트폴리오 데모: Render 배포 준비
빌드 경로 `deploy/render/Dockerfile`, 저장소 루트 기준, 별도 데모 브랜치에서 배포.
React 정적 파일과 실제 Spring MVC API를 한 Web Service에서 제공하고, Tomcat은 컨테이너 내부에서만 수신한다.
데이터베이스는 원본 팀 DB가 아니라 합성 데이터 전용 새 Oracle 스키마다.

## 공개 전 통과해야 하는 조건
- Render Web Service 및 Oracle Autonomous Database의 무료 플랜을 콘솔에서 확인한다.
- Oracle 전용 스키마 `JETTE_DEMO`를 생성하고, 운영 DB에서 가져오지 않은 DDL 및 가상 데이터로 초기화한다.
- DB 관리 계정을 앱에 넘기지 않는다. TLS/mTLS 및 접근 제한을 구성하고, 계정과 연결 값을 Render Secret에만 넣는다.
- 체험 계정/세션을 분리하고 원본 로그인·회원가입·메일·업로드 처리 경로를 검토한다.
- 실제 약 복용 안내처럼 보이지 않도록 합성 데이터를 표시하고 실제 건강정보를 받거나 저장하지 않는지 검사한다.
- 검색, 내 약, 복약 일정, 가족, 커뮤니티, 챗봇, OCR, 알림을 해당 데모 제약과 함께 검증한다.
- 위 조건을 처음부터 확인하기 전에는 `JETTE_DEMO_RELEASE=reviewed`를 주지 않는다. 이 환경 변수는 시작을 막는 표지이며 단독으로 접근 제어를 제공하지 않는다.
- 외부 점검에서 처음 여는 방문과 접속 재개(콜드 스타트)를 확인한 뒤 포트폴리오에 링크를 추가한다.

배포 전에는 저장소의 기본 브랜치나 이전 팀 서버를 변경하지 않는다.

## 스키마 확인 근거
`backend/src/main/resources/db`에 있는 SQL은 커뮤니티·챗봇·푸시 등을 증설하는 마이그레이션이다.
이 파일만 그대로 실행하는 것으로는 초기화되지 않는다. 예를 들어 커뮤니티 마이그레이션은
`users`, `medications`가 이미 존재해야 한다. 별도 기본 DDL은 다음 코드와 대조해 작성한다.

| 기능 | 기본 테이블 후보 | 확인 기준 |
|---|---|---|
| 계정 및 식사 시간 | `users`, `user_meal_times` | `user_mapper.xml` |
| 약품·상호작용·복약 안내 | `medications`, `medication_interactions`, `medication_overall_guide` | `medication_mapper.xml`, `catalog_mapper.xml`, `guide_mapper.xml` |
| 내 약·처방·일정 | `cabinet_medications`, `prescriptions`, `prescription_items`, `routine_medications`, `schedules` | `guide_mapper.xml`, `prescription_mapper.xml`, `schedule_mapper.xml` |
| 가족 | `family_groups`, `family_members`, `family_invitations` | `Family` 관련 서버 코드 |

이 목록은 매퍼와 쿼리의 참조 목록이며, 전체 DDL이나 검증 완료 증거가 아니다. 컬럼, 시퀀스,
외래키, 기본값, 시간 타입 및 상태 전이를 실제 Oracle에서 별도로 검증한다.

## 이 브랜치에서 확인한 것
- Spring WAR와 프런트 빌드, 프런트 테스트 151개와 추가 흐름 테스트 79개 통과.
- 로컬 Tomcat/H2에서 가상 데이터 검색, 독립 체험 세션 두 개, 약 추가·조회 및 교차 세션 비공개 확인.
- 회원가입, 처방 파일 업로드 및 교차 출처 쓰기 요청은 공개 경로에서 차단.
- H2 확인은 Oracle 테스트가 아니다. 전체 초기화 및 렌더링, 남은 앱 흐름, Render 외부 검증 전까지 공개 금지.

## 비공개 배포 검증
- `JETTE_DEMO_RELEASE=hold` (기본값): 외부는 유지보수 응답(503)과 상태 확인(200)만 제공합니다. 전용 Oracle에 TLS로 접속해 스키마 이름, 가상 약 2종, 체험 한도 행을 읽습니다. `JETTE_ORACLE_PREFLIGHT_OK`가 연결 성공입니다. 공개 URL에 DB 결과를 반환하지 않습니다.
- `JETTE_DEMO_RELEASE=verify` (1회 검증용): 외부는 계속 동일한 유지보수 응답입니다. TLS 검증 성공 후에만 내부 Tomcat을 기동합니다. 컨테이너의 루프백 주소에서 예시 약 검색, 가상 세션 두 개, 약 등록·조회, 일정 등록·조회, 세션 격리 및 로그아웃을 확인합니다. 성공은 `JETTE_SPRING_SMOKE_OK`로 남습니다. 이 모드는 재시작 시 테스트용 체험 계정이 다시 생기므로 검증할 때만 사용합니다.
- `JETTE_DEMO_RELEASE=reviewed`: 코드 및 가상 데이터 검토, 비공개 검증 완료 후에만 공개합니다. 필요하면 환경 변수에서 `hold`로 복귀해 재배포합니다.

## 원본 화면의 공개 체험
배포용으로 별도 화면을 그리지 않고 팀의 React App, CSS, 로고, 메뉴와 각 페이지를 그대로 사용한다.
로그인 화면의 체험 시작 버튼, 가상 데이터 안내, 공개판에서 사용할 수 없는 컨트롤만 별도로 처리한다.
홈 검색창에 `예시약`을 입력하거나 약 등록 → 상비약으로 이동한다. 두 제품은 Oracle의 가상 카탈로그이며
상비약 저장·삭제, 달력의 오늘 일정 추가·시간 수정·삭제와 복약 체크는 Spring 및 전용 DB에서 처리한다.
가족, 커뮤니티, OCR, 안내/챗봇, 알림은 표시 흐름을 위한 로컬 예시다. 입력 파일, 의료 상담, 실제 푸시, 계정 변경과 공개 글 작성은 허용하지 않는다.
합성 예시라도 제품 용법이나 효능을 제시하지 않는다. 계정과 체험 DB 사이 세션 격리는 서버가 검사한다.
