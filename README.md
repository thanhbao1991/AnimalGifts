# Animal Gifts: First Words

App miễn phí cho bé dưới 5 tuổi: chạm hộp quà, một con vật nhảy ra, bé nghe tên của nó bằng 25 thứ tiếng. Không mạng, không quảng cáo,
không mua hàng, không thu thập dữ liệu. iOS 15+, Android 5+. Bundle/package `com.denncoffee.animalgifts`.

| Thư mục | Nội dung |
|---|---|
| `chung/` | Dùng chung hai bản: `MQTen.json` (90 con × 25 tiếng), `MQChu.json` (chữ giao diện bản Android; bản iOS ở `ios/Chu/`, cả hai do `tools/tao_chu.py` sinh), `am/` (giọng, nhạc), `co/` (cờ) |
| `ios/` | SwiftUI + XcodeGen. Hình ở `Assets.xcassets`: `MQ_*` hình vẽ, `MQT_*` giống thật |
| `android/` | Kotlin thuần View, không thư viện ngoài. Hình WebP sinh từ iOS bằng `tools/tao_hinh_android.py` |
| `store/` | `mo_ta.py` (giới thiệu 25 tiếng → `mo-ta.json`), `nop_ios.py`, `nop_play.py` |
| `tools/` | Icon, chữ, cắt + kiểm giọng, chụp màn hình |

## Luật nội dung
- Con nào cũng thấy đủ cả thân; chỉ đọc TÊN con vật; chạm một lần = mở, chạm một lần nữa = đóng, chạm đâu trên màn cũng được (iOS).
- Hộp quà luôn ra con chưa có trong bộ sưu tập trước; đủ bộ rồi mới vòng lại, mỗi vòng ra hết mới lặp, lưu trên máy (`MQLuotMo`, iOS).
- Từ 27/12/2026 chỉ sửa bản iOS, bản Android để nguyên (chủ quán).
- Tên app chỉ dùng tiếng Anh. Lần đầu mở app mời chọn tiếng; mọi lựa chọn nhớ cho lần sau.
- Thêm tiếng: `tools/giong/` thu 60 tên → `chung/am`, thêm vào hai file JSON + cờ + `project.yml` + `store/mo_ta.py`; test hai bản kiểm đủ file.
- Thêm/đổi hình: sửa trong `Assets.xcassets` rồi chạy `tools/tao_hinh_android.py`.

## Build
- iOS: GitHub Actions `ios.yml` — push thì test + chụp màn; chạy tay `phat_hanh=true` để ký và tải lên, `chup=true` để chụp đủ ảnh store.
- Android (`JAVA_HOME` = JDK 17): `gradlew testDebugUnitTest bundleRelease`; ký bằng `android/keystore.properties` (không commit).

## Giấy phép
Bản iOS: mọi hình con vật (hình vẽ lẫn giống thật) và hộp quà vẽ bằng Gemini. Bản Android: hình vẽ phần lớn là Fluent Emoji (MIT, xem `chung/MQGiayPhepFluentEmoji.txt`), còn lại và hình giống thật vẽ bằng Gemini — chạy `tools/tao_hinh_android.py` là kéo hình iOS mới sang. Giọng: Vivibe (vi, ja, id —
bé thật) và Google Gemini TTS (22 tiếng còn lại, `tools/giong/cat_dai.py` nâng về tầm giọng bé, tối đa 1,2 lần; mỗi từ chọn lượt máy nghe rõ nhất). Nhạc và tiếng động tự tổng hợp.
