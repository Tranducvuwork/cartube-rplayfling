# CarTube — Xcode Project

iOS CarPlay browser + media casting app. Requires iOS 18.0+, Xcode 16+.

## Cấu trúc Project

```
rPlayFling.xcodeproj/     ← Mở file này bằng Xcode
rPlayFling/
  App/                    ← AppDelegate, SceneDelegates
  CarPlay/                ← CarPlay UI (browser, scroll bar, keyboard, video bar)
  Browser/                ← Tab manager, WKWebView coordinator, toolbar views
  Cast/                   ← Chromecast (NW), AirPlay, DLNA casting
  Media/                  ← HLS proxy, DASH parser, AVPlayer, Now Playing
  Downloads/              ← Background download manager + list UI
  Bookmarks/              ← Favorites store + page view
  Channels/               ← M3U playlist store + dashboard
  Photos/                 ← Photo library access + slideshow
  Location/               ← Parking location (CoreLocation)
  Settings/               ← Dashboard, Help, Diagnostics views
  UI/                     ← ContentView (TabView), MirrorDisplayView
  Logging/                ← AppLogger (os.Logger) + rotating LogFile
  Resources/              ← Info.plist, Assets.xcassets
BroadcastExtension/       ← RPBroadcastSampleHandler (screen capture)
```

## Frameworks sử dụng
- **CarPlay** — CPTemplateApplicationScene, CPTabBarTemplate, CPListTemplate
- **WebKit** — WKWebView, WKScriptMessageHandler (media sniffer JS)
- **AVFoundation / AVKit** — Playback, AirPlay, Now Playing
- **Network** — NWBrowser (Chromecast discovery), TCP server (HLS proxy)
- **CoreLocation / MapKit** — Parking location
- **Photos** — Slideshow album picker
- **MediaPlayer** — Remote controls (lock screen)
- **ReplayKit** — BroadcastExtension screen capture

## Setup

1. Mở `rPlayFling.xcodeproj` trong Xcode 16+
2. Chọn **Signing & Capabilities** → đặt Development Team của bạn
3. Đổi Bundle ID nếu cần (hiện tại: `com.vmlite.rplayfling`)
4. Build & Run trên thiết bị thật (CarPlay cần thiết bị thật + xe hoặc CarPlay simulator)

## Tính năng mới

- **Phát hiện lái xe** (`DrivingDetector`): khi tốc độ GPS > 15 km/h, overlay cảnh báo hiện ra và WebView bị vô hiệu hoá cảm ứng
- **License CarTube** (`CarTubeLicense`): kết nối `https://cartube.io.vn`, key format `CT-XXXX-XXXX-XXXX`, watchdog 15s. Màn hình `CarTubeLoginView` hiện khi chưa kích hoạt
- **Logo** lấy từ ZTCartube (ic_launcher2.png)

## Lưu ý

- App yêu cầu entitlement **com.apple.developer.carplay-audio** hoặc **carplay-maps/navigation** tùy use case
- BroadcastExtension cần **App Group** (`group.com.vmlite.rplayfling`) để chia sẻ data với main app
- FFmpeg frameworks (từ app gốc) không được include; nếu cần encode/decode nâng cao, thêm thư viện FFmpegKit
