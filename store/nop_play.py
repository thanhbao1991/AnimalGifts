"""Hồ sơ Google Play của Animal Gifts qua Google Play Developer API.

  python nop_play.py xem                          # các bản đang có
  python nop_play.py hoso <thư mục ảnh>           # chữ 25 tiếng + biểu tượng + bìa + ảnh (<thư mục>/<tiếng>-<1..5>.png, tablet/en-*.png)
  python nop_play.py ban <file.aab> <track>       # tải bản lên track (internal | alpha | production)
App phải tạo trước trên Play Console và cấp quyền cho tài khoản dịch vụ play-publisher. Các tờ khai (độ tuổi, Data safety, đối
tượng ≤5 tuổi, nước phát hành) làm trên web. App còn ở trạng thái nháp thì Google chỉ nhận bản "draft".
"""
import glob, io, json, os, sys

from PIL import Image

sys.path.insert(0, r"D:\Code\scripts")
import play_api as p  # noqa: E402

sys.stdout.reconfigure(encoding="utf-8"); sys.stderr.reconfigure(encoding="utf-8")
GOI = "com.denncoffee.animalgifts"
p.BASE, p.UPLOAD = (x.replace("com.denncoffee.appdathang", GOI) for x in (p.BASE, p.UPLOAD))
DAY = os.path.dirname(os.path.abspath(__file__))
CHU = json.load(open(os.path.join(DAY, "mo-ta.json"), encoding="utf-8"))


def day_anh(e, tieng, loai, tep):
    p.call("DELETE", f"/edits/{e}/listings/{tieng}/{loai}")
    for f in tep:
        d = open(f, "rb").read()
        if loai.endswith("Screenshots"):   # JPEG cho nhẹ; Google không nhận ảnh có kênh trong suốt
            b = io.BytesIO(); Image.open(f).convert("RGB").save(b, "JPEG", quality=92); d = b.getvalue()
        p.call("POST", f"{p.UPLOAD}/edits/{e}/listings/{tieng}/{loai}?uploadType=media", data=d,
               headers={"Content-Type": "image/jpeg" if loai.endswith("Screenshots") else "image/png"})


def ho_so(thu_muc):
    # Email liên hệ công khai: lấy đúng email đang ghi ở app Đenn Coffee (chủ quán đồng ý 27/12/2026).
    cu = p.BASE.replace(GOI, "com.denncoffee.appdathang"); ec = p.call("POST", f"{cu}/edits", {})["id"]
    email = p.call("GET", f"{cu}/edits/{ec}/details")["contactEmail"]; p.call("DELETE", f"{cu}/edits/{ec}")
    e = p.edit()
    p.call("PUT", f"/edits/{e}/details", {"defaultLanguage": "en-US", "contactEmail": email,
                                          "contactWebsite": "https://api.denncoffee.com/support/animal-gifts.html"})
    for ma, x in CHU.items():
        t = x["play"]
        p.call("PUT", f"/edits/{e}/listings/{t}", {"language": t, "title": x["ten"], "shortDescription": x["ngan"], "fullDescription": x["moTaPlay"]})
        anh = sorted(glob.glob(f"{thu_muc}/{ma}-[1-5].png"))
        if anh: day_anh(e, t, "phoneScreenshots", anh)
        print(t, len(anh), "ảnh", flush=True)
    day_anh(e, "en-US", "icon", [f"{DAY}/anh/play-icon-512.png"])
    day_anh(e, "en-US", "featureGraphic", [f"{DAY}/anh/play-bia-1024x500.png"])
    for loai in ("sevenInchScreenshots", "tenInchScreenshots"):
        day_anh(e, "en-US", loai, sorted(glob.glob(f"{thu_muc}/tablet/en-[1-5].png")))
    p.commit(e)


def ban(aab, track):
    e = p.edit()
    with open(aab, "rb") as f:
        b = p.call("POST", f"{p.UPLOAD}/edits/{e}/bundles?uploadType=media", data=f, headers={"Content-Type": "application/octet-stream"})
    p.call("PUT", f"/edits/{e}/tracks/{track}", {"track": track, "releases": [{
        "versionCodes": [str(b["versionCode"])], "status": os.environ.get("TRANG_THAI", "completed"),
        "releaseNotes": [{"language": "en-US", "text": "First release."}, {"language": "vi", "text": "Bản phát hành đầu tiên."}]}]})
    p.commit(e)
    print("đã tải bản", b["versionCode"], "lên", track)


if __name__ == "__main__":
    lenh = sys.argv[1] if len(sys.argv) > 1 else ""
    if lenh == "xem": e = p.edit(); p.show_tracks(e); p.call("DELETE", f"/edits/{e}")
    elif lenh == "hoso": ho_so(sys.argv[2])
    elif lenh == "ban": ban(sys.argv[2], sys.argv[3])
    else: print(__doc__)
