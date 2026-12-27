"""Hình cho bản Android: đọc ảnh PNG trong ios/Sources/Assets.xcassets → WebP trong android/app/src/main/assets/hinh. python tools/tao_hinh_android.py
Chạy lại mỗi khi đổi hình bên iOS."""
import glob, os
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
G = os.path.join(os.path.dirname(__file__), '..')
RA = f'{G}/android/app/src/main/assets/hinh'
os.makedirs(RA, exist_ok=True)
HOP = dict(MQNap='hop_nap', MQThan='hop_than', MQThanTruoc='hop_truoc', MQQuaDong='hop_dong')


def mot(f):
    ten = os.path.basename(f)[:-4]
    ra = f"{RA}/{HOP.get(ten) or ten.replace('MQT_', 'mqt_').replace('MQ_', 'mq_')}.webp"
    if os.path.exists(ra) and os.path.getmtime(ra) > os.path.getmtime(f): return
    a = Image.open(f).convert('RGBA')
    a.thumbnail((720, 720), Image.LANCZOS)
    # Android 5 giải mã sai kênh trong suốt của một số WebP nén mất dữ liệu (vạch đen ngang gà con, chuột… 27/12/2026), tuỳ từng file →
    # hình vẽ nhỏ nén không mất dữ liệu. 60 hình giống thật + hộp quà hiện có đã đo sạch: đổi hình nào thì xem lại hình đó trên Android 5.
    if max(a.size) <= 256: a.save(ra, lossless=True, quality=60, method=4)
    else: a.save(ra, quality=86, method=4)


with ThreadPoolExecutor(6) as p: list(p.map(mot, glob.glob(f'{G}/ios/Sources/Assets.xcassets/MQ*.imageset/*.png')))
print(len(os.listdir(RA)), 'hình', sum(os.path.getsize(f'{RA}/{x}') for x in os.listdir(RA)) // 1024, 'KB')
