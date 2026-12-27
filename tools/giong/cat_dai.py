"""Cắt bản thu dài (AI Studio, giọng Leda, 30 tên một bản, nghỉ giữa các tên) thành từng tên.
python cat_dai.py <thư mục thu> <thư mục ra> [mã…]   — bản thu tên <tiếng><1|2>.wav. In ra bản nào không ra đúng 30 tên."""
import os, subprocess, sys, wave
from pathlib import Path
import numpy as np, imageio_ffmpeg

VAO, RA = Path(sys.argv[1]), Path(sys.argv[2]); RA.mkdir(exist_ok=True)
O = Path(__file__).resolve().parent
MA = [l.split('|')[0] for l in open(r'D:\Code\scripts\be-mo-qua\bang-ten.txt', encoding='utf-8') if l.strip() and l[0] != '#']
TEN = {l.split('|')[0]: l.strip().split('|')[1].split(',') for l in open(O / 'ten-them.txt', encoding='utf-8') if l.strip()}
DICH = float(os.environ.get("DICH", 325))   # cao độ đích (Hz): bé 4–6 tuổi. Giọng Leda là thiếu nữ, mỗi bản thu một khác (190–300) → đo rồi nâng riêng từng bản
AM_SAC = float(os.environ.get("AM_SAC", 1.1))   # âm sắc nâng tối đa chừng này (khoang miệng trẻ con ngắn hơn); cao hơn thì nguyên âm méo ("Duck" nghe thành "Jack"). Phần cao độ còn thiếu nâng riêng, giữ âm sắc
ff = imageio_ffmpeg.get_ffmpeg_exe()


def doc(p):
    with wave.open(str(p)) as f:
        y = np.frombuffer(f.readframes(f.getnframes()), '<i2').astype(float) / 32768
        return y.reshape(-1, f.getnchannels()).mean(1), f.getframerate()


def cao_do(y, sr):
    """Cao độ trung vị (Hz) của cả bản thu: tự tương quan, lấy đỉnh sớm nhất gần bằng đỉnh lớn nhất cho khỏi nhảy quãng tám."""
    n, lo, hi, m, kq = sr * 64 // 1000, sr // 600, sr // 110, np.abs(y).max(), []
    for i in range(0, len(y) - n, sr // 40):
        x = y[i:i + n] * np.hanning(n)
        if np.sqrt((x * x).mean()) < m * .06: continue
        r = np.fft.irfft(np.abs(np.fft.rfft(x, 2 * n)) ** 2); w = r[lo:hi] / (r[0] + 1e-9)
        if w.max() < .45: continue
        d = [j for j in range(1, len(w) - 1) if w[j - 1] < w[j] >= w[j + 1] and w[j] > .88 * w.max()]
        if d: kq.append(sr / (lo + d[0]))
    return float(np.median(kq))


def doan(y, b, n):
    """n đoạn có tiếng: bỏ dần ngưỡng khoảng lặng tới khi ra đúng n."""
    e = np.sqrt((y[:len(y) // b * b].reshape(-1, b) ** 2).mean(1))
    tot = []
    for nguong in (.02, .03, .015, .04, .01):
        co = e > e.max() * nguong
        for lang in (50, 40, 60, 30, 70, 25, 80):
            i = np.flatnonzero(co)
            tach = np.flatnonzero(np.diff(i) > lang)
            dau = np.r_[i[0], i[tach + 1]]; cuoi = np.r_[i[tach], i[-1]] + 1
            ds = [(a, c) for a, c in zip(dau, cuoi) if c - a >= 12]
            if len(ds) == n: return ds
            tot.append(len(ds))
    return tot


loi = 0
for p in sorted(VAO.glob('*.wav')):
    if sys.argv[3:] and p.stem not in sys.argv[3:]: continue
    ng, nua = p.stem[:-1], int(p.stem[-1]) - 1
    y, sr = doc(p); b = sr // 100
    ds = doan(y, b, 30)
    if not isinstance(ds[0], tuple):
        print('NGHI', p.stem, f'{len(y) / sr:.1f}s', sorted(set(ds))); loi += 1; continue
    f0 = cao_do(y, sr); nang = max(1, DICH / f0); sac = min(nang, AM_SAC)
    for k, (a, c) in enumerate(ds):
        z = y[max(0, a * b - b * 4):c * b + b * 10].copy(); n = b * 2
        z[:n] *= np.linspace(0, 1, n); z[-n:] *= np.linspace(1, 0, n)
        rms = np.sqrt((z[np.abs(z) > .02] ** 2).mean()); z *= min(.16 / rms, .95 / np.abs(z).max())
        z = np.concatenate([np.zeros(b * 5), z, np.zeros(b * 12)])
        subprocess.run([ff, '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(sr), '-ac', '1', '-i', '-',
                        '-af', f'asetrate={int(sr * sac)},aresample=32000,rubberband=tempo={1 / sac:.4f}:pitch={nang / sac:.4f}:formant=preserved:pitchq=quality', '-c:a', 'aac', '-b:a', '48k',
                        str(RA / f'mq_{ng}_{MA[nua * 30 + k]}.m4a')], input=(z * 32767).astype('<i2').tobytes(), check=True)
    d = [(c - a) / 100 for a, c in ds]
    print(p.stem, 'đủ 30', f'dài {min(d):.2f}–{max(d):.2f}s', f'cao độ {f0:.0f} → ×{nang:.2f}')
print('lỗi', loi)
