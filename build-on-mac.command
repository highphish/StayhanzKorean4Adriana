#!/bin/bash
#
# ============================================================================
#  Grammar in Context 2  —  Apple Silicon / Universal 재포장 빌드 스크립트
#  (반드시 macOS 에서 실행하세요. Windows/Linux 에서는 동작하지 않습니다.)
#
#  하는 일:
#   1) 원본 앱(.app 또는 .zip)에서 앱 콘텐츠(app.asar)를 추출
#   2) 최신 Electron 기반의 새 프로젝트로 조립 (메인/preload 는 호환 패치본 사용)
#   3) npm install → electron-builder 로 Universal(arm64+Intel) .app/.dmg 빌드
#   4) 자체 사용을 위한 ad-hoc 코드서명 + 격리(quarantine) 속성 제거
#
#  사용법:
#   - 이 파일을 더블클릭하거나
#   - 터미널에서:  ./build-on-mac.command  /원본/경로/GrammarinContext_2_v1.app
#     (인자를 안 주면 실행 중에 경로를 물어봅니다. 원본을 터미널에 드래그&드롭 가능)
# ============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATE_DIR="$SCRIPT_DIR/template"
WORK_DIR="$SCRIPT_DIR/_rebuild"          # 작업 폴더 (조립 + 빌드)
PROJECT_DIR="$WORK_DIR/project"          # 새 Electron 프로젝트
DIST_DIR="$PROJECT_DIR/dist"             # 최종 산출물

say()  { printf "\n\033[1;36m▶ %s\033[0m\n" "$*"; }
ok()   { printf "\033[1;32m✓ %s\033[0m\n" "$*"; }
err()  { printf "\033[1;31m✗ %s\033[0m\n" "$*" >&2; }

# ---------------------------------------------------------------------------
# 0. 환경 점검
# ---------------------------------------------------------------------------
if [[ "$(uname)" != "Darwin" ]]; then
  err "이 스크립트는 macOS 에서만 동작합니다 (현재: $(uname))."
  exit 1
fi

command -v node >/dev/null 2>&1 || { err "Node.js 가 필요합니다. https://nodejs.org 에서 LTS 설치 후 다시 실행하세요."; exit 1; }
command -v npm  >/dev/null 2>&1 || { err "npm 이 필요합니다 (Node.js 설치에 포함)."; exit 1; }
command -v npx  >/dev/null 2>&1 || { err "npx 가 필요합니다 (Node.js 설치에 포함)."; exit 1; }
xcode-select -p >/dev/null 2>&1 || { err "Xcode Command Line Tools 가 필요합니다. 터미널에서  xcode-select --install  실행 후 다시 시도하세요."; exit 1; }
ok "환경 점검 통과 (node $(node -v))"

# ---------------------------------------------------------------------------
# 1. 원본 앱 경로 확보
# ---------------------------------------------------------------------------
SRC="${1:-}"
if [[ -z "$SRC" ]]; then
  echo
  echo "원본 앱(GrammarinContext_2_v1.app 또는 .zip)의 경로를 입력하거나,"
  echo "Finder 에서 해당 파일을 이 창으로 드래그한 뒤 Enter 를 누르세요:"
  read -r SRC
fi
# 드래그&드롭 시 따옴표/공백 처리
SRC="${SRC%\"}"; SRC="${SRC#\"}"; SRC="${SRC/#\~/$HOME}"

[[ -e "$SRC" ]] || { err "경로를 찾을 수 없습니다: $SRC"; exit 1; }
ok "원본: $SRC"

# ---------------------------------------------------------------------------
# 2. 작업 폴더 준비 & app.asar 확보
# ---------------------------------------------------------------------------
say "작업 폴더 초기화"
rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR" "$PROJECT_DIR"

APP_PATH="$SRC"
# .zip 이면 먼저 압축 해제
if [[ "$SRC" == *.zip ]]; then
  say "zip 압축 해제 중"
  unzip -q "$SRC" -d "$WORK_DIR/unzipped"
  APP_PATH="$(/usr/bin/find "$WORK_DIR/unzipped" -maxdepth 2 -name '*.app' | head -n1)"
  [[ -n "$APP_PATH" ]] || { err "zip 안에서 .app 을 찾지 못했습니다."; exit 1; }
fi

ASAR="$APP_PATH/Contents/Resources/app.asar"
[[ -f "$ASAR" ]] || { err "app.asar 를 찾을 수 없습니다: $ASAR"; exit 1; }
ok "app.asar 확인: $ASAR"

say "app.asar 추출 중 (수백 MB라 1~2분 걸릴 수 있어요)"
mkdir -p "$WORK_DIR/asar"
npx --yes @electron/asar extract "$ASAR" "$WORK_DIR/asar"
ok "추출 완료"

# ---------------------------------------------------------------------------
# 3. 새 프로젝트 조립
# ---------------------------------------------------------------------------
say "새 Electron 프로젝트 조립"
# (a) 호환 패치된 템플릿 파일
cp "$TEMPLATE_DIR/electron.main.js"      "$PROJECT_DIR/"
cp "$TEMPLATE_DIR/preload.js"            "$PROJECT_DIR/"
cp "$TEMPLATE_DIR/package.json"          "$PROJECT_DIR/"
cp "$TEMPLATE_DIR/electron-builder.yml"  "$PROJECT_DIR/"
cp "$TEMPLATE_DIR/entitlements.mac.plist" "$PROJECT_DIR/"

# (b) 원본 앱 콘텐츠 (런타임에 필요한 것만)
for d in build data config; do
  if [[ -d "$WORK_DIR/asar/$d" ]]; then
    cp -R "$WORK_DIR/asar/$d" "$PROJECT_DIR/"
    ok "복사: $d/"
  fi
done

# (c) 앱 아이콘 추출 (원본 .icns 재사용)
ICNS="$(/usr/bin/find "$APP_PATH/Contents/Resources" -maxdepth 1 -name '*.icns' | head -n1)"
if [[ -n "${ICNS:-}" ]]; then
  mkdir -p "$PROJECT_DIR/build-resources"
  cp "$ICNS" "$PROJECT_DIR/build-resources/icon.icns"
  ok "아이콘 재사용: $(basename "$ICNS")"
fi

# ---------------------------------------------------------------------------
# 4. 의존성 설치 & 빌드
# ---------------------------------------------------------------------------
say "의존성 설치 (npm install) — 최초 1회는 시간이 좀 걸립니다"
cd "$PROJECT_DIR"
npm install --no-audit --no-fund

say "Universal(arm64+Intel) 빌드 (electron-builder)"
export CSC_IDENTITY_AUTO_DISCOVERY=false   # 빌드 단계에서는 서명하지 않음 (아래서 ad-hoc 서명)
npm run dist

# ---------------------------------------------------------------------------
# 5. 자체 사용을 위한 ad-hoc 서명 + 격리 해제
# ---------------------------------------------------------------------------
BUILT_APP="$(/usr/bin/find "$DIST_DIR" -maxdepth 2 -name '*.app' | head -n1)"
if [[ -n "${BUILT_APP:-}" ]]; then
  say "ad-hoc 코드서명 (자체 실행용)"
  codesign --force --deep --sign - "$BUILT_APP" || err "ad-hoc 서명 경고 (무시 가능할 수 있음)"
  xattr -cr "$BUILT_APP" 2>/dev/null || true
  ok "서명/격리 해제 완료"
fi

# ---------------------------------------------------------------------------
# 6. 결과 안내
# ---------------------------------------------------------------------------
echo
ok "빌드 완료!"
echo "산출물 위치: $DIST_DIR"
/bin/ls -1 "$DIST_DIR" || true
echo
echo "→ 바로 실행하려면: $DIST_DIR 안의  *-universal/Grammar in Context 2.app  을 더블클릭"
echo "→ .dmg 는 배포/설치용입니다."
open "$DIST_DIR" 2>/dev/null || true
