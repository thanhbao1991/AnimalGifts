#!/usr/bin/env bash
# Đo app có đứng ở màn khởi động không: tắt/mở liên tục trên máy ảo, chạy trong ios/: do_treo.sh [số lần]
# Màn trống nén còn rất nhỏ. Quá 12 giây chưa vẽ thì lấy mẫu ngăn xếp xem luồng chính đang kẹt ở đâu.
set -euo pipefail
LAN=${1:-20}; B=com.denncoffee.animalgifts; mkdir -p anh
RT=$(xcrun simctl list runtimes | grep -oE 'com.apple.CoreSimulator.SimRuntime.iOS-26-[0-9]+' | sort -V | tail -1)
xcodebuild build -project AnimalGifts.xcodeproj -scheme AnimalGifts -configuration Debug -sdk iphonesimulator \
  -destination "generic/platform=iOS Simulator" -derivedDataPath build ARCHS=x86_64 ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO | tail -3
U=$(xcrun simctl create thu com.apple.CoreSimulator.SimDeviceType.iPhone-SE-3rd-generation "$RT")
xcrun simctl boot "$U"; xcrun simctl bootstatus "$U" >/dev/null
xcrun simctl install "$U" build/Build/Products/Debug-iphonesimulator/AnimalGifts.app
TREO=0
for i in $(seq "$LAN"); do
  xcrun simctl terminate "$U" $B 2>/dev/null || true
  [ $((i % 2)) = 0 ] && N=YES || N=NO; [ $((i % 4)) -lt 2 ] && T=YES || T=NO
  D=$(date +%s); xcrun simctl launch "$U" $B -mq.daChonNgu YES -mq.ngu vi -mq.nhac $N -mq.tab moQua -mq.hinhThat $T -chupCon ho >/dev/null
  MAU=0
  while :; do
    xcrun simctl io "$U" screenshot anh/do.png >/dev/null 2>&1 || true; G=$(($(date +%s)-D))
    [ "$(stat -f%z anh/do.png)" -gt 250000 ] && break
    if [ $G -ge 12 ] && [ $MAU = 0 ]; then MAU=1; TREO=$((TREO+1)); cp anh/do.png "anh/treo-$i.png"
      sample AnimalGifts 2 -file "anh/treo-$i.txt" >/dev/null 2>&1 || true
      echo "--- lần $i kẹt ở:"; grep -m1 -A45 'Thread_.*[Mm]ain' "anh/treo-$i.txt" | cut -c1-170 || head -60 "anh/treo-$i.txt" || true; fi
    [ $G -ge 60 ] && break; sleep 1
  done
  echo "lần $i nhạc=$N hìnhThật=$T: vẽ xong sau ${G}s"
done
echo "TREO $TREO/$LAN lần"
