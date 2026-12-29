extends RefCounted
# Misafirlerin sözleri: studio/tasarim/misafir_metinleri.md'den aynen. Kart 140, balon 60 karakter.
# Dizi olan söz [metin, koşul]: koşulu tutmuyorsa söylenmez. missed: sipariş kaçtı, clean: hiç kaçmadı; öbürleri guests.gd conditions.

const GUESTS := {
	"promise": {"guest": "a", "name": "Nazmi", "title": "Söz Ağızdan Çıkar",
		"offer": [
			"Geçen handa siparişimi unuttular. Üç saat bekledim. Meğer sipariş vermemişim. Yine de kırıldım.",
			"Servis yavaş, masa sallanıyor, çorba yok. Bu akşam yine geldim. Bir hafta kimseyi bekletmeyin, belki yarın da gelirim.",
			"Başkentte bir han var, siz sipariş vermeden getiriyorlar. Ne getirdikleri belli değil ama çok hızlılar.",
		],
		"accept": [
			"Not aldım. Kalemim yok ama aldım.",
			"Güzel. Acele etmeyin. Yani edin.",
			"Tamam. Beklentimi düşük tuttum, rahat olun.",
		],
		"win": [
			["Kimse beklemedi. Şikâyet edecek bir şey arıyorum.", "clean"],
			["Kusursuzdu. Çok rahatsız oldum.", "clean"],
			"Bunu başkentteki handa anlatacağım. Üzülsünler.",
		],
		"fail": [
			"Unutuldum. Artık kendimi evimde hissediyorum.",
			"Üzülmedim. Bunu herkese tek tek anlatacağım.",
			["Sipariş kaçtı. Arkasından baktım, hızlıydı.", "missed"],
		],
		"wait": [
			"Kapı güzel. Başkentte iki tane var.",
			"Beklemiyorum. Duruyorum.",
			"Şapkayı gören yol veriyor. Yol zaten boş.",
		],
		"refuse": [
			"Anlıyorum. Anlamadım ama anlıyorum.",
			"Peki. Yarın aynı saatte yine kırılırım.",
			"Başkentte de reddettiler. Ama daha hızlı.",
		],
	},
	"rival": {"guest": "b", "name": "Kadir", "title": "Karşı Hancı",
		"offer": [
			"Karşı hancıyı tanımam. Çok sevilen biriymiş. Bu hafta senden fazla bira satacakmış, öyle duydum.",
			"Buraya gizli geldim. Şu pencereden bizim han görünüyor, el sallıyorlar. Bira yarışına var mısın?",
			"Casus değilim. Casus olsam fıçıları sayardım. On dört. Bu hafta kim daha çok bira satacak, bakalım.",
		],
		"accept": [
			"Anlaştık. Beni görmedin. Görürsen selam ver.",
			"Güzel. Ben karşıya, yani uzaklara gidiyorum.",
			"El sıkışmayalım, önlüğüm görünür.",
		],
		"win": [
			"Yenildik. Yenildiler. Onlar yenildi.",
			"Bizim müşteriler sendeymiş. Ben de sendeyim.",
			"Kazandın. Karşı hancı çok üzüldü, içimden biliyorum.",
		],
		"fail": [
			"Karşı han kazandı. Nereden mi biliyorum? Sevindim.",
			"Üzülme, bir müşterini aldım. Ona iyi bakarım.",
			"Kutlama karşı handa. Yerini bilmemem lazım.",
		],
		"wait": [
			"Beni kimse tanımadı. Üç kişi adımla selam verdi.",
			"Gölgede duruyorum. Güneş dönünce taşınırım.",
			"Tabelan güzelmiş. Kaça yaptırdın? Merak değil.",
		],
		"refuse": [
			"İyi. Zaten gelmedim.",
			"Korktun demem. Karşı hancı der, ben demem.",
			"Peki. Çıkışı biliyorum, planını çizmiştim.",
		],
	},
	"dice": {"guest": "c", "name": "Rıza", "title": "Zarın Sözü",
		"offer": [
			"Eskiden zarı elimizle atardık. Şimdi kule atıyor. Biz de boş durmadık, kuleye bakıyoruz.",
			"Kuleye bir soru sordum, sekiz dedi. Soruyu hatırlamıyorum ama cevap iyi. Sen de bir sayı seç.",
			"Bir sayı söyle. Kule bu hafta üç kere derse sen haklısın. Demezse kule haksız.",
		],
		"accept": [
			"Şimdi bekliyoruz. Bu kısmında çok iyiyim.",
			"Kule duydu. Duymazdan geliyor, hep öyle yapar.",
			"Güzel sayı. Ben olsam başka derdim, sormadın.",
		],
		"win": [
			"Tuttu. Kuleye teşekkür ettim, yedi dedi.",
			"Üç kere dedi. Biri benim hatırım içindi.",
			"Haklı çıktın. Alışma, kule sevmez.",
		],
		"fail": [
			"Olmadı. Sayı iyiydi, zar yanlıştı.",
			"Kuleyle konuştum. Özür dilemiyor.",
			"Kule bütün hafta konuştu, bizim sayıya gelemedi.",
		],
		"wait": [
			"Kule demin ne dedi? Ben de ona katılıyorum.",
			"Ayakta duruyorum. Oturursam iş veriyorlar.",
			"Kupam var, gölgem var. Acelen varsa sen geç.",
		],
		"refuse": [
			"Peki. Sayımı kendime saklarım. Dokuzdu.",
			"Dert değil. Bugün iki iş yaptım, biri buydu.",
			"Olsun. Kule yine atar, bize sormuyor.",
		],
	},
}

# Aynı kişilerin başka işleri; bekleme ve ret sözü kişinin kendisinden (by) gelir
const TASKS := {
	"cook": {"by": "promise", "title": "Damak Tadı",
		"offer": [
			"Başkentte yemeği söylemeden getiriyorlar demiştim. Yemek yokmuş meğer. Burada var mı, bir hafta bakacağım.",
			"Geçen handa çorba istedim, sandalye geldi. Bu hafta tabak görmek istiyorum. Dolusunu.",
		],
		"accept": ["Peçetemi getirdim. Peçete benim değil.", "Tuzunu ben söylerim. Az derim, çok anlarsınız."],
		"win": ["Doydum. Bunu nasıl şikâyet edeceğimi bilmiyorum.", "Tabağı geri verdim. İçim elvermedi ama verdim."],
		"fail": ["Tabaklar temiz kaldı. Yıkayana sevindim.", "Aç değilim. Kırgınlık tok tutuyor."],
	},
	"caravan": {"by": "rival", "title": "Gece Kervanı",
		"offer": [
			"Hafta sonu bir kervan geçecek. Karşı hana uğramıyor, sordum. Yani sordular. Ne kadar mal hazır edersin?",
			"Kervancı tanıdık. Kim olduğumu bilmiyor, iyi anlaşıyoruz. Akşama yük istiyor, sen miktarı söyle.",
		],
		"accept": ["Söyledim. Fısıldadım, duymadıysa bağırırım.", "Tamam. Kervan gece gelir, ben gündüz bakarım."],
		"win": ["Yük gitti. Kervancı seni sordu, tanımam dedim.", "Tam saydılar. İki kere. İkincisi bendim."],
		"fail": ["Kervan boş gitti. Hafif gitti diyelim.", "Yük eksikti. Kervancı develere anlatamadı."],
	},
	"fallow": {"by": "dice", "title": "Mola Haftası",
		"offer": [
			"Bir işin adamları çok yoruldu. Biliyorum, baktım, ben de yoruldum. Bir hafta otursunlar.",
			"Dinlenmek de iştir. Yıllardır yapıyorum. Birilerine öğreteyim, bir hafta yeter.",
		],
		"accept": ["Oturdular. İlk ders tamam.", "Güzel. Ben de onlarla dinleneyim, yalnız kalmasınlar."],
		"win": ["Dinlendiler. Biri uyandırılmak istemedi, bendim.", "Bir hafta hiçbir şey olmadı. Çok güzel oldu."],
		"fail": ["Tam oturmuştuk.", "Dinlenmek yarım kaldı. O da yordu."],
	},
}

# Hikâyeler (stories.gd): bölüm sırasıyla
const STORIES := {
	"promise": {"title": "Başkentteki Han", "chapters": [
		{"offer": ["Başkentteki handa on iki yemek vardı. On biri çorbaydı. Sende iki ayrı şey yesem orayı unutacağım."],
			"accept": ["Bir kaşığım var. İkincisi için yer açtım."], "win": ["İki ayrı tabak. Başkentte buna ziyafet derler."]},
		{"offer": ["İtiraf edeyim, o handan kovuldum. Çok şikâyet ettim diye. Bir hafta kimsenin kızmadığı bir yer göreyim."],
			"accept": ["Kızanları sayacağım. Kendimi saymam."], "win": ["Kimse kızmadı. Ben bile. Alışık değilim."]},
		{"offer": ["Hiçbir handa bana masa ayırmadılar. Bir masa boş dursun, iki hafta. Oturmasam da benim olduğunu bileyim."],
			"accept": ["Köşedeki olsun. Ya da öbürü. Şaşırtın beni."], "win": ["Şapkamı bırakıyorum. Artık gidemem, başım üşür."]},
	]},
	"rival": {"title": "Karşı Han", "chapters": [
		{"offer": ["Karşı hanın yeri gizli. Haritaya bir kamp çizdim, oradan görünüyor. Ben hiç görmedim, tarif ettiler."],
			"accept": ["Sisin içinde. Işığı ben yakmadım."], "win": ["Buldun. Şaşırdım. Şaşırmış gibi yaptım."]},
		{"offer": ["Tamam, karşı hancı benim. Kimse anlamadı, değil mi? İki hafta üst üste beni geç, sözüm söz."],
			"accept": ["Bu kez saklanmıyorum. Pelerin üşüdüğüm için."], "win": ["İki hafta. Benim handa bir sandalye kaldı, o da küs."]},
		{"offer": ["Hanı kapatıyorum. Son akşam boş kadeh olmasın istiyorum ama bira sende. Garsonum da iş arıyor."],
			"accept": ["Tabelayı indirdim. Ağırmış."], "win": ["Güzel vedaydı. Garson sende, ben de sendeyim."]},
	]},
	"dice": {"title": "Zarın Dili", "chapters": [
		{"offer": ["Kule konuşur ama tek kulağın varsa az duyarsın. Jetonlarını üç ayrı işe koy, üç kulağın olsun."],
			"accept": ["Acele etme. Kule de etmiyor."], "win": ["Üç kulak oldu. Şimdi fısıltısı bile işe yarar."]},
		{"offer": ["Altı ile sekiz çok konuşur, iki ile on iki susar. Jetonunu konuşanın yanına koy, on beş kere duy."],
			"accept": ["Say. Ben parmakta kalırım, onda biter."], "win": ["On beş. Kule seni sevdi, bana hiç böyle demedi."]},
		{"offer": ["Kule yoruldu, taşı oynuyor. Onarırsan sana borçlanır. Borçlu kule istediğin sayıyı söyler."],
			"accept": ["Harcı ben karardım ama kupam dolu."], "win": ["Kule sözünü dinliyor. Bana da öğretsene."]},
	]},
}

static func task(id: String) -> Dictionary:      # {} = tanınmıyor
	if id.begins_with("s_"):
		var c := int(id.get_slice("_", 2))
		var s: Dictionary = STORIES.get(who(id), {})
		if s.is_empty() or c < 0 or c >= s["chapters"].size():
			return {}
		return GUESTS[who(id)].merged(s["chapters"][c], true).merged({"title": "%s, %d. bölüm" % [s["title"], c + 1]}, true)
	if GUESTS.has(id):
		return GUESTS[id]
	if not TASKS.has(id):
		return {}
	return GUESTS[TASKS[id]["by"]].merged(TASKS[id], true)

static func who(id: String) -> String:           # işi getiren kişi
	return id.get_slice("_", 1) if id.begins_with("s_") else (TASKS[id]["by"] if TASKS.has(id) else id)

# Sıradan misafirler: [metin, koşul], koşul boşsa her zaman
const CHATTER := [
	["Bir biraya dört buğday gidiyormuş. Ziyan olmamış.", ""],
	["Bira güzel. Söylemeyin, fiyatı artar.", ""],
	["Taverna büyüdü, bira pahalandı, kupa aynı kupa.", "tavern"],
	["Bir biralık geldim. Bitmesin diye bakıyorum.", ""],
	["Siparişim gecikirse küseceğim. Saatini de söyledim.", "order"],
	["Kule yedi dedi. Yine. Başka sayı bilmiyor.", "seven"],
	["Jetona on iki yazmışlar. Torunlar görür.", "token12"],
	["Kule durmadan zar atıyor. Kim oynuyor, bilen yok.", ""],
	["Kule konuştu, ormandan odun geldi. Sormadım.", "tree_token"],
	["Sabah geldim, akşam oldu, bir hafta geçmiş.", "week70"],
	["Ateş böcekleri çıktı. Hancı mumdan kısar artık.", "week80"],
	["Hancıya selam verdim, gitti üç işçi aldı.", "workers8"],
	["Hancı sise para verdi. Altından çim çıktı.", "empty"],
	["Hancı hiç oturmuyor. Sandalye mi yok, sorsak mı?", ""],
	["Hancı beni görünce sevindi. Keseyi de görmüştü.", ""],
	["Komşu köy bizi kıskanıyor. Gittim, haberleri yok.", ""],
	["Komşu köyde bira ucuzmuş. Yolda susuyorsun.", ""],
	["Demirciye sessiz çalış dedim. Duymadı.", "smith"],
	["Demirci bir sustu, herkes ne oldu diye baktı.", "smith"],
	["Demirci sabahtan beri dövüyor. Örs şikâyetçi değil.", "smith"],
	["Oduncu iki dal getirdi. Yürüyüşü bütün orman.", ""],
	["Çiftçi tarlayı biçti, arkasını döndü, yine çıkmış.", ""],
	["Değirmen bütün gün döndü, bir yere varamadı.", "mill"],
	["Pencereye çiçek koymuşlar. Çiçeğin yeri benden iyi.", ""],
	["Şölen varmış. Davetli değilim, erken geldim.", "feast"],
]

# Taverna içinde: [söz, konuşanın masasının türü (hot, quiet) ya da salonda duran eşya]
const INDOOR := [
	["Ocağa yakın oturdum. Önüm yaz, arkam kış.", "hot"],
	["Köşeye oturdum. Beni bulana selam söyleyin.", "quiet"],
	["Ozan tek şarkı biliyor. Ama uzun biliyor.", "sahne"],
	["Halıya basmadım, etrafından geldim. Uzun sürdü.", "hali"],
	["Saksıyla bakıştık. O daha sabırlı çıktı.", "saksi"],
]
const INDOOR_WAIT := {
	"promise": [["Flama güzel. Başkentte rüzgârı da var.", "flama"]],
	"rival": [["Yataklar yumuşak. Bizimkiler sert. Onlarınkiler.", "yatak"]],
	"dice": [["Bu masa kulenin küçüğü. Yeni yetişiyor.", "zar_masasi"]],
}
