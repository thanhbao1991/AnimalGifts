"""Máy nghe lại cả bản thu dài (nhanh hơn nghe từng tên), chia chữ về từng tên theo thời gian rồi so với bảng tên.
python nghe.py <thư mục thu> <mã bản thu…>  (venv có faster-whisper). Chỗ lệch thì người/đọc kỹ lại — máy hay nghe kém từ quá ngắn."""
import sys, re, unicodedata, difflib
from pathlib import Path
O = Path(__file__).resolve().parent
sys.path.insert(0, str(O)); thu, chon = Path(sys.argv[1]), sys.argv[2:]
sys.argv = [sys.argv[0], str(thu), str(thu.parent / 'mm'), '-']      # nạp hàm của cat_dai mà không cắt gì
from cat_dai import doc, doan, TEN, MA
from faster_whisper import WhisperModel
sys.stdout.reconfigure(encoding='utf-8')
m = WhisperModel('medium', device='cpu', compute_type='int8', cpu_threads=4)


def gon(s):
    s = unicodedata.normalize('NFKD', s.lower())
    return re.sub(r'[\W_]+', '', ''.join(c for c in s if not unicodedata.combining(c)))


for k in chon:
    ng, nua = k[:-1], int(k[-1]) - 1
    y, sr = doc(thu / f'{k}.wav'); ds = doan(y, sr // 100, 30)
    segs, _ = m.transcribe(str(thu / f'{k}.wav'), language=ng, beam_size=5, word_timestamps=True, condition_on_previous_text=False)
    nghe = [''] * 30
    for s in segs:
        for w in s.words:
            g = (w.start + w.end) * 50
            nghe[min(range(30), key=lambda i: 0 if ds[i][0] <= g <= ds[i][1] else min(abs(g - ds[i][0]), abs(g - ds[i][1])))] += w.word
    lech = []
    for i in range(30):
        ten = TEN[ng][nua * 30 + i]; r = difflib.SequenceMatcher(None, gon(ten), gon(nghe[i])).ratio()
        if r < .7: lech.append(f'{MA[nua * 30 + i]}: {ten} ≠ {nghe[i].strip()}')
    print(f'== {k}: {30 - len(lech)}/30 | ' + ' | '.join(lech), flush=True)
