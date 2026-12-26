class_name Rivals
extends RefCounted
## رقبای کامپیوتری: شخصیت، عادت، سقف قیمت و حالت قابل‌خواندن.
## «مشدی رمضون» رقیب همیشگی و کلک‌زن بازی است؛ «جواد دمدمی» از فصل ۶ و «حاج قنبر» از فصل ۸ می‌آیند.

const TRICKSTER_NAME := "مشدی رمضون"
const TRICKSTER_TAG := "رقیب همیشگی"

## cap_min / cap_max: سقف قیمت رقیب نسبت به تخمین خودش از ارزش لات.
## jump_chance: شانس اینکه یک‌جا دو پله قیمت را بالا ببرد.
## bluff: تعداد پیشنهاد الکی بالاتر از سقف واقعی (فقط کلک‌زن).
## hobby: عادت رقیب؛ در کارت رقیب نشان داده می‌شود تا بازیکن رفتارش را یاد بگیرد.
##
## رفتار هر رقیب در هر لات از بازهٔ BEHAVIOR انتخاب می‌شود (تعداد پیشنهاد، شانس ول کردن،
## پرش قیمت و چند نوبت صبر اول). پس هیچ رقیبی الگوی ثابت و قابل‌شمردن ندارد.
const PERSONAS := {
	"calc": {
		"name": "خانم دقیقی", "tag": "حسابگر", "initial": "د",
		"color": Color("#4C7BA6"),
		"cap_min": 0.44, "cap_max": 0.58, "jump_chance": 0.0, "bluff": 0,
		"hobby": "فقط تا سقف حساب‌شده‌اش می‌رود و دو پله نمی‌پرد",
		"desc": "محتاط و دقیق است. تا وقتی قیمت می‌دهد، یعنی لات را ارزشمند می‌داند.",
		"tell": "اگر یک پله از او جلو بزنی و قیمت از سقفش رد شود، بی‌صدا کنار می‌کشد.",
		"tip": "روی قیمت‌هایش حساب کن، ولی سقفش پایین است. با کمی گذشت می‌شود لات را از او گرفت.",
	},
	"hasty": {
		"name": "بهرام تنددست", "tag": "عجول", "initial": "ب",
		"color": Color("#D98032"),
		"cap_min": 0.54, "cap_max": 0.68, "jump_chance": 0.35, "bluff": 0,
		"hobby": "زود دو پله می‌پرد، ولی کم‌طاقت است و زود ول می‌کند",
		"desc": "پرانرژی است. قیمت را سریع بالا می‌برد و بعد یک‌دفعه کنار می‌کشد.",
		"tell": "اگر دو پله پرید، نزدیک آخر راهش است؛ یک پله دیگر و می‌رود.",
		"tip": "وقتی «تیز می‌رود» را دیدی نترس؛ معمولاً بعدش کنار می‌کشد.",
	},
	"trick": {
		"name": TRICKSTER_NAME, "tag": TRICKSTER_TAG, "initial": "م",
		"color": Color("#8A5FA8"),
		"cap_min": 0.46, "cap_max": 0.60, "jump_chance": 0.25, "bluff": 2,
		"hobby": "بعضی لات‌ها ۰ تا ۲ بار بی‌دلیل قیمت را بالا می‌برد تا تو را بترساند",
		"desc": "کلک‌زن است. بعضی قیمت‌هایش الکی است؛ اگر ادامه بدهی، یک‌دفعه کنار می‌کشد.",
		"tell": "بعد از قیمت الکی، اگر یک بار دیگر ادامه بدهی دیگر پول واقعی ندارد.",
		"tip": "سقف واقعی‌اش از بهرام کمتر است؛ قیمت‌های اولش را جدی نگیر.",
	},
	"collector": {
		"name": "استاد مقدم", "tag": "عتیقه‌شناس", "initial": "م",
		"color": Color("#B5892E"),
		"cap_min": 0.66, "cap_max": 0.80, "jump_chance": 0.0, "bluff": 0,
		"hobby": "روی عتیقه‌ها تا آخر می‌ماند و بالاترین سقف را دارد",
		"desc": "عتیقه‌شناس است. از فصل ۳ فقط روی جعبهٔ عتیقه، صندوق امانات، صندوقچه و صندوق بار پیدایش می‌شود.",
		"tell": "«نزدیک سقف» که شد تازه اول کارش است؛ تا حدود سه‌چهارم ارزش اسمی می‌رود.",
		"tip": "روی عتیقه‌ها یا زودتر بخر یا وارد جنگ قیمت با او نشو.",
	},
	"moody": {
		"name": "جواد دمدمی", "tag": "دمدمی", "initial": "ج",
		"color": Color("#2F8F83"),
		"cap_min": 0.50, "cap_max": 0.86, "jump_chance": 0.0, "bluff": 0,
		"hobby": "حالش هر لات فرق می‌کند: یا زود می‌ترسد یا تا نزدیک ارزش اسمی می‌رود",
		"desc": "دمدمی است. یک لات را ارزان ول می‌کند و لات بعدی را تا آخر می‌جنگد؛ از فصل ۶ می‌آید.",
		"tell": "اگر از همان اول پله‌ها را بالا می‌رود، این بار سرحال است؛ اگر ساکت است، ولش کن.",
		"tip": "قیمتش را نمی‌شود حدس زد؛ سقف خودت را نگه دار و دنبالش نرو.",
	},
	"whale": {
		"name": "حاج قنبر", "tag": "سرمایه‌دار", "initial": "ق",
		"color": Color("#B0412E"),
		"cap_min": 0.60, "cap_max": 0.76, "jump_chance": 0.0, "bluff": 0,
		"hobby": "فقط سراغ لات‌های گران می‌رود و آرام قیمت را بالا می‌برد",
		"desc": "سرمایه‌دار بازار است. از فصل ۸ فقط روی صندوق امانات، صندوقچه و صندوق بار پیدایش می‌شود.",
		"tell": "یک‌پله‌ای جلو می‌رود و هیچ‌وقت بلوف نمی‌زند؛ تا وقتی می‌رود، پول دارد.",
		"tip": "روی لات‌های گران با او وارد جنگ نشو؛ بگذار خودش قیمت را بالا ببرد یا از اول سقف کمتری بگذار.",
	},
}

## علاقهٔ هر رقیب به دسته‌های کالا؛ ضریب قیمتی که حاضر است بدهد یا بگیرد.
const THEME_INTEREST := {
	"calc": {},
	"hasty": {"وسایل خانه": 1.08, "لوازم برقی و مکانیکی": 1.05},
	"trick": {},
	"collector": {"فرش و پارچه": 1.22, "ظروف و زیورآلات": 1.25, "ساعت‌های قدیمی": 1.22, "کتاب و قاب": 1.18, "لوازم برقی و مکانیکی": 1.12},
	"moody": {},
	"whale": {"ساعت‌های قدیمی": 1.16, "ظروف و زیورآلات": 1.12, "کتاب و قاب": 1.10, "فرش و پارچه": 1.08},
}

## بازهٔ رفتار هر رقیب در یک لات. هر بار تصادفی داخل بازه انتخاب می‌شود.
## bids: بیشترین تعداد پیشنهاد در آن لات، quit: شانس ول کردن بعد از هر پیشنهاد،
## jump: شانس پرش دو پله‌ای، skip: چند نوبت اول صبر می‌کند.
const BEHAVIOR := {
	"calc": {"bids_min": 2, "bids_max": 6, "quit_min": 0.0, "quit_max": 0.10, "jump_min": 0.0, "jump_max": 0.06, "skip_min": 0, "skip_max": 1},
	"hasty": {"bids_min": 1, "bids_max": 5, "quit_min": 0.12, "quit_max": 0.38, "jump_min": 0.18, "jump_max": 0.60, "skip_min": 0, "skip_max": 2},
	"trick": {"bids_min": 2, "bids_max": 7, "quit_min": 0.04, "quit_max": 0.24, "jump_min": 0.08, "jump_max": 0.45, "skip_min": 0, "skip_max": 2},
	"collector": {"bids_min": 3, "bids_max": 9, "quit_min": 0.0, "quit_max": 0.10, "jump_min": 0.0, "jump_max": 0.25, "skip_min": 0, "skip_max": 1},
	"moody": {"bids_min": 1, "bids_max": 9, "quit_min": 0.04, "quit_max": 0.48, "jump_min": 0.05, "jump_max": 0.50, "skip_min": 0, "skip_max": 3},
	"whale": {"bids_min": 3, "bids_max": 11, "quit_min": 0.0, "quit_max": 0.08, "jump_min": 0.0, "jump_max": 0.30, "skip_min": 0, "skip_max": 1},
}


## علاقهٔ رقیب به یک دستهٔ کالا.
static func theme_interest(persona: String, theme: String) -> float:
	var table: Dictionary = THEME_INTEREST.get(persona, {})
	return float(table.get(theme, 1.0))


## فهرست رقبای یک لات را می‌سازد (۲ تا ۳ رقیب؛ کلک‌زن همیشه هست).
## grudge: کینهٔ هر رقیب (۰ تا ۵)؛ هر چه کینه بیشتر، سقفش برای این لات کمی بالاتر می‌رود.
## هر رقیب: {index, persona, name, tag, initial, color, hobby, desc, cap, jump_chance,
##           active, last_bid, bids, jumped, bluffed, bluff_left, estimate, grudge,
##           max_bids, quit_chance, skip_cycles, bluff_odds}
## capital: سرمایهٔ فعلی هر رقیب؛ سقفش از توان مالی‌اش بیشتر نمی‌شود.
static func build(value: int, rng: RandomNumberGenerator, trickster_level: int, chapter: Dictionary, container_kind: String, grudge: Dictionary = {}, capital: Dictionary = {}) -> Array[Dictionary]:
	var chapter_id := int(chapter.get("id", 1))
	var others: Array[String] = []
	if rng.randf() < 0.85:
		others.append("calc")
	if rng.randf() < 0.75:
		others.append("hasty")
	if chapter_id >= 3 and container_kind in ["antique_box", "safe_box", "chest", "crate"] and rng.randf() < 0.65:
		others.append("collector")
	if chapter_id >= 6 and rng.randf() < 0.55:
		others.append("moody")
	if chapter_id >= 8 and container_kind in ["safe_box", "chest", "crate"] and rng.randf() < 0.60:
		others.append("whale")
	if others.is_empty():
		others.append("calc" if rng.randf() < 0.5 else "hasty")
	# ترتیب تصادفی تا هر بار حال‌وهوای حراج عوض شود.
	for i in range(others.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp_o := others[i]
		others[i] = others[j]
		others[j] = tmp_o
	var max_rivals := int(chapter.get("max_rivals", 2))
	var personas: Array[String] = ["trick"]
	for persona in others:
		if personas.size() >= max_rivals:
			break
		personas.append(persona)
	for i in range(personas.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := personas[i]
		personas[i] = personas[j]
		personas[j] = tmp

	var power := float(chapter.get("rival_power", 0.0))
	var list: Array[Dictionary] = []
	for persona in personas:
		var info: Dictionary = PERSONAS[persona]
		var cap_mult := rng.randf_range(float(info["cap_min"]), float(info["cap_max"]))
		cap_mult += power
		if persona == "trick":
			# هر چند مرحله که مشدی رمضون جلو می‌رود، جسورش‌تر می‌شود؛ ولی سقف رشدش بسته است
			# تا در بازی‌های طولانی به دیوار نشکن تبدیل نشود (حداکثر ۸ پله: ۰٫۰۹+).
			cap_mult += 0.015 * (clampi(trickster_level, 1, 7) - 1)
		var hate := clampi(int(grudge.get(persona, 0)), 0, 5)
		# کینه: هر بار که از رقیبی ببری، دفعهٔ بعد سقفش را ۱٫۵٪ بالاتر می‌گذارد (حداکثر ۷٫۵٪).
		cap_mult += 0.015 * hate
		cap_mult = clampf(cap_mult, 0.25, 0.86)
		# هر لات سقف رقیب کمی بالا و پایین می‌رود تا عدد ثابت و قابل‌حفظ نباشد.
		cap_mult *= rng.randf_range(0.94, 1.06)
		cap_mult = clampf(cap_mult, 0.25, 0.86)
		var estimate := float(value) * rng.randf_range(0.92, 1.08)
		var cap_now := int(round(estimate * cap_mult))
		if capital.has(persona) and int(capital[persona]) > 0:
			cap_now = mini(cap_now, int(float(int(capital[persona])) * 0.9))
		var bluff := int(info["bluff"])
		var bluff_left := 0
		if bluff > 0:
			# گاهی اصلاً بلوف نمی‌زند، گاهی یک بار و گاهی دو بار؛ الگویش ثابت نیست.
			var bluff_roll := rng.randf()
			if bluff_roll < 0.25:
				bluff_left = 0
			elif bluff_roll < 0.70:
				bluff_left = 1
			else:
				bluff_left = mini(2, bluff)
		var beh: Dictionary = BEHAVIOR.get(persona, BEHAVIOR["calc"])
		list.append({
			"index": list.size(),
			"persona": persona,
			"name": info.name,
			"tag": TRICKSTER_TAG if persona == "trick" else info.tag,
			"initial": info.initial,
			"color": info.color,
			"hobby": info.hobby,
			"desc": info.desc,
			"cap": cap_now,
			"jump_chance": clampf(rng.randf_range(float(beh["jump_min"]), float(beh["jump_max"])) + float(info["jump_chance"]) * 0.5, 0.0, 0.65),
			"active": true,
			"last_bid": 0,
			"bids": 0,
			"jumped": 0,
			"bluffed": 0,
			"bluff_left": bluff_left,
			"bluff_odds": rng.randf_range(0.55, 0.9),
			"max_bids": rng.randi_range(int(beh["bids_min"]), int(beh["bids_max"])),
			"quit_chance": rng.randf_range(float(beh["quit_min"]), float(beh["quit_max"])),
			"skip_cycles": rng.randi_range(int(beh["skip_min"]), int(beh["skip_max"])),
			"is_trickster": persona == "trick",
			"estimate": estimate,
			"grudge": hate,
		})
	return list


## حالت قابل‌خواندن رقیب در جریان حراج (بدون لو دادن عدد سقف).
static func state_text(rival: Dictionary, current_price: int) -> String:
	if not bool(rival["active"]):
		return "کشید کنار"
	if int(rival["bids"]) == 0:
		return "تماشاگر"
	if current_price >= int(int(rival["cap"]) * 0.9):
		return "نزدیک سقف"
	if int(rival["jumped"]) > 0:
		return "تیز می‌رود"
	return "سرگرم"


## پاسخ رقیب به پیشنهاد معاملهٔ بازیکن (با لحن خودش).
## outcome: "bought" (بازیکن از او خرید)، "sold" (به او فروخت)،
## "low_offer" (قیمت بازیکن کم بود)، "too_dear" (قیمت گران بود)،
## "no_coins" (پولش کم است)، "not_today" (حالش نیست)، "no_item" (جنس ندارد).
static func trade_reply(persona: String, accepted: bool, outcome: String, item_name: String = "", price: int = 0) -> String:
	var item := item_name if item_name.contains("«") else "«%s»" % item_name
	var money := Fmt.toman(price)
	match persona:
		"calc":
			match outcome:
				"bought": return "حسابش را کردم؛ %s به %s فروخته شد." % [item, money]
				"sold": return "%s به %s می‌ارزد؛ خریدم." % [item, money]
				"low_offer": return "این قیمت با حساب‌وکتاب من نمی‌خواند؛ %s را ارزان‌تر نمی‌دهم." % item
				"too_dear": return "%s بیشتر از ارزش حساب‌شده‌ام نیست؛ %s نمی‌دهم." % [item, money]
				"no_coins": return "نقدم کم است؛ الان نمی‌توانم بخرم."
				"no_item": return "چنین قلمی در کلکسیونم نیست."
				_: return "امروز حساب‌وکتابم جور نیست؛ بعداً."
		"hasty":
			match outcome:
				"bought": return "باشه بردار! %s مال تو، %s." % [item, money]
				"sold": return "قبول! %s را به %s می‌خرم، زود بیار." % [item, money]
				"low_offer": return "این قیمت خیلی کم است! برو باور کن!"
				"too_dear": return "گران است! %s را به %s نمی‌خرم." % [item, money]
				"no_coins": return "پولم کفاف نمی‌دهد!"
				"no_item": return "ندارم! چیزی که ندارم نمی‌فروشم."
				_: return "حالش نیست، بعداً بیا!"
		"trick":
			match outcome:
				"bought": return "چشم، %s به %s مال تو؛ ببر ببینم چقدر سود می‌کنی."
				"sold": return "%s را به %s می‌خرم؛ فکر کنم سرت کلاه گذاشتم!" % [item, money]
				"low_offer": return "این قیمت را به من می‌گویی؟ حسابیت خراب است!"
				"too_dear": return "خیلی گران است دوست من؛ من که خر نیستم."
				"no_coins": return "نقدم را جای دیگری بند کردم."
				"no_item": return "این یکی را ندارم؛ خیال‌بافی نکن."
				_: return "امروز دم‌ودم ندارد؛ بعداً."
		"collector":
			match outcome:
				"bought": return "%s به %s؟ حیف است، ولی به عشق کلکسیون می‌دهم." % [item, money]
				"sold": return "%s به %s برای کلکسیونم می‌ارزد؛ خریدم." % [item, money]
				"low_offer": return "این قیمت برای چنین قلمی توهین است."
				"too_dear": return "برای %s بیشتر از این نمی‌دهم؛ ارزشش را می‌دانم." % item
				"no_coins": return "سرمایه‌ام الان در عتیقه‌ها خوابیده."
				"no_item": return "این قلم در کلکسیونم نیست."
				_: return "دستم بند فهرست کلکسیونم است؛ بعداً."
		"moody":
			match outcome:
				"bought": return "بیا، %s به %s؛ حالم امروز خوب است." % [item, money]
				"sold": return "آره بابا، %s به %s می‌خرم." % [item, money]
				"low_offer": return "حال ندارم با این قیمت مسخره کنم؛ نه."
				"too_dear": return "امروز دلم نمی‌خواهد گران بخرم."
				"no_coins": return "جیبم امروز خالی است."
				"no_item": return "ندارم بابا."
				_: return "امروز دلم نمی‌خواهد؛ فردا شاید."
		"whale":
			match outcome:
				"bought": return "%s به %s؟ قبول." % [item, money]
				"sold": return "بخر و برو؛ %s به %s برایم پولی نیست." % [item, money]
				"low_offer": return "به این مبلغ‌ها کار نمی‌کنم."
				"too_dear": return "این قیمت برای من بالاست؛ نمی‌خرم."
				"no_coins": return "سرمایه‌ام الان نقد نیست."
				"no_item": return "این قلم را ندارم."
				_: return "امروز معامله نمی‌کنم."
	return "قبول." if accepted else "نه."
