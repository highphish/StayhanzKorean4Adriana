// preload.js — 구버전 remote 모듈 호환 shim
//
// 원본 렌더러(build/app.js)와 electron-pdf-window 는
//   window.require("electron").remote.BrowserWindow
//   require("electron").remote ...
// 형태로 "내장 remote 모듈"을 사용한다.
// 이 모듈은 Electron 14 에서 제거되었으므로, 같은 require 캐시를 공유하는
// preload 단계에서 electron 모듈에 .remote 프로퍼티를 다시 붙여준다.
//
// contextIsolation:false + nodeIntegration:true 환경이라 preload 와 렌더러가
// 동일한 Node 모듈 캐시를 공유한다 → 여기서 패치하면 렌더러의 require("electron")
// 결과에도 그대로 반영된다.

try {
  const electron = require('electron')
  if (!electron.remote) {
    // @electron/remote 가 제거된 내장 remote 를 대체
    electron.remote = require('@electron/remote')
  }
} catch (e) {
  // @electron/remote 가 없거나 구버전 Electron 이면 무시 (내장 remote 가 이미 존재)
  // eslint-disable-next-line no-console
  console.error('[preload] remote shim 적용 실패:', e && e.message)
}
