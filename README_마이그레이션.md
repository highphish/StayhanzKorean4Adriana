# Grammar in Context 2 — Apple Silicon 마이그레이션 키트

오래된 **Intel 전용 Electron 1.8.8** 앱을, 콘텐츠는 그대로 둔 채
**최신 Electron + Universal(arm64 + Intel)** 로 다시 포장해 애플 실리콘 Mac에서
네이티브로 오래 쓸 수 있게 만드는 키트입니다.

---

## 1. 진단 결과 (왜 안 돌았나)

원본 앱을 뜯어본 결과:

| 항목 | 원본 | 문제 |
|------|------|------|
| 프레임워크 | **Electron 1.8.8** (Chromium 59, Node 8.2.1, 2018년경) | 너무 오래되어 최신 macOS에서 충돌 |
| 아키텍처 | **x86_64 (Intel) 전용** | 애플 실리콘에서 Rosetta 필요, 구버전이라 그마저 불안정 |
| 화면 | `build/app.html` + `build/app.js` (AngularJS 1.5 웹앱) | 거의 손댈 필요 없음 ✅ |
| 콘텐츠 | `data/` (약 307MB, 이미지/영상/PDF 등) | 그대로 재사용 ✅ |
| 메인 프로세스 | `electron.main.js` | 표준 API만 사용, 최신 Electron 호환 ✅ |

**핵심 비호환 1곳**: 렌더러(`app.js`)와 `electron-pdf-window`가
`window.require("electron").remote` (구버전 내장 *remote* 모듈)을 사용 →
이 모듈은 **Electron 14에서 제거**됨.

→ 해결: 코드를 직접 고치지 않고, `@electron/remote` + **preload shim**으로 호환.
(1.2MB로 압축된 `app.js`를 건드리지 않는 안전한 방식)

---

## 2. 마이그레이션 전략

원본 앱 콘텐츠(`build/`, `data/`)는 **그대로 재사용**하고,
x86_64 Electron 1.8.8 "껍데기"만 최신 Universal Electron으로 교체해 재포장합니다.

바뀌는 파일은 단 3개:

- `electron.main.js` — `@electron/remote` 초기화 + `webPreferences` 추가 (호환 패치본)
- `preload.js` — 제거된 `remote` 모듈을 `@electron/remote`로 되살리는 shim (신규)
- `package.json` — 최신 Electron / electron-builder / Universal 빌드 설정 (신규)

---

## 3. 준비물 (사용자 Mac)

> ⚠️ macOS 앱 빌드는 **반드시 Mac에서** 해야 합니다. (이 키트는 Mac용 빌드 자동화 스크립트입니다.)

1. **애플 실리콘 Mac** (Intel Mac에서도 빌드는 가능)
2. **Node.js LTS** — https://nodejs.org 에서 설치
3. **Xcode Command Line Tools** — 터미널에서:
   ```bash
   xcode-select --install
   ```
4. **원본 앱** — `GrammarinContext_2_v1.app` 또는 그 `.zip`

---

## 4. 실행 방법 (한 번에 빌드)

1. 이 `migration-kit` 폴더를 Mac으로 옮깁니다.
2. 터미널을 열고 다음을 실행 (원본 경로는 본인 것으로):
   ```bash
   cd "migration-kit 폴더 경로"
   ./build-on-mac.command "/원본/경로/GrammarinContext_2_v1.app"
   ```
   - 또는 `build-on-mac.command`를 **더블클릭** → 실행 중에 원본 경로를 물어보면
     Finder에서 원본 파일을 터미널 창으로 **드래그&드롭** 후 Enter.

스크립트가 자동으로: `app.asar 추출 → 새 프로젝트 조립 → npm install →
Universal 빌드 → ad-hoc 서명 → 격리 해제`까지 수행합니다.

완료되면 `_rebuild/project/dist/` 폴더가 열리고, 그 안에:
- `mac-universal/Grammar in Context 2.app` ← **더블클릭하면 바로 실행**
- `Grammar in Context 2-1.0.0-universal.dmg` ← 설치/배포용

> 더블클릭이 막히면 한 번만: 앱에서 **우클릭 → 열기 → 열기**.
> 또는 터미널에서 `xattr -cr "앱경로.app"`.

---

## 5. 문제 해결 (Troubleshooting)

**"손상되어 열 수 없습니다 / 확인되지 않은 개발자"**
서명되지 않은 앱이라 Gatekeeper가 막는 경우입니다. 한 번만:
```bash
xattr -cr "/Applications/Grammar in Context 2.app"   # 경로는 본인 것으로
```
후 우클릭 → 열기.

**PDF(예: Credits)가 안 열림**
`electron-pdf-window`는 preload shim으로 호환됩니다. 그래도 빈 창이 뜨면,
최신 Chromium의 PDF 뷰어 정책 문제일 수 있으니 알려주세요 — 대체 방식(PDF를
시스템 기본 앱으로 열기)으로 한 줄 패치해 드립니다.

**로컬 파일이 안 읽힘 / 화면이 비어 있음**
`webPreferences.webSecurity:false`로 `file://` XHR을 허용해 두었습니다.
그래도 문제면 콘솔 로그(앱 실행 중 `Cmd+Option+I`)를 알려주세요.

**`npm install`에서 Electron 다운로드 실패**
사내망/프록시 환경일 수 있습니다. 일반 네트워크에서 재시도하거나
`ELECTRON_MIRROR` 설정이 필요할 수 있습니다.

**특정 최신 Electron 버전에서 문제 발생**
`template/package.json`의 `"electron": "latest"`를 안정 버전으로 고정하세요.
예: `"electron": "^31.0.0"` (LTS급으로 검증된 버전).

---

## 6. (선택) 다른 사람에게 배포하려면 — 코드서명 + 공증

자체 사용은 위 ad-hoc 서명으로 충분합니다. **남에게 배포**하려면
Apple Developer 계정($99/년)으로 정식 서명·공증(notarization)이 필요합니다.

1. `template/electron-builder.yml`의 `mac` 섹션을 아래처럼 수정:
   ```yaml
   mac:
     category: public.app-category.education
     target:
       - target: dmg
         arch: [universal]
     hardenedRuntime: true
     gatekeeperAssess: false
     entitlements: entitlements.mac.plist
     entitlementsInherit: entitlements.mac.plist
     notarize: true
   ```
   (`identity: null` 줄은 삭제)
2. 환경변수로 인증서/공증 자격 증명 제공 후 빌드:
   ```bash
   export CSC_LINK="개발자ID인증서.p12 경로"
   export CSC_KEY_PASSWORD="인증서 비번"
   export APPLE_ID="appleid@example.com"
   export APPLE_APP_SPECIFIC_PASSWORD="앱 암호"
   export APPLE_TEAM_ID="팀ID"
   npm run dist
   ```
   (이 경우 `build-on-mac.command` 대신 프로젝트 폴더에서 직접 `npm run dist`)

---

## 7. 폴더 구성

```
migration-kit/
├─ build-on-mac.command      ← Mac에서 실행하는 빌드 자동화 스크립트
├─ README_마이그레이션.md     ← 이 문서
└─ template/                  ← 새 프로젝트에 들어갈 호환 패치 파일들
   ├─ electron.main.js        ← 패치된 메인 프로세스
   ├─ preload.js              ← remote 호환 shim (신규)
   ├─ package.json            ← 최신 Electron / Universal 빌드 설정
   ├─ electron-builder.yml    ← 빌드 옵션
   └─ entitlements.mac.plist  ← 배포용 서명 entitlements
```

---

## 참고

- 최신 Electron 버전 정보: https://endoflife.date/electron , https://www.electronjs.org/docs/latest/tutorial/electron-timelines
