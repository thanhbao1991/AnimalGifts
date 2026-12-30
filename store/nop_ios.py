"""Hồ sơ App Store của Animal Gifts qua App Store Connect API (hồ sơ app + mục "App Privacy" thì phải làm trên web).

  python nop_ios.py hoso                 # chữ 24 tiếng, mục Giáo dục + Trẻ em ≤5 tuổi, miễn phí, mọi nước trừ Trung Quốc
  python nop_ios.py anh <thư mục>        # <thư mục>/{iphone,ipad}/<tiếng>-<1..5>.png → ảnh giới thiệu
  python nop_ios.py nop <số build>       # gắn build + nộp duyệt, duyệt xong tự phát hành
Chạy lại được: thứ có rồi thì cập nhật, không tạo trùng. Khoá API nằm ngoài repo (D:/Code/scripts/asc_api.py).
Trung Quốc đại lục đòi giấy phép ICP nên bỏ ra. Người liên hệ duyệt app chép từ app Đenn Coffee.
"""
import concurrent.futures as cf, glob, hashlib, json, os, sys, time
import requests

sys.path.insert(0, r"D:\Code\scripts")
from asc_api import token  # noqa: E402

sys.stdout.reconfigure(encoding="utf-8"); sys.stderr.reconfigure(encoding="utf-8")
GOC = "https://api.appstoreconnect.apple.com"
BUNDLE, PHIEN_BAN = "com.denncoffee.animalgifts", "1.1.0"
DAT_HANG = "6818861243"
WEB = "https://api.denncoffee.com/{}/animal-gifts.html"
CHU = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mo-ta.json"), encoding="utf-8"))
CHU = {x["appStore"]: {**x, "ma": ma} for ma, x in CHU.items() if x["appStore"]}
KHUNG = {"iphone": "APP_IPHONE_67", "ipad": "APP_IPAD_PRO_3GEN_129"}


def goi(method, path, body=None, bo_qua=(), **params):
    for lan in range(8):   # Apple hay trả 500 ngẫu nhiên
        r = requests.request(method, GOC + path, params=params, json=body, headers={"Authorization": "Bearer " + token()})
        if r.status_code < 400:
            return r.json() if r.text else {}
        if r.status_code in bo_qua:
            return None
        if r.status_code < 500 and r.status_code != 429:
            break
        time.sleep(3 + lan * 3)
    sys.exit(f"{method} {path} {r.status_code} {r.text[:1500]}")


def tao(loai, thuoc=None, quan_he=None, path=None, **kem):
    d = {"type": loai, "attributes": thuoc or {}}
    if quan_he: d["relationships"] = {k: {"data": {"type": t, "id": i} if isinstance(i, str) else [{"type": t, "id": x} for x in i]} for k, (t, i) in quan_he.items()}
    return goi("POST", path or f"/v1/{loai}", {"data": d, **kem})["data"]


def sua(loai, id_, **thuoc):
    return goi("PATCH", f"/v1/{loai}/{id_}", {"data": {"type": loai, "id": id_, "attributes": thuoc}})


def app():
    ds = goi("GET", "/v1/apps", **{"filter[bundleId]": BUNDLE})["data"]
    if not ds: sys.exit("Chưa có hồ sơ app — tạo trên web App Store Connect trước (Apps → + → New App)")
    return ds[0]["id"]


def phien_ban(a):
    ds = goi("GET", f"/v1/apps/{a}/appStoreVersions", limit=5)["data"]
    ds = [v for v in ds if v["attributes"]["versionString"] == PHIEN_BAN] or [v for v in ds if v["attributes"]["appStoreState"] in ("PREPARE_FOR_SUBMISSION", "REJECTED", "DEVELOPER_REJECTED")]
    return ds[0]["id"] if ds else tao("appStoreVersions", {"platform": "IOS", "versionString": PHIEN_BAN}, {"app": ("apps", a)})["id"]


def cap_nhat_chu(loai, cha, loai_cha, chu):
    """Tạo/cập nhật bản dịch: chu(x) trả các ô cần ghi cho một tiếng."""
    co = {l["attributes"]["locale"]: l["id"] for l in goi("GET", f"/v1/{loai_cha}/{cha}/{loai}", limit=50)["data"]}
    quan = {"appInfos": "appInfo", "appStoreVersions": "appStoreVersion"}[loai_cha]
    for lo, x in CHU.items():
        if lo in co: sua(loai, co[lo], **chu(x))
        else: tao(loai, {"locale": lo, **chu(x)}, {quan: (loai_cha, cha)})
    print(loai, len(CHU), "tiếng")


def ho_so():
    a = app(); v = phien_ban(a)
    sua("apps", a, contentRightsDeclaration="USES_THIRD_PARTY_CONTENT")   # hình vẽ Fluent Emoji, giấy phép MIT
    info = [i for i in goi("GET", f"/v1/apps/{a}/appInfos")["data"] if i["attributes"].get("state") != "READY_FOR_DISTRIBUTION"][0]["id"]
    goi("PATCH", f"/v1/appInfos/{info}", {"data": {"type": "appInfos", "id": info, "relationships": {
        "primaryCategory": {"data": {"type": "appCategories", "id": "EDUCATION"}}}}})
    # Khai độ tuổi: không có gì trong danh sách của Apple; mục Trẻ em, nhóm 5 tuổi trở xuống.
    khai = goi("GET", f"/v1/appInfos/{info}/ageRatingDeclaration")["data"]
    cu = goi("GET", f"/v1/appInfos/{goi('GET', f'/v1/apps/{DAT_HANG}/appInfos')['data'][0]['id']}/ageRatingDeclaration")["data"]["attributes"]
    khong = {k: ("NONE" if isinstance(x, str) else False) for k, x in cu.items() if x is not None and "Override" not in k}
    sua("ageRatingDeclarations", khai["id"], **{**khong, "sharedLocation": False, "datingAndRelationships": False, "kidsAgeBand": "FIVE_AND_UNDER"})
    cap_nhat_chu("appInfoLocalizations", info, "appInfos", lambda x: dict(name=x["ten"], subtitle=x["phu"], privacyPolicyUrl=WEB.format("privacy")))
    cap_nhat_chu("appStoreVersionLocalizations", v, "appStoreVersions", lambda x: dict(description=x["moTa"], keywords=x["tuKhoa"], supportUrl=WEB.format("support")))
    sua("appStoreVersions", v, versionString=PHIEN_BAN, copyright="2026 Đenn Coffee", releaseType="AFTER_APPROVAL")

    # Người liên hệ khi duyệt: chép từ app Đenn Coffee, app này không có đăng nhập.
    vd = goi("GET", f"/v1/apps/{DAT_HANG}/appStoreVersions", limit=1)["data"][0]["id"]
    c = goi("GET", f"/v1/appStoreVersions/{vd}/appStoreReviewDetail")["data"]["attributes"]
    ghi = dict({k: c[k] for k in ("contactFirstName", "contactLastName", "contactPhone", "contactEmail")}, demoAccountRequired=False, notes=(
        "Animal Gifts is made for children aged 5 and under. It needs no sign-in and no network connection.\n"
        "- Tap anywhere to open the gift box and hear the animal's name; tap again to close it. To hear a name again, open My animals.\n"
        "- The app has no user-generated content and no AI generation: no prompts, uploads, accounts, chat or sharing. All 90 animals are fixed files in the app.\n"
        "- The gifts are free and unlimited; nothing can be bought.\n"
        "- For parents: press and hold the round info button (top right) for one second. The only external link (our privacy policy) is there, behind a multiplication question. Parents can also hide animals there.\n"
        "- The realistic pictures were made with AI tools during development and the voices are synthesized; both are bundled with the app and described on the parents page."))
    cu = goi("GET", f"/v1/appStoreVersions/{v}/appStoreReviewDetail", bo_qua=(404,))
    if cu and cu.get("data"): sua("appStoreReviewDetails", cu["data"]["id"], **ghi)
    else: tao("appStoreReviewDetails", ghi, {"appStoreVersion": ("appStoreVersions", v)})

    # Miễn phí ở mọi nước.
    if not (goi("GET", f"/v1/apps/{a}/appPriceSchedule", bo_qua=(404,), include="manualPrices") or {}).get("included"):
        diem = [p for p in goi("GET", f"/v1/apps/{a}/appPricePoints", limit=20, **{"filter[territory]": "USA"})["data"] if float(p["attributes"]["customerPrice"]) == 0][0]["id"]
        goi("POST", "/v1/appPriceSchedules", {"data": {"type": "appPriceSchedules", "relationships": {
            "app": {"data": {"type": "apps", "id": a}}, "baseTerritory": {"data": {"type": "territories", "id": "USA"}},
            "manualPrices": {"data": [{"type": "appPrices", "id": "${gia}"}]}}}, "included": [{"type": "appPrices", "id": "${gia}",
            "attributes": {"startDate": None}, "relationships": {"appPricePoint": {"data": {"type": "appPricePoints", "id": diem}}}}]})
        print("giá: miễn phí")
    if not (goi("GET", f"/v1/apps/{a}/appAvailabilityV2", bo_qua=(404,)) or {}).get("data"):
        nuoc = [t["id"] for t in goi("GET", "/v1/territories", limit=200)["data"]]
        goi("POST", "/v2/appAvailabilities", {"data": {"type": "appAvailabilities", "attributes": {"availableInNewTerritories": True}, "relationships": {
            "app": {"data": {"type": "apps", "id": a}}, "territoryAvailabilities": {"data": [{"type": "territoryAvailabilities", "id": "${%s}" % n} for n in nuoc]}}},
            "included": [{"type": "territoryAvailabilities", "id": "${%s}" % n, "attributes": {"available": n != "CHN"},
                          "relationships": {"territory": {"data": {"type": "territories", "id": n}}}} for n in nuoc]})
        print("phát hành", len(nuoc) - 1, "nước")
    print("xong hồ sơ — còn App Privacy (Data Not Collected) bấm trên web")


def anh(thu_muc):
    v = phien_ban(app())
    loc = {l["attributes"]["locale"]: l["id"] for l in goi("GET", f"/v1/appStoreVersions/{v}/appStoreVersionLocalizations", limit=50)["data"]}

    def mot(lo, may):
        tep = sorted(glob.glob(f"{thu_muc}/{may}/{CHU[lo]['ma']}-[1-5].*"))   # .jpg nhẹ hơn .png nhiều lần; không được có kênh trong suốt
        if not tep: return f"{lo} {may}: KHÔNG CÓ ẢNH"
        bo = {b["attributes"]["screenshotDisplayType"]: b["id"] for b in goi("GET", f"/v1/appStoreVersionLocalizations/{loc[lo]}/appScreenshotSets")["data"]}
        if KHUNG[may] in bo:   # đã lên đủ đúng các file này thì bỏ qua → đứt giữa chừng cứ chạy lại
            co = [x["attributes"] for x in goi("GET", f"/v1/appScreenshotSets/{bo[KHUNG[may]]}/appScreenshots")["data"]]
            if [x["sourceFileChecksum"] for x in co] == [hashlib.md5(open(f, "rb").read()).hexdigest() for f in tep] \
               and all((x["assetDeliveryState"] or {}).get("state") in ("COMPLETE", "UPLOAD_COMPLETE") for x in co): return f"{lo} {may}: đã có"
        if KHUNG[may] in bo: goi("DELETE", f"/v1/appScreenshotSets/{bo[KHUNG[may]]}")
        b = tao("appScreenshotSets", {"screenshotDisplayType": KHUNG[may]}, {"appStoreVersionLocalization": ("appStoreVersionLocalizations", loc[lo])})["id"]
        for f in tep:
            d = open(f, "rb").read()
            s = tao("appScreenshots", {"fileName": os.path.basename(f), "fileSize": len(d)}, {"appScreenshotSet": ("appScreenshotSets", b)})
            for o in s["attributes"]["uploadOperations"]:
                requests.request(o["method"], o["url"], data=d[o["offset"]:o["offset"] + o["length"]], headers={h["name"]: h["value"] for h in o["requestHeaders"]}).raise_for_status()
            sua("appScreenshots", s["id"], uploaded=True, sourceFileChecksum=hashlib.md5(d).hexdigest())
        return f"{lo} {may}: {len(tep)} ảnh"

    with cf.ThreadPoolExecutor(int(os.environ.get("LUONG", 6))) as ex:
        for kq in ex.map(lambda x: mot(*x), [(lo, m) for lo in CHU if lo in loc for m in KHUNG]): print(kq, flush=True)


def nop(build):
    a = app(); v = phien_ban(a)
    b = goi("GET", "/v1/builds", **{"filter[app]": a, "filter[version]": build})["data"]
    if not b or b[0]["attributes"]["processingState"] != "VALID": sys.exit("build chưa VALID: chờ Apple xử lý xong rồi chạy lại")
    goi("PATCH", f"/v1/appStoreVersions/{v}/relationships/build", {"data": {"type": "builds", "id": b[0]["id"]}})
    s = goi("GET", "/v1/reviewSubmissions", **{"filter[app]": a, "filter[state]": "READY_FOR_REVIEW"})["data"]
    s = s[0]["id"] if s else tao("reviewSubmissions", {"platform": "IOS"}, {"app": ("apps", a)})["id"]
    if not goi("GET", f"/v1/reviewSubmissions/{s}/items")["data"]:
        tao("reviewSubmissionItems", quan_he={"reviewSubmission": ("reviewSubmissions", s), "appStoreVersion": ("appStoreVersions", v)})
    print("ĐÃ NỘP:", sua("reviewSubmissions", s, submitted=True)["data"]["attributes"].get("state"))


if __name__ == "__main__":
    lenh = sys.argv[1] if len(sys.argv) > 1 else ""
    if lenh == "hoso": ho_so()
    elif lenh == "anh": anh(sys.argv[2])
    elif lenh == "nop": nop(sys.argv[2])
    else: print(__doc__)
