# Hướng dẫn build và upload CarTube lên TestFlight

Áp dụng cho máy Mac của người được share quyền (Developer / App Manager) trong team **NR2N74D46N**.
App trên App Store Connect: **CarTube Lite** (ID 6845343478), Bundle ID **`com.cartube.vmlite`**.

> Mật khẩu file `.p12` lấy trực tiếp từ chủ tài khoản (Cường). Không ghi mật khẩu vào file này hay gửi qua chat.

---

## Giai đoạn 1: Cài 2 file vào máy Mac

1. **Chứng chỉ `Certificates.p12`**
   - Nhấp đúp file, Keychain Access mở lên, chọn keychain **login**, bấm **Add**.
   - Nhập mật khẩu của file `.p12`, bấm **OK**.
   - Kiểm tra: Keychain Access → **My Certificates** có dòng
     **Apple Distribution: Cuong Nguyen (NR2N74D46N)**. Bấm mũi tên bên trái phải thấy **Private Key** bên dưới.

2. **Profile `CarTube_Lite3.mobileprovision`**
   - Nhấp đúp file. Xcode tự nạp, thường không hiện thông báo gì.
   - ⚠️ Dùng **CarTube_Lite3**, **không** dùng `CarTube_Lite` cũ. Profile cũ gắn với một chứng chỉ khác nên Xcode sẽ báo lỗi chứng chỉ.

## Giai đoạn 2: Kiểm tra ký thủ công trong Xcode

Project đã được cấu hình sẵn. Chỉ cần mở ra kiểm tra lại:

1. Mở `rPlayFling.xcodeproj` bằng Xcode.
2. Cột trái bấm dòng project trên cùng, rồi chọn target **rPlayFling** ở cột giữa, mở tab **Signing & Capabilities**.
3. Chọn cấu hình **Release**:
   - **Automatically manage signing**: không tick.
   - **Team**: Nhat Cuong (NR2N74D46N)
   - **Bundle Identifier**: `com.cartube.vmlite`
   - **Provisioning Profile**: **CarTube_Lite3**
   - **Signing Certificate**: Apple Distribution (tự nhận từ file `.p12`)
4. Không cần đụng tới target **BroadcastExtension**. Phần này hiện không được đóng gói vào app vì chưa có profile riêng, xem mục *Ghi chú* bên dưới.

## Giai đoạn 3: Archive và upload

1. **Tăng số phiên bản** trước mỗi lần upload (Apple không nhận lại số build đã dùng):
   - Target rPlayFling → tab **General** → **Version** (ví dụ 2.3 → 2.4) và **Build** (về 1 khi đổi Version, hoặc +1 nếu giữ Version).
   - Hoặc sửa `CFBundleShortVersionString` / `CFBundleVersion` trong `rPlayFling/Resources/Info.plist`.
2. Trên thanh công cụ Xcode, đổi thiết bị đích thành **Any iOS Device (arm64)**.
3. Menu **Product → Archive** và chờ build xong.
4. Organizer tự mở. Chọn bản mới nhất, bấm **Distribute App**.
5. Chọn **App Store Connect** → **Next** → **Upload** → **Next**.
6. Ở bước ký lại, chọn **Manually manage signing**:
   - Certificate: **Apple Distribution: Cuong Nguyen**
   - Profile: **CarTube_Lite3**
   - Bấm **Next**, rồi **Upload**, chờ báo hoàn tất.
7. Khoảng 5–15 phút sau, bản mới hiện trong **TestFlight → iOS Builds** và tự đến nhóm **CarTube Test**.

### Cách làm bằng Terminal (tương đương các bước 3–6)

```bash
xcodebuild archive -project rPlayFling.xcodeproj -scheme rPlayFling -configuration Release -destination 'generic/platform=iOS' -archivePath ~/Library/Developer/Xcode/Archives/CarTube.xcarchive
```

```bash
xcodebuild -exportArchive -archivePath ~/Library/Developer/Xcode/Archives/CarTube.xcarchive -exportOptionsPlist UploadOptions.plist -exportPath /tmp/cartube_upload
```

Nội dung file `UploadOptions.plist`: `method` = `app-store-connect`, `destination` = `upload`, `signingStyle` = `manual`, `teamID` = `NR2N74D46N`, `signingCertificate` = `Apple Distribution`, `provisioningProfiles` = { `com.cartube.vmlite`: `CarTube_Lite3` }.

---

## Ghi chú về quyền (entitlements)

| File | Dùng cho | Nội dung |
|---|---|---|
| `rPlayFling/Resources/CarTube-Device.entitlements` | iPhone / TestFlight | Chỉ ghi những quyền mà profile đang có. Hiện để trống. |
| `rPlayFling/Resources/CarTube.entitlements` | Simulator | CarPlay Driving Task, CarPlay Video, Multicast (giống bản gốc) |

**Khi Apple cấp quyền và profile đã được tạo lại:**
1. Cường bật capability trên App ID `com.cartube.vmlite`: **CarPlay Driving Task** (đã duyệt), **Multicast Networking** (khi được duyệt).
2. Vào Profiles → **CarTube_Lite3** → **Edit** → **Save** → **Download**, rồi cài lại (nhấp đúp file).
3. Thêm đúng các quyền đã có vào `CarTube-Device.entitlements`, ví dụ:
   ```xml
   <key>com.apple.developer.carplay-driving-task</key>
   <true/>
   ```
4. Archive và upload như Giai đoạn 3. App sẽ hiện trên màn hình xe.

Nếu thêm vào file một quyền mà profile chưa có, Product → Archive sẽ báo lỗi *"Provisioning profile doesn't include the … entitlement"*.

**BroadcastExtension (phát lại màn hình iPhone):** hiện không được đóng gói vào app. Muốn bật lại:
1. Tạo App ID `com.cartube.vmlite.BroadcastExtension` và profile App Store cho App ID đó.
2. Thêm lại extension vào phase **Embed Foundation Extensions** và **Target Dependencies** của target rPlayFling.
3. Chọn profile vừa tạo cho target BroadcastExtension.
