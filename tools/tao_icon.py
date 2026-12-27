"""Icon app + ảnh bìa Google Play cho Animal Gifts, ghép từ chính hình trong app (hộp quà mở + gấu trúc đứng trên miệng hộp).
   python tools/tao_icon.py"""
import math, os
from PIL import Image, ImageDraw, ImageFilter

GOC = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
A = os.path.join(GOC, "ios", "Sources", "Assets.xcassets")


def hinh(ten):
    return Image.open(os.path.join(A, ten + ".imageset", ten + ".png")).convert("RGBA")


def cat_vien(im):
    return im.crop(im.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox())


def co_rong(im, rong):
    return im.resize((round(rong), round(im.height * rong / im.width)), Image.LANCZOS)


def nen(w, h, tia=True, tam=None):
    tren, duoi = (92, 190, 250), (255, 226, 170)
    im = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(im)
    for y in range(h):
        t = y / (h - 1)
        d.line([(0, y), (w, y)], fill=tuple(round(a + (b - a) * t) for a, b in zip(tren, duoi)))
    im = im.convert("RGBA")
    if tia:
        lop = Image.new("RGBA", (w * 2, h * 2), (255, 255, 255, 0))
        d = ImageDraw.Draw(lop)
        cx, cy = (tam or (w / 2, h / 2))
        cx, cy, r = cx * 2, cy * 2, (w + h) * 2
        for i in range(12):
            a = math.pi * i / 6 + 0.13
            d.polygon([(cx, cy), (cx + r * math.cos(a), cy + r * math.sin(a)),
                       (cx + r * math.cos(a + math.pi / 12), cy + r * math.sin(a + math.pi / 12))], fill=(255, 255, 255, 62))
        im.alpha_composite(lop.resize((w, h), Image.LANCZOS))
    return im


def bong(im, mo, dam=90):
    b = Image.new("RGBA", im.size, (40, 20, 0, 0))
    b.putalpha(im.getchannel("A").filter(ImageFilter.GaussianBlur(mo)).point(lambda v: v * dam // 255))
    return b


def nhom(w, rong_hop, con="MQ_gau_truc", ti_con=0.80):
    """Hộp mở + con vật đứng đủ thân trên miệng hộp + nắp bay, trên khung vuông trong suốt cạnh w."""
    lop = Image.new("RGBA", (w, w), (0, 0, 0, 0))
    than = co_rong(hinh("MQThan"), rong_hop)
    truoc = co_rong(hinh("MQThanTruoc"), rong_hop)
    nap = co_rong(cat_vien(hinh("MQNap")), rong_hop * 0.56).rotate(-8, Image.BICUBIC, expand=True)
    dv = co_rong(cat_vien(hinh(con)), rong_hop * ti_con * 0.76)
    cao = than.height + dv.height * 0.86
    day = (w + cao) / 2
    x = (w - rong_hop) / 2 + rong_hop * 0.045
    y = day - than.height
    lop.alpha_composite(than, (round(x), round(y)))
    lop.alpha_composite(truoc, (round(x), round(y)))
    dx, dy = round(w / 2 - dv.width / 2 - rong_hop * 0.01), round(y + than.height * 0.20 - dv.height)
    dem = Image.new("RGBA", (w, w), (0, 0, 0, 0))
    dem.alpha_composite(dv, (dx, dy))
    lop.alpha_composite(bong(dem, w * 0.008))
    lop.alpha_composite(dem)
    return lop


def icon(w=1024):
    im = nen(w, w)
    g = nhom(w, w * 0.88)
    im.alpha_composite(bong(g, w * 0.015, 70), (0, round(w * 0.012)))
    im.alpha_composite(g)
    return im.convert("RGB")


if __name__ == "__main__":
    ic = icon()
    d = os.path.join(A, "AppIcon.appiconset")
    os.makedirs(d, exist_ok=True)
    ic.save(os.path.join(d, "icon.png"))
    with open(os.path.join(d, "Contents.json"), "w") as f:
        f.write('{"images":[{"idiom":"universal","platform":"ios","size":"1024x1024","filename":"icon.png"}],"info":{"version":1,"author":"xcode"}}')
    ic.resize((512, 512), Image.LANCZOS).save(os.path.join(GOC, "store", "anh", "play-icon-512.png"))
    # Android: lớp trước 108dp, phần chắc chắn thấy là hình tròn 66dp ở giữa.
    res = os.path.join(GOC, "android", "app", "src", "main", "res")
    os.makedirs(os.path.join(res, "drawable-nodpi"), exist_ok=True)
    lop = nhom(432, 432 * 0.60)
    lop.save(os.path.join(res, "drawable-nodpi", "icon_truoc.webp"), quality=92, method=6)
    for ten, px in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
        m = os.path.join(res, "mipmap-" + ten)
        os.makedirs(m, exist_ok=True)
        tron = ic.resize((px * 4, px * 4), Image.LANCZOS)
        mat = Image.new("L", tron.size, 0)
        ImageDraw.Draw(mat).rounded_rectangle([px * 0.16, px * 0.16, px * 3.84, px * 3.84], px * 0.8, fill=255)
        ra = Image.new("RGBA", tron.size, (0, 0, 0, 0))
        ra.paste(tron, (0, 0), mat)
        ra.resize((px, px), Image.LANCZOS).save(os.path.join(m, "ic_launcher.png"))
    # Ảnh bìa Play 1024x500: hộp ở giữa, các con đứng hai bên.
    b = nen(1024, 500, tam=(512, 260))
    b.alpha_composite(nhom(470, 440), (277, 16))
    for ten, rong, x, day in (("MQ_voi", 215, 22, 470), ("MQ_su_tu", 185, 190, 300), ("MQ_huou_cao_co", 175, 832, 300),
                              ("MQ_meo", 145, 762, 470), ("MQ_ech", 112, 904, 474), ("MQ_ga_con", 95, 232, 474)):
        if not rong:
            continue
        c = co_rong(cat_vien(hinh(ten)), rong)
        if ten == "MQ_huou_cao_co":
            c = co_rong(cat_vien(hinh(ten)), 165)
        b.alpha_composite(c, (x, day - c.height))
    b.convert("RGB").save(os.path.join(GOC, "store", "anh", "play-bia-1024x500.png"))
