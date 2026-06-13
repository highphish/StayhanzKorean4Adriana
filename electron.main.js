// Grammar in Context 2 — main process (Apple Silicon / 최신 Electron 마이그레이션 버전)
//
// 원본(Electron 1.8.8)에서 바뀐 점:
//   1) @electron/remote 초기화 추가 (구버전 내장 remote 모듈 대체)
//   2) BrowserWindow 에 webPreferences 추가
//      - nodeIntegration / contextIsolation: 렌더러(app.js)가 window.require 와 __dirname 을 쓰기 때문에 구버전과 동일한 환경 유지
//      - preload: remote 호환 shim 주입
//      - webSecurity:false: file:// 로 로컬 JSON/XML 을 XHR 로 읽는 코드가 최신 Chromium 의 CORS 정책에 막히지 않도록
//   3) 생성한 창마다 remoteMain.enable() 호출

const electron = require('electron')
const app = electron.app
const BrowserWindow = electron.BrowserWindow

const path = require('path')
const url = require('url')
const pjson = require('./package.json')

// @electron/remote 메인 측 초기화 (반드시 app ready 이전에)
const remoteMain = require('@electron/remote/main')
remoteMain.initialize()

let mainWindow

function createWindow () {
  mainWindow = new BrowserWindow({
    width: pjson.configApp.width,
    height: pjson.configApp.height,
    resizable: pjson.configApp.resizable,
    webPreferences: {
      nodeIntegration: true,
      contextIsolation: false,
      sandbox: false,
      webSecurity: false,
      // 최신 Electron 에서는 무시되지만 구버전 호환용으로 둠
      enableRemoteModule: true,
      preload: path.join(__dirname, 'preload.js')
    }
  })

  // 이 창에서 remote 사용을 허용
  remoteMain.enable(mainWindow.webContents)

  mainWindow.loadURL(url.format({
    pathname: path.join(__dirname, 'build/app.html'),
    protocol: 'file:',
    slashes: true
  }))

  // 렌더러가 remote.BrowserWindow 로 새로 여는 창(예: PDF 창)에도 remote 를 자동 허용
  app.on('browser-window-created', (_event, win) => {
    try { remoteMain.enable(win.webContents) } catch (e) { /* 이미 활성화됨 */ }
  })

  mainWindow.on('closed', function () {
    mainWindow = null
  })
}

app.on('ready', createWindow)

app.on('window-all-closed', function () {
  if (process.platform !== 'darwin') {
    app.quit()
  }
})

app.on('activate', function () {
  if (mainWindow === null) {
    createWindow()
  }
})
