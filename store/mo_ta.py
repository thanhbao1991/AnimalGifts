"""Phần giới thiệu trên hai store, 25 tiếng. Chạy file này: kiểm giới hạn ký tự rồi ghi mo-ta.json (nop_*.py đọc file đó).

Mỗi tiếng: dòng phụ App Store (≤30) | mô tả ngắn Google Play (≤80) | từ khoá App Store (≤100) | mở đầu + 7 gạch đầu dòng + câu cuối.
Tên app giữ nguyên tiếng Anh ở mọi nước (chủ quán 27/12/2026). Tránh chữ "game": app nằm ở mục Giáo dục + Trẻ em.
Câu cuối nói rõ hình và giọng đọc do máy tạo — giữ lại khi sửa. App Store dùng câu cuối ở CUOI_IOS (mọi hình con vật do AI vẽ);
Google Play giữ câu cuối trong CHU vì bản Android còn hình Fluent Emoji.
"""
import json, os, sys

TEN = "Animal Gifts: First Words"
# mã trong app: (App Store, Google Play); None = store đó không có tiếng này.
MA = dict(en=("en-US", "en-US"), vi=("vi", "vi"), zh=("zh-Hans", "zh-CN"), es=("es-ES", "es-ES"), hi=("hi", "hi-IN"), ar=("ar-SA", "ar"),
          pt=("pt-BR", "pt-BR"), ru=("ru", "ru-RU"), ja=("ja", "ja-JP"), de=("de-DE", "de-DE"), fr=("fr-FR", "fr-FR"), ko=("ko", "ko-KR"),
          th=("th", "th"), id=("id", "id"), ms=("ms", "ms"), tl=(None, "fil"), tr=("tr", "tr-TR"), it=("it", "it-IT"), pl=("pl", "pl-PL"),
          uk=("uk", "uk"), nl=("nl-NL", "nl-NL"), sv=("sv", "sv-SE"), el=("el", "el-GR"), ro=("ro", "ro"), cs=("cs", "cs-CZ"))

CHU = {
"en": """Animal names in 25 languages
Open a gift, meet an animal and hear its name in 25 languages. Works offline.
toddler,baby,kids,learn,vocabulary,flashcards,sounds,preschool,zoo,farm,language,offline,speech
Tap the gift box. The lid flies off, an animal pops out, and your child hears its name.
90 animals, each shown with its whole body
Names read aloud in 25 languages: tap a flag to switch
Two picture styles: cute drawings or realistic pictures
Quiz: hear a name and find the right animal
My animals: a collection that fills up with every gift
Big buttons for small hands, and soft music you can turn off
Works offline, with no ads, no purchases, no sign-in and no data collected
The realistic pictures are AI-generated and the voices are computer-generated.""",
"vi": """Nghe tên con vật bằng 25 tiếng
Mở hộp quà, gặp con vật và nghe tên của nó bằng 25 thứ tiếng. Không cần mạng.
bé học nói,trẻ em,con vật,động vật,từ vựng,thẻ học,mầm non,tiếng anh cho bé,sở thú,mở quà
Bé chạm vào hộp quà. Nắp hộp bay lên, một con vật nhảy ra và bé nghe đọc tên của nó.
90 con vật, con nào cũng thấy đủ cả thân hình
Đọc tên bằng 25 thứ tiếng: chạm lá cờ để đổi tiếng
Hai kiểu hình: hình vẽ dễ thương hoặc hình giống thật
Đố bé: nghe tên rồi tìm đúng con vật
Sưu tập: mỗi lần mở quà là thêm một con vật bé đã gặp
Nút to vừa tay bé, có nhạc nền nhẹ và tắt được
Không cần mạng, không quảng cáo, không mua hàng, không đăng nhập, không thu thập dữ liệu
Hình giống thật do AI vẽ, giọng đọc do máy tạo.""",
"zh": """用25种语言听动物名字
打开礼物,认识一只动物,用25种语言听它的名字。无需联网。
宝宝,幼儿,儿童,认动物,识字,早教,启蒙,英语,词汇,卡片,动物园,农场,学说话,离线
宝宝点一下礼物盒,盒盖飞起,一只动物跳出来,同时听到它的名字。
90种动物,每一种都能看到完整的身体
用25种语言朗读名字,点国旗即可切换
两种图片风格:可爱插画或逼真图片
小测验:听名字,找出正确的动物
我的动物:每打开一份礼物,收藏就多一点
大按钮适合小手,轻柔音乐可以关闭
无需联网,无广告,无内购,无需登录,不收集任何数据
逼真图片由AI生成,语音由电脑合成。""",
"es": """Animales en 25 idiomas
Abre un regalo y escucha el nombre del animal en 25 idiomas. Sin internet.
bebé,niños,infantil,aprender,vocabulario,tarjetas,preescolar,zoo,granja,idiomas,hablar,inglés
Toca la caja de regalo. La tapa sale volando, aparece un animal y tu peque escucha su nombre.
90 animales, todos con el cuerpo entero
Nombres leídos en voz alta en 25 idiomas: toca una bandera para cambiar
Dos estilos de imagen: dibujos tiernos o imágenes realistas
Preguntas: escucha un nombre y busca el animal correcto
Mis animales: una colección que crece con cada regalo
Botones grandes para manos pequeñas y música suave que se puede apagar
Funciona sin internet, sin anuncios, sin compras, sin registro y sin recopilar datos
Las imágenes realistas están creadas con IA y las voces están generadas por ordenador.""",
"hi": """25 भाषाओं में जानवरों के नाम
तोहफ़ा खोलो, जानवर से मिलो और 25 भाषाओं में उसका नाम सुनो। इंटरनेट के बिना।
बच्चे,शिशु,जानवर,सीखना,शब्द,भाषा,चिड़ियाघर,प्रीस्कूल,अंग्रेज़ी,कार्ड
तोहफ़े के डिब्बे को छुओ। ढक्कन उड़ता है, एक जानवर बाहर आता है और बच्चा उसका नाम सुनता है।
90 जानवर, हर एक का पूरा शरीर दिखता है
25 भाषाओं में नाम सुनें: भाषा बदलने के लिए झंडा छुएँ
दो तरह की तस्वीरें: प्यारे चित्र या असली जैसी तस्वीरें
पहेली: नाम सुनो और सही जानवर ढूँढो
मेरे जानवर: हर तोहफ़े के साथ बढ़ता संग्रह
छोटे हाथों के लिए बड़े बटन और धीमा संगीत जिसे बंद किया जा सकता है
इंटरनेट के बिना चलता है; कोई विज्ञापन, ख़रीदारी, साइन-इन या डेटा संग्रह नहीं
असली जैसी तस्वीरें AI से बनी हैं और आवाज़ें कंप्यूटर से बनी हैं।""",
"ar": """أسماء الحيوانات بـ25 لغة
افتح الهدية وتعرّف على حيوان واسمع اسمه بـ25 لغة. يعمل دون إنترنت.
أطفال,رضيع,حيوانات,تعليم,كلمات,بطاقات,روضة,حديقة الحيوان,مزرعة,لغات,نطق,إنجليزي
المس صندوق الهدية. يطير الغطاء ويقفز حيوان ويسمع طفلك اسمه.
90 حيوانًا، يظهر كل واحد منها بجسمه الكامل
أسماء منطوقة بـ25 لغة: المس العلم لتغيير اللغة
نوعان من الصور: رسوم لطيفة أو صور واقعية
خمّن: اسمع الاسم وابحث عن الحيوان الصحيح
حيواناتي: مجموعة تكبر مع كل هدية
أزرار كبيرة لأيدٍ صغيرة وموسيقى هادئة يمكن إيقافها
يعمل دون إنترنت، بلا إعلانات ولا مشتريات ولا تسجيل دخول ولا جمع بيانات
الصور الواقعية مولّدة بالذكاء الاصطناعي والأصوات مولّدة بالحاسوب.""",
"pt": """Animais em 25 idiomas
Abra um presente e ouça o nome do animal em 25 idiomas. Sem internet.
bebê,criança,infantil,aprender,vocabulário,cartões,pré-escola,zoológico,fazenda,idiomas,falar
Toque na caixa de presente. A tampa voa, um animal aparece e a criança ouve o nome dele.
90 animais, todos com o corpo inteiro
Nomes lidos em voz alta em 25 idiomas: toque numa bandeira para trocar
Dois estilos de imagem: desenhos fofos ou imagens realistas
Perguntas: ouça um nome e encontre o animal certo
Meus animais: uma coleção que cresce a cada presente
Botões grandes para mãos pequenas e música suave que pode ser desligada
Funciona sem internet, sem anúncios, sem compras, sem login e sem coletar dados
As imagens realistas são geradas por IA e as vozes são geradas por computador.""",
"ru": """Животные на 25 языках
Откройте подарок и услышьте название животного на 25 языках. Без интернета.
малыш,дети,ребёнок,учим,слова,карточки,животные,зоопарк,ферма,языки,речь,английский
Коснитесь подарка. Крышка взлетает, появляется животное, и ребёнок слышит, как оно называется.
90 животных, каждое показано целиком
Названия звучат на 25 языках: коснитесь флага, чтобы сменить язык
Два вида картинок: милые рисунки или реалистичные изображения
Вопросы: услышь название и найди нужное животное
Мои животные: коллекция растёт с каждым подарком
Большие кнопки для маленьких рук и тихая музыка, которую можно выключить
Работает без интернета, без рекламы, покупок, входа и сбора данных
Реалистичные изображения созданы ИИ, голоса созданы компьютером.""",
"ja": """25か国語で動物のなまえ
プレゼントをあけて動物に会い、25か国語で名前を聞けます。オフライン対応。
赤ちゃん,幼児,子供,知育,動物,ことば,英語,絵カード,動物園,単語,発音,おしゃべり
プレゼントの箱をタッチすると、ふたが飛んで動物が出てきて、名前が聞こえます。
90種類の動物。どの動物も全身が見えます
25か国語で名前を読み上げ。旗をタッチして切り替え
絵は2種類。かわいいイラストとリアルな絵
クイズ。名前を聞いて正しい動物をさがします
ずかん。プレゼントをあけるたびに動物がふえます
小さな手でも押しやすい大きなボタン。やさしい音楽は消せます
オフラインで使えます。広告、課金、ログイン、データ収集はありません
リアルな絵はAIで作成し、声はコンピューターで合成しています。""",
"de": """Tiernamen in 25 Sprachen
Geschenk öffnen, Tier entdecken und seinen Namen in 25 Sprachen hören. Offline.
baby,kinder,kleinkind,lernen,wörter,tiere,bildkarten,zoo,bauernhof,sprachen,sprechen,englisch
Tippe auf das Geschenk. Der Deckel fliegt weg, ein Tier springt heraus und dein Kind hört seinen Namen.
90 Tiere, jedes mit dem ganzen Körper zu sehen
Namen in 25 Sprachen vorgelesen: zum Wechseln auf eine Flagge tippen
Zwei Bildstile: niedliche Zeichnungen oder realistische Bilder
Quiz: Namen hören und das richtige Tier finden
Meine Tiere: eine Sammlung, die mit jedem Geschenk wächst
Große Tasten für kleine Hände und sanfte Musik, die sich ausschalten lässt
Funktioniert offline, ohne Werbung, Käufe, Anmeldung und Datenerfassung
Die realistischen Bilder sind KI-generiert, die Stimmen sind computergeneriert.""",
"fr": """Les animaux en 25 langues
Ouvrez un cadeau et écoutez le nom de l'animal en 25 langues. Hors ligne.
bébé,enfant,apprendre,vocabulaire,imagier,maternelle,zoo,ferme,langues,parler,anglais,mots
Touchez le cadeau. Le couvercle s'envole, un animal apparaît et votre enfant entend son nom.
90 animaux, tous montrés en entier
Des noms lus à voix haute en 25 langues : touchez un drapeau pour changer
Deux styles d'images : dessins mignons ou images réalistes
Quiz : écouter un nom et trouver le bon animal
Mes animaux : une collection qui grandit à chaque cadeau
De gros boutons pour les petites mains et une musique douce qui peut être coupée
Fonctionne hors ligne, sans publicité, sans achats, sans connexion et sans collecte de données
Les images réalistes sont générées par IA et les voix par ordinateur.""",
"ko": """25개 언어로 듣는 동물 이름
선물을 열고 동물을 만나 25개 언어로 이름을 들어요. 인터넷이 필요 없어요.
아기,유아,어린이,동물,낱말카드,단어,영어,한글,동물원,농장,말하기,언어,유치원
선물 상자를 누르면 뚜껑이 날아가고 동물이 나타나 이름을 들려줘요.
동물 90종, 모두 온몸이 보여요
25개 언어로 이름을 읽어 줘요. 국기를 누르면 언어가 바뀌어요
두 가지 그림: 귀여운 그림 또는 실제 같은 그림
퀴즈: 이름을 듣고 알맞은 동물을 찾아요
내 동물: 선물을 열 때마다 모음이 늘어나요
작은 손에 맞는 큰 버튼, 끌 수 있는 잔잔한 음악
인터넷 없이 사용하며 광고, 구매, 로그인, 데이터 수집이 없어요
실제 같은 그림은 AI로 만들었고 목소리는 컴퓨터로 합성했어요.""",
"th": """ฟังชื่อสัตว์ 25 ภาษา
เปิดกล่องของขวัญ พบสัตว์ และฟังชื่อได้ 25 ภาษา ใช้ได้โดยไม่ต้องต่อเน็ต
เด็ก,ทารก,สัตว์,เรียนรู้,คำศัพท์,บัตรคำ,อนุบาล,สวนสัตว์,ฟาร์ม,ภาษา,ภาษาอังกฤษ,หัดพูด
แตะกล่องของขวัญ ฝากล่องจะลอยขึ้น สัตว์จะโผล่ออกมา แล้วลูกจะได้ยินชื่อของมัน
สัตว์ 90 ชนิด เห็นครบทั้งตัวทุกชนิด
อ่านชื่อให้ฟัง 25 ภาษา แตะธงเพื่อเปลี่ยนภาษา
ภาพสองแบบ: ภาพวาดน่ารักหรือภาพเหมือนจริง
ทายสัตว์: ฟังชื่อแล้วหาสัตว์ให้ถูก
สัตว์ของฉัน: สะสมเพิ่มทุกครั้งที่เปิดของขวัญ
ปุ่มใหญ่เหมาะกับมือเล็ก เพลงเบา ๆ ปิดได้
ใช้ได้โดยไม่ต้องต่อเน็ต ไม่มีโฆษณา ไม่มีการซื้อ ไม่ต้องลงชื่อเข้าใช้ ไม่เก็บข้อมูล
ภาพเหมือนจริงสร้างด้วย AI และเสียงอ่านสร้างด้วยคอมพิวเตอร์""",
"id": """Nama hewan dalam 25 bahasa
Buka kado, temui hewan, dan dengar namanya dalam 25 bahasa. Tanpa internet.
bayi,balita,anak,belajar,kosakata,kartu,paud,tk,kebun binatang,peternakan,bahasa inggris,bicara
Sentuh kotak kado. Tutupnya terbang, seekor hewan muncul, dan anak mendengar namanya.
90 hewan, semuanya terlihat utuh
Nama dibacakan dalam 25 bahasa: sentuh bendera untuk mengganti
Dua gaya gambar: gambar lucu atau gambar realistis
Tebak: dengar nama lalu cari hewan yang benar
Hewanku: koleksi yang bertambah setiap membuka kado
Tombol besar untuk tangan kecil dan musik lembut yang bisa dimatikan
Berfungsi tanpa internet, tanpa iklan, tanpa pembelian, tanpa login, tanpa pengumpulan data
Gambar realistis dibuat dengan AI dan suaranya dibuat oleh komputer.""",
"ms": """Nama haiwan dalam 25 bahasa
Buka hadiah, jumpa haiwan dan dengar namanya dalam 25 bahasa. Tanpa internet.
bayi,kanak-kanak,belajar,kosa kata,kad imbas,prasekolah,zoo,ladang,bahasa inggeris,bertutur
Sentuh kotak hadiah. Penutupnya terbang, seekor haiwan muncul dan anak anda mendengar namanya.
90 haiwan, semuanya kelihatan seluruh badan
Nama dibaca dalam 25 bahasa: sentuh bendera untuk menukar
Dua gaya gambar: lukisan comel atau gambar realistik
Teka: dengar nama dan cari haiwan yang betul
Haiwan saya: koleksi yang bertambah dengan setiap hadiah
Butang besar untuk tangan kecil dan muzik lembut yang boleh ditutup
Berfungsi tanpa internet, tanpa iklan, tanpa pembelian, tanpa log masuk, tanpa pengumpulan data
Gambar realistik dijana oleh AI dan suara dijana oleh komputer.""",
"tl": """Pangalan ng hayop, 25 wika
Buksan ang regalo at pakinggan ang pangalan ng hayop sa 25 wika. Offline.
bata,sanggol,hayop,matuto,salita,zoo,bukid,wika,ingles
Pindutin ang kahon ng regalo. Lilipad ang takip, lalabas ang isang hayop at maririnig ng bata ang pangalan nito.
90 hayop, kita ang buong katawan ng bawat isa
Binabasa ang pangalan sa 25 wika: pindutin ang bandila para magpalit
Dalawang uri ng larawan: cute na drowing o makatotohanang larawan
Hulaan: pakinggan ang pangalan at hanapin ang tamang hayop
Mga hayop ko: koleksiyong lumalaki sa bawat regalo
Malalaking pindutan para sa maliliit na kamay at banayad na musikang puwedeng patayin
Gumagana nang walang internet, walang patalastas, walang bibilhin, walang sign-in, walang kinokolektang data
Gawa ng AI ang mga makatotohanang larawan at gawa ng computer ang mga boses.""",
"tr": """25 dilde hayvan adları
Hediyeyi aç, bir hayvanla tanış ve adını 25 dilde dinle. İnternet gerekmez.
bebek,çocuk,öğrenme,kelime,kartlar,okul öncesi,hayvanat bahçesi,çiftlik,dil,konuşma,ingilizce
Hediye kutusuna dokunun. Kapak uçar, bir hayvan çıkar ve çocuğunuz adını duyar.
90 hayvan, her biri tüm gövdesiyle görünür
Adlar 25 dilde seslendirilir: değiştirmek için bir bayrağa dokunun
İki resim türü: sevimli çizimler veya gerçekçi resimler
Bilmece: adı dinle ve doğru hayvanı bul
Hayvanlarım: her hediyeyle büyüyen bir koleksiyon
Küçük eller için büyük düğmeler ve kapatılabilen yumuşak müzik
İnternetsiz çalışır; reklam, satın alma, giriş ve veri toplama yoktur
Gerçekçi resimler yapay zekâyla, sesler bilgisayarla üretilmiştir.""",
"it": """Nomi di animali in 25 lingue
Apri un regalo, incontra un animale e ascolta il suo nome in 25 lingue. Offline.
bambini,neonati,imparare,vocabolario,carte,asilo,zoo,fattoria,lingue,parlare,inglese,parole
Tocca il regalo. Il coperchio vola via, spunta un animale e il bambino ne sente il nome.
90 animali, tutti mostrati a figura intera
Nomi letti ad alta voce in 25 lingue: tocca una bandiera per cambiare
Due stili di immagini: disegni teneri o immagini realistiche
Quiz: ascolta un nome e trova l'animale giusto
I miei animali: una raccolta che cresce a ogni regalo
Pulsanti grandi per mani piccole e musica dolce che si può spegnere
Funziona offline, senza pubblicità, acquisti, accesso né raccolta di dati
Le immagini realistiche sono generate dall'IA e le voci dal computer.""",
"pl": """Zwierzęta w 25 językach
Otwórz prezent, poznaj zwierzę i posłuchaj jego nazwy w 25 językach. Offline.
dziecko,maluch,nauka,słówka,karty,przedszkole,zoo,farma,języki,mówienie,angielski,niemowlę
Dotknij prezentu. Pokrywka odlatuje, wyskakuje zwierzę, a dziecko słyszy jego nazwę.
90 zwierząt, każde pokazane w całości
Nazwy czytane na głos w 25 językach: dotknij flagi, aby zmienić
Dwa rodzaje obrazków: urocze rysunki lub realistyczne obrazy
Quiz: posłuchaj nazwy i znajdź właściwe zwierzę
Moje zwierzęta: kolekcja, która rośnie z każdym prezentem
Duże przyciski dla małych rączek i cicha muzyka, którą można wyłączyć
Działa offline, bez reklam, zakupów, logowania i zbierania danych
Realistyczne obrazy wygenerowała AI, a głosy komputer.""",
"uk": """Назви тварин 25 мовами
Відкрийте подарунок і почуйте назву тварини 25 мовами. Без інтернету.
малюк,діти,дитина,вчимо,слова,картки,тварини,зоопарк,ферма,мови,мовлення,англійська
Торкніться подарунка. Кришка злітає, з'являється тварина, і дитина чує її назву.
90 тварин, кожну видно повністю
Назви звучать 25 мовами: торкніться прапора, щоб змінити мову
Два види картинок: милі малюнки або реалістичні зображення
Запитання: почуй назву й знайди правильну тварину
Мої тварини: колекція зростає з кожним подарунком
Великі кнопки для маленьких рук і тиха музика, яку можна вимкнути
Працює без інтернету, без реклами, покупок, входу та збору даних
Реалістичні зображення створено ШІ, голоси створено комп'ютером.""",
"nl": """Dierennamen in 25 talen
Open een cadeau, ontmoet een dier en hoor de naam in 25 talen. Werkt offline.
baby,peuter,kinderen,leren,woordjes,kaarten,dieren,dierentuin,boerderij,talen,praten,engels
Tik op het cadeau. Het deksel vliegt eraf, er springt een dier uit en je kind hoort de naam.
90 dieren, allemaal helemaal in beeld
Namen voorgelezen in 25 talen: tik op een vlag om te wisselen
Twee soorten plaatjes: schattige tekeningen of realistische plaatjes
Quiz: luister naar de naam en zoek het juiste dier
Mijn dieren: een verzameling die groeit met elk cadeau
Grote knoppen voor kleine handen en zachte muziek die uit kan
Werkt offline, zonder reclame, aankopen, inloggen of gegevensverzameling
De realistische plaatjes zijn met AI gemaakt en de stemmen door de computer.""",
"sv": """Djurens namn på 25 språk
Öppna en present, möt ett djur och hör dess namn på 25 språk. Fungerar offline.
bebis,barn,småbarn,lära,ord,kort,förskola,djur,djurpark,bondgård,språk,prata,engelska
Tryck på presenten. Locket flyger av, ett djur hoppar fram och ditt barn hör vad det heter.
90 djur, alla visas med hela kroppen
Namnen läses upp på 25 språk: tryck på en flagga för att byta
Två bildstilar: gulliga teckningar eller realistiska bilder
Frågelek: lyssna på namnet och hitta rätt djur
Mina djur: en samling som växer med varje present
Stora knappar för små händer och mjuk musik som går att stänga av
Fungerar offline, utan reklam, köp, inloggning eller datainsamling
De realistiska bilderna är AI-genererade och rösterna är datorgenererade.""",
"el": """Ονόματα ζώων σε 25 γλώσσες
Άνοιξε το δώρο και άκου το όνομα του ζώου σε 25 γλώσσες. Εκτός σύνδεσης.
μωρό,παιδιά,νήπιο,μαθαίνω,λέξεις,κάρτες,ζώα,ζωολογικός κήπος,φάρμα,γλώσσες,ομιλία,αγγλικά
Αγγίξτε το δώρο. Το καπάκι πετάει, εμφανίζεται ένα ζώο και το παιδί ακούει το όνομά του.
90 ζώα, όλα με ολόκληρο το σώμα τους
Ονόματα που διαβάζονται σε 25 γλώσσες: αγγίξτε μια σημαία για αλλαγή
Δύο είδη εικόνων: χαριτωμένα σχέδια ή ρεαλιστικές εικόνες
Κουίζ: άκουσε το όνομα και βρες το σωστό ζώο
Τα ζώα μου: μια συλλογή που μεγαλώνει με κάθε δώρο
Μεγάλα κουμπιά για μικρά χέρια και απαλή μουσική που κλείνει
Λειτουργεί εκτός σύνδεσης, χωρίς διαφημίσεις, αγορές, σύνδεση λογαριασμού ή συλλογή δεδομένων
Οι ρεαλιστικές εικόνες δημιουργήθηκαν με ΤΝ και οι φωνές από υπολογιστή.""",
"ro": """Nume de animale în 25 de limbi
Deschide un cadou și ascultă numele animalului în 25 de limbi. Offline.
bebeluș,copii,învățare,cuvinte,cartonașe,grădiniță,animale,zoo,fermă,limbi,vorbire,engleză
Atinge cutia de cadou. Capacul zboară, apare un animal, iar copilul îi aude numele.
90 de animale, toate arătate în întregime
Nume citite cu voce tare în 25 de limbi: atinge un steag pentru a schimba
Două stiluri de imagini: desene drăguțe sau imagini realiste
Ghicește: ascultă numele și găsește animalul potrivit
Animalele mele: o colecție care crește cu fiecare cadou
Butoane mari pentru mâini mici și muzică blândă care poate fi oprită
Funcționează offline, fără reclame, cumpărături, autentificare sau colectare de date
Imaginile realiste sunt generate de AI, iar vocile de calculator.""",
"cs": """Názvy zvířat ve 25 jazycích
Otevři dárek, poznej zvíře a poslechni si jeho název ve 25 jazycích. Offline.
miminko,děti,batole,učení,slovíčka,kartičky,školka,zvířata,zoo,farma,jazyky,mluvení,angličtina
Klepněte na dárek. Víko odletí, vyskočí zvíře a dítě uslyší, jak se jmenuje.
90 zvířat, každé je vidět celé
Názvy čtené nahlas ve 25 jazycích: jazyk změníte klepnutím na vlajku
Dva druhy obrázků: roztomilé kresby nebo realistické obrázky
Hádanka: poslechni si název a najdi správné zvíře
Moje zvířata: sbírka, která roste s každým dárkem
Velká tlačítka pro malé ruce a jemná hudba, kterou lze vypnout
Funguje offline, bez reklam, nákupů, přihlášení a sběru dat
Realistické obrázky vytvořila AI a hlasy počítač.""",
}

# Câu cuối riêng của App Store (chủ quán duyệt 01/01/2027).
CUOI_IOS = dict(l.split("|") for l in """en|The animal pictures are AI-generated and the voices are computer-generated.
vi|Hình con vật do AI vẽ, giọng đọc do máy tạo.
zh|动物图片由AI生成,语音由电脑合成。
es|Las imágenes de los animales están creadas con IA y las voces están generadas por ordenador.
hi|जानवरों की तस्वीरें AI से बनी हैं और आवाज़ें कंप्यूटर से बनी हैं।
ar|صور الحيوانات مولّدة بالذكاء الاصطناعي والأصوات مولّدة بالحاسوب.
pt|As imagens dos animais são geradas por IA e as vozes são geradas por computador.
ru|Изображения животных созданы ИИ, голоса созданы компьютером.
ja|動物の絵はAIで作成し、声はコンピューターで合成しています。
de|Die Tierbilder sind KI-generiert, die Stimmen sind computergeneriert.
fr|Les images d'animaux sont générées par IA et les voix par ordinateur.
ko|동물 그림은 AI로 만들었고 목소리는 컴퓨터로 합성했어요.
th|ภาพสัตว์สร้างด้วย AI และเสียงอ่านสร้างด้วยคอมพิวเตอร์
id|Gambar hewan dibuat dengan AI dan suaranya dibuat oleh komputer.
ms|Gambar haiwan dijana oleh AI dan suara dijana oleh komputer.
tl|Gawa ng AI ang mga larawan ng hayop at gawa ng computer ang mga boses.
tr|Hayvan resimleri yapay zekâyla, sesler bilgisayarla üretilmiştir.
it|Le immagini degli animali sono generate dall'IA e le voci dal computer.
pl|Obrazki zwierząt wygenerowała AI, a głosy komputer.
uk|Зображення тварин створено ШІ, голоси створено комп'ютером.
nl|De dierenplaatjes zijn met AI gemaakt en de stemmen door de computer.
sv|Djurbilderna är AI-genererade och rösterna är datorgenererade.
el|Οι εικόνες των ζώων δημιουργήθηκαν με ΤΝ και οι φωνές από υπολογιστή.
ro|Imaginile cu animale sunt generate de AI, iar vocile de calculator.
cs|Obrázky zvířat vytvořila AI a hlasy počítač.""".splitlines())

if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    ra, loi = {}, 0
    for ma, t in CHU.items():
        d = [x.strip() for x in t.strip().split("\n")]
        phu, ngan, tu, mo, *gach, cuoi = d
        for ten, s, gh in (("dòng phụ", phu, 30), ("mô tả ngắn", ngan, 80), ("từ khoá", tu, 100)):
            if len(s) > gh and not (ma == "tl" and ten == "dòng phụ"): loi += 1; print(f"{ma} {ten} {len(s)}/{gh}: {s}")
        if len(gach) != 7: loi += 1; print(ma, "thiếu dòng", len(gach))
        ra[ma] = dict(appStore=MA[ma][0], play=MA[ma][1], ten=TEN, phu=phu, ngan=ngan, tuKhoa=tu,
                      **{k: mo + "\n\n" + "\n".join("• " + g for g in gach) + "\n\n" + c for k, c in (("moTa", CUOI_IOS[ma]), ("moTaPlay", cuoi))})
    assert set(ra) == set(MA) == set(CUOI_IOS)
    if loi: sys.exit(f"{loi} chỗ quá dài")
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mo-ta.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(ra, f, ensure_ascii=False, indent=1)
    print("ổn", len(ra), "tiếng")
