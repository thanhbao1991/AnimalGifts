#!/usr/bin/env bash
# Chụp màn hình bản debug Android trên máy ảo: chup_android.sh <serial> <thư mục ra> <tiếng…>
# NHAC=true: nút Nhạc đang bật (ảnh store). Mỗi tiếng 5 ảnh: 1 mở quà hình vẽ, 2 giống thật, 3 đố bé, 4 sưu tập, 5 chọn ngôn ngữ
# (lần đầu mở app). Ảnh có sẵn và không trống thì bỏ qua → chạy lại được.
export MSYS_NO_PATHCONV=1
A=${ADB:-/d/AndroidEmu/sdk/platform-tools/adb.exe}; S=$1; RA=$2; shift 2; P=com.denncoffee.animalgifts; mkdir -p "$RA"
co() { [ -f "$RA/$1.png" ] && [ "$(stat -c%s "$RA/$1.png")" -gt "${NHO_NHAT:-90000}" ]; }   # màn chưa vẽ xong nén còn ~20 KB
mo() { local f=$1; shift; co "$f" && return
  "$A" -s "$S" shell am start -S -W -n $P/.MainActivity "$@" >/dev/null
  for _ in 1 2 3 4 5 6 7 8; do sleep "${CHO:-2}"; "$A" -s "$S" exec-out screencap -p > "$RA/$f.png"; co "$f" && break; done
  # Chờ thêm một nhịp cho phần bật lò xo đứng yên rồi mới lấy ảnh thật.
  sleep 0.7; "$A" -s "$S" exec-out screencap -p > "$RA/$f.png"; co "$f" || echo "TRỐNG: $f"; }
for n in "$@"; do
  c=(--es ngu "$n" --ez daChonNgu true --ez nhac "${NHAC:-false}" --ez du true --ei sao 12)
  mo "$n-1" "${c[@]}" --ei tab 0 --ez hinhThat false --es con su_tu
  mo "$n-2" "${c[@]}" --ei tab 0 --ez hinhThat true --es con ho
  mo "$n-3" "${c[@]}" --ei tab 1 --ez hinhThat true
  mo "$n-4" "${c[@]}" --ei tab 2 --ez hinhThat false
  mo "$n-5" --ez moi true --es ngu "$n" --ez nhac "${NHAC:-false}"
done
