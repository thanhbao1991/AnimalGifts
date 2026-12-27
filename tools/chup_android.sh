#!/usr/bin/env bash
# Chụp màn hình bản debug Android trên máy ảo: chup_android.sh <serial> <thư mục ra> <tiếng…>
# Mỗi tiếng 5 ảnh: 1 mở quà hình vẽ, 2 giống thật, 3 đố bé, 4 sưu tập, 5 chọn ngôn ngữ (lần đầu mở app).
export MSYS_NO_PATHCONV=1
A=${ADB:-/d/AndroidEmu/sdk/platform-tools/adb.exe}; S=$1; RA=$2; shift 2; P=com.denncoffee.animalgifts; mkdir -p "$RA"
mo() { local f=$1; shift; "$A" -s "$S" shell am start -S -W -n $P/.MainActivity "$@" >/dev/null; sleep "${CHO:-2}"; "$A" -s "$S" exec-out screencap -p > "$RA/$f.png"; }
for n in "$@"; do
  c=(--es ngu "$n" --ez daChonNgu true --ez nhac false --ez du true --ei sao 12)
  mo "$n-1" "${c[@]}" --ei tab 0 --ez hinhThat false --es con su_tu
  mo "$n-2" "${c[@]}" --ei tab 0 --ez hinhThat true --es con ho
  mo "$n-3" "${c[@]}" --ei tab 1 --ez hinhThat true
  mo "$n-4" "${c[@]}" --ei tab 2 --ez hinhThat false
  mo "$n-5" --ez moi true --es ngu "$n" --ez nhac false
done
