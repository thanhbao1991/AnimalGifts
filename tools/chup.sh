#!/usr/bin/env bash
# Chụp màn hình trên máy ảo, chạy trong ios/: chup.sh iphone|ipad nhanh|store → ios/anh/<tiếng>-<n>-<tên>.png
# store: 5 ảnh cho mỗi tiếng (biến TIENG="en ja" để chụp lại vài tiếng); nhanh: đủ các màn, một tiếng, thêm máy đời cũ nhất có sẵn.
set -euo pipefail
MAY=$1; KIEU=$2; NHAC=NO; [ "$KIEU" = store ] && NHAC=YES; B=com.denncoffee.animalgifts; mkdir -p anh
xcrun simctl list runtimes; xcrun simctl list devicetypes | grep -iE 'iPhone (17 Pro Max|16 Pro Max|SE)|iPad Pro 13' || true
RT=$(xcrun simctl list runtimes | grep -oE 'com.apple.CoreSimulator.SimRuntime.iOS-26-[0-9]+' | sort -V | tail -1)
if [ "$MAY" = iphone ]; then LOAI=$(xcrun simctl list devicetypes | grep -oE 'com.apple.CoreSimulator.SimDeviceType.iPhone-1[67]-Pro-Max' | sort -V | tail -1)
else LOAI=$(xcrun simctl list devicetypes | grep -oE 'com.apple.CoreSimulator.SimDeviceType.iPad-Pro-13-inch-[A-Za-z0-9-]+' | sort -V | tail -1); fi
xcodebuild build -project AnimalGifts.xcodeproj -scheme AnimalGifts -configuration Debug -sdk iphonesimulator \
  -destination "generic/platform=iOS Simulator" -derivedDataPath build ARCHS=x86_64 ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO | tail -40
APP=build/Build/Products/Debug-iphonesimulator/AnimalGifts.app
DU=$(python3 -c "import json;print('('+','.join(x['id'] for x in json.load(open('../chung/MQTen.json')))+')')")
bat() { U=$(xcrun simctl create thu "$1" "$2"); xcrun simctl boot "$U"; xcrun simctl bootstatus "$U" >/dev/null; xcrun simctl install "$U" "$APP"
  xcrun simctl launch "$U" $B >/dev/null || true; sleep 25; }   # mở một lần cho nóng máy: lần đầu hay chụp trúng màn hình chính
# chup <tên file> <tham số app…>
chup() { local f=$1; shift
  # Máy ảo trên runner Intel có khi 10–20 giây mới vẽ xong; màn trống nén còn rất nhỏ → chụp lại tới khi đủ to, lâu quá thì mở lại app.
  for _ in 1 2 3 4; do
    xcrun simctl terminate "$U" $B 2>/dev/null || true; xcrun simctl launch "$U" $B "$@" >/dev/null || true
    for _ in $(seq 15); do sleep 2; xcrun simctl io "$U" screenshot "anh/$f.png" >/dev/null 2>&1 || continue; [ "$(stat -f%z "anh/$f.png")" -gt 250000 ] && break 2; done
    echo "MÀN TRỐNG quá 30 giây: $f — mở lại"
  done
  # Đố bé: câu hỏi hiện sau màn chừng một giây (máy ảo chậm gấp mấy lần) → chờ lâu hơn.
  case "$*" in *doBe*) sleep 6;; *) sleep 1;; esac
  xcrun simctl io "$U" screenshot "anh/$f.png" >/dev/null 2>&1 || true; }
man() { local n=$1 t=$2; local c=(-mq.daChonNgu YES -mq.ngu "$n" -mq.nhac "$NHAC" -mq.daMo "$DU" -mq.sao 12)
  chup "$t$n-1" "${c[@]}" -mq.tab moQua -mq.hinhThat NO -chupCon su_tu
  chup "$t$n-2" "${c[@]}" -mq.tab moQua -mq.hinhThat YES -chupCon ho
  chup "$t$n-3" "${c[@]}" -mq.tab doBe -mq.hinhThat YES
  chup "$t$n-4" "${c[@]}" -mq.tab suuTap -mq.hinhThat NO
  chup "$t$n-5" -mq.ngu "$n" -mq.nhac NO; }
bat "$LOAI" "$RT"
if [ "$KIEU" = store ]; then
  for n in ${TIENG:-en vi zh es ja fr de pt ko th id ar hi ru it tr pl nl sv el ro cs uk ms}; do man $n ""; done
else
  man en ""; man ar ""
  for t in YES NO; do chup "suutap-$t" -mq.daChonNgu YES -mq.ngu vi -mq.nhac NO -mq.daMo '(heo,trau,ngua,ho)' -mq.tab suuTap -mq.hinhThat $t; done
  chup dong -mq.daChonNgu YES -mq.ngu vi -mq.nhac NO -mq.tab moQua
  xcrun simctl shutdown "$U"
  # Máy đời cũ: bản iOS cũ nhất có sẵn trên runner + màn nhỏ nhất.
  if [ "$MAY" = iphone ]; then
    CU=$(xcrun simctl list runtimes | grep -oE 'com.apple.CoreSimulator.SimRuntime.iOS-[0-9-]+' | sort -t- -k2,2n -k3,3n | head -1)
    bat com.apple.CoreSimulator.SimDeviceType.iPhone-SE-3rd-generation "$CU"; echo "Máy cũ: $CU"; man vi "se-"
  fi
fi
ls -la anh
