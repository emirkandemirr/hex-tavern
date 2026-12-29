extends RefCounted
# Misafirlerin sözleri: düz, tam cümle; teklif ne istendiğini söyler (0.13.0, oyuncu yorumu). Kart 140, balon 60 karakter.
# Dizi olan söz [metin, koşul]: koşulu tutmuyorsa söylenmez. missed: sipariş kaçtı, clean: hiç kaçmadı; öbürleri guests.gd conditions.

const GUESTS := {
	"promise": {"guest": "a", "name": "Nazmi", "title": "Söz Ağızdan Çıkar",
		"offer": [
			"Geçen handa üç saat bekledim, siparişimi unuttular. Senin tavernanda bir hafta kimse böyle beklemesin.",
			"Hızlı servisi severim. Bu hafta kimseyi bekletmezsen herkese seni anlatırım.",
			"Başkentteki han yemeği çok hızlı getiriyor. Bakalım sen de bu hafta o kadar hızlı olabilecek misin?",
		],
		"accept": [
			"Anlaştık. Bu hafta masaları izleyeceğim.",
			"Güzel. Lütfen acele edin.",
			"Tamam. Hafta sonunda yine konuşuruz.",
		],
		"win": [
			["Kimse beklemedi. Şikâyet edecek bir şey bulamadım.", "clean"],
			["Servis kusursuzdu. Teşekkür ederim.", "clean"],
			"Sözünü tuttun. Bunu başkentte anlatacağım.",
		],
		"fail": [
			"Olmadı. Yine bekleyen masalar vardı.",
			"Bu hafta servis yavaştı. Biraz kırıldım.",
			["Bir masa çok bekledi ve kalkıp gitti.", "missed"],
		],
		"wait": [
			"Burada bekliyorum. Senden bir isteğim var.",
			"Vaktin olunca yanıma gelir misin?",
			"Şapkamı beğendin mi? Başkentten aldım.",
		],
		"refuse": [
			"Anlıyorum. Belki başka zaman.",
			"Peki. Biraz kırıldım ama yine gelirim.",
			"Olsun. Başkentte de reddetmişlerdi.",
		],
	},
	"rival": {"guest": "b", "name": "Kadir", "title": "Karşı Hancı",
		"offer": [
			"Karşı han bu hafta senden çok bira satacakmış. Hancısını tanımam, sadece duydum. Onu geçebilir misin?",
			"Karşı handan geldim ama bu aramızda kalsın. Bu hafta bizimle bira yarışına var mısın?",
			"Ben casus değilim, fıçılarını da saymadım. Bu hafta kim daha çok bira satacak, görelim.",
		],
		"accept": [
			"Anlaştık. Beni burada görmedin.",
			"Güzel. Yarış başladı.",
			"Tamam. Karşı hana haber veririm.",
		],
		"win": [
			"Yenildik! Yani karşı han yenildi.",
			"Bu hafta bizim müşteriler hep sendeydi.",
			"Kazandın. Karşı hancı çok üzülmüş.",
		],
		"fail": [
			"Bu hafta karşı han daha çok bira sattı.",
			"Biz kazandık. Bir müşterin bize geliyor.",
			"Karşı han kutlama yapıyor. Sıra bir gün sende.",
		],
		"wait": [
			"Kimse beni tanımadı sanırım. Vaktin var mı?",
			"Gölgede bekliyorum. Sana bir teklifim var.",
			"Tabelan güzelmiş. Kaça yaptırdın?",
		],
		"refuse": [
			"Peki. Ben de buraya hiç gelmedim.",
			"Karşı hancı buna korktu der. Ben demem.",
			"Peki. Başka zaman yarışırız.",
		],
	},
	"dice": {"guest": "c", "name": "Rıza", "title": "Zarın Sözü",
		"offer": [
			"Seninle bir zar oyunu oynayalım. Bir sayı seç, üç atış hakkın var.",
			"Bugün zarlarım şanslı. Bir sayı seç, bakalım üç atışta gelecek mi?",
			"Bir sayı söyle ve zarları üç kez at. Büyük sayı seçersen ödülün de büyür.",
		],
		"accept": [
			"Hadi at bakalım. Ben izliyorum.",
			"Soldaki kâğıttan zarı atabilirsin.",
			"Güzel bir sayı seçtin. Bol şans.",
		],
		"win": [
			"Sayın geldi! Tebrik ederim.",
			"Tutturdun. Bugün şanslısın.",
			"Haklı çıktın. Zar seni sevdi.",
		],
		"fail": [
			"Bu kez olmadı. Bir dahaki sefere.",
			"Sayın gelmedi. Zar bazen böyledir.",
			"Üç atış yetmedi. Yine deneriz.",
		],
		"wait": [
			"Zarlarım cebimde. Oynamak ister misin?",
			"Seni bekliyorum. Bir oyun teklifim var.",
			"Acelem yok. İşin bitince yanıma gel.",
		],
		"refuse": [
			"Peki. Başka zaman oynarız.",
			"Dert değil. Yine sorarım.",
			"Olsun. Ben de tek başıma oynarım.",
		],
	},
}

# Aynı kişilerin başka işleri; bekleme ve ret sözü kişinin kendisinden (by) gelir
const TASKS := {
	"cook": {"by": "promise", "title": "Damak Tadı",
		"offer": [
			"Yol boyunca doğru dürüst yemek yemedim. Bu hafta tavernanda bu yemekten bol bol çıksın.",
			"Geçen handa çorba istedim, sandalye getirdiler. Bu hafta burada dolu tabaklar görmek istiyorum.",
		],
		"accept": ["Güzel. Peçetemi hazırladım.", "Teşekkürler. Mutfağına güveniyorum."],
		"win": ["Çok güzel doydum. Eline sağlık.", "Yemekler harikaydı. Tabağım bomboş."],
		"fail": ["Bu hafta yeterince yemek çıkmadı.", "Aç kaldım. Biraz da kırıldım."],
	},
	"caravan": {"by": "rival", "title": "Gece Kervanı",
		"offer": [
			"Hafta sonunda buradan bir kervan geçecek ve mal arıyor. Onlara ne kadar hazırlayabilirsin?",
			"Bir kervancı arkadaşım yük istiyor. Hafta sonuna kadar ne kadar toplayacağını sen seç.",
		],
		"accept": ["Tamam. Kervancıya haber verdim.", "Güzel. Kervan hafta sonunda gelecek."],
		"win": ["Yük yola çıktı. Kervancı çok memnun.", "Malı iki kez saydılar. Tam çıktı."],
		"fail": ["Yük yetişmedi. Kervan eksik gitti.", "Yük eksik kaldı. Kervancı üzüldü."],
	},
	"fallow": {"by": "dice", "title": "Mola Haftası",
		"offer": [
			"İşçilerinden bir grup çok yorulmuş. Onlara bir hafta izin verir misin?",
			"Herkesin dinlenmeye ihtiyacı var. Bir grup işçin bu hafta çalışmasın, sonra daha mutlu olurlar.",
		],
		"accept": ["Çok sevindiler. Hemen oturdular.", "Güzel. Ben de onlarla dinleneceğim."],
		"win": ["Hepsi güzelce dinlendi. Sağ ol.", "Bir hafta dinlendiler. Çok iyi geldi."],
		"fail": ["Tam dinleniyorlardı, iş başladı.", "Dinlenmeleri yarım kaldı."],
	},
}

# Hikâyeler (stories.gd): bölüm sırasıyla
const STORIES := {
	"promise": {"title": "Başkentteki Han", "chapters": [
		{"offer": ["Hep başkentteki handan söz ediyorum, orada sadece çorba vardı. Senin mutfağında iki ayrı yemek tatmak istiyorum."],
			"accept": ["İki yemek için de yer ayırdım."], "win": ["İkisi de güzeldi. Başkentte böylesi yoktu."]},
		{"offer": ["Sana bir şey itiraf edeyim: Çok şikâyet ettiğim için o handan kovuldum. Kimsenin kızmadığı bir hafta görmek istiyorum."],
			"accept": ["Bu hafta masaları izleyeceğim."], "win": ["Bu hafta kimse kızmadı. Ben bile."]},
		{"offer": ["Bugüne kadar hiçbir han bana masa ayırmadı. İki hafta boyunca bir masayı benim için boş tutar mısın?"],
			"accept": ["Teşekkür ederim. Bu benim için çok önemli."], "win": ["Artık evim burası. Şapkamı da duvara as."]},
	]},
	"rival": {"title": "Karşı Han", "chapters": [
		{"offer": ["Karşı hanı merak ediyor musun? Sisin içinde bir kamp var, oradan görünüyor. Haritanda işaretledim."],
			"accept": ["Haritada ışık yanan sisli yeri aç."], "win": ["Kampı buldun. Demek artık her şeyi biliyorsun."]},
		{"offer": ["Tamam, itiraf ediyorum: Karşı hancı benim. İki hafta üst üste benden çok bira satarsan yenilgiyi kabul ederim."],
			"accept": ["Artık saklanmıyorum. İyi olan kazansın."], "win": ["İki hafta üst üste kazandın. Pes ediyorum."]},
		{"offer": ["Hanımı kapatıyorum. Son akşamda herkese bira ikram etmek istiyorum. Yardım edersen garsonum yanında çalışır."],
			"accept": ["Sağ ol. Tabelayı bugün indirdim."], "win": ["Güzel bir vedaydı. Garsonum artık senin."]},
	]},
	"dice": {"title": "Zarın Dili", "chapters": [
		{"offer": ["Sana zarın sırrını öğreteceğim. Önce tavernandaki zar masasında üç ayrı hafta zar at."],
			"accept": ["Acele etme. Haftada bir kez yeter."], "win": ["Üç hafta oldu. İlk dersi bitirdin."]},
		{"offer": ["İkinci derse geçelim. Zar masasında tek atışta dokuz ya da daha fazlasını getir."],
			"accept": ["Hadi, zar masasında görüşürüz."], "win": ["Dokuzu geçtin! Zar seni gerçekten sevdi."]},
		{"offer": ["Zarlarım eskidi. Bana taştan yeni bir takım yaptırırsan, sana her hafta bir atış fazla yapmanın yolunu öğretirim."],
			"accept": ["Taş ve odun hazır olunca bana ver."], "win": ["Yeni zarlar harika. Artık sen de ustasın."]},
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
	["Bir bira için dört buğday gerekiyormuş.", ""],
	["Bira güzel. Söylemeyin, fiyatı artar.", ""],
	["Taverna büyüdü, bira pahalandı, kupa aynı kupa.", "tavern"],
	["Bir bira içmeye geldim. Bitsin istemiyorum.", ""],
	["Siparişim gecikirse kalkıp giderim.", "order"],
	["Zarı attım, masanın altına gitti. Yedi diyelim.", "dice"],
	["Sabah geldim, akşam oldu, bir hafta geçmiş.", "week70"],
	["Ateş böcekleri çıktı. Hancı mumdan kısar artık.", "week80"],
	["Hancının ne çok işçisi var.", "workers8"],
	["Hancı sisli bir yer açtı ama boş çıktı.", "empty"],
	["Hancı hiç oturmuyor. Çok çalışkan.", ""],
	["Hancı beni görünce çok sevindi.", ""],
	["Komşu köy bile bu tavernayı konuşuyor.", ""],
	["Komşu köyde bira ucuz ama burası daha güzel.", ""],
	["Demirciye sessiz çalış dedim. Duymadı.", "smith"],
	["Demirci bir sustu, herkes ne oldu diye baktı.", "smith"],
	["Demirci sabahtan beri dövüyor. Örs şikâyetçi değil.", "smith"],
	["Oduncu bütün gün odun taşıdı.", ""],
	["Çiftçi tarlayı biçti, arkasını döndü, yine çıkmış.", ""],
	["Değirmen bütün gün döndü, bir yere varamadı.", "mill"],
	["Pencereye çiçek koymuşlar. Ne güzel olmuş.", ""],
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
	"promise": [["Duvardaki flama çok yakışmış.", "flama"]],
	"rival": [["Yatakların bizim handakilerden yumuşak.", "yatak"]],
	"dice": [["Zar masan güzelmiş. Bir el atalım mı?", "zar_masasi"]],
}
