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
		"hobby": "۱ تا ۲ بار بی‌دلیل قیمت را بالا می‌برد تا تو را بترساند",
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


## فهرست رقبای یک لات را می‌سازد (۲ تا ۳ رقیب؛ کلک‌زن همیشه هست).
## grudge: کینهٔ هر رقیب (۰ تا ۵)؛ هر چه کینه بیشتر، سقفش برای این لات کمی بالاتر می‌رود.
## هر رقیب: {index, persona, name, tag, initial, color, hobby, desc, cap, jump_chance,
##           active, last_bid, bids, jumped, bluffed, bluff_left, estimate, grudge}
static func build(value: int, rng: RandomNumberGenerator, trickster_level: int, chapter: Dictionary, container_kind: String, grudge: Dictionary = {}) -> Array[Dictionary]:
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
		var estimate := float(value) * rng.randf_range(0.92, 1.08)
		var bluff := int(info["bluff"])
		list.append({
			"index": list.size(),
			"persona": persona,
			"name": info.name,
			"tag": TRICKSTER_TAG if persona == "trick" else info.tag,
			"initial": info.initial,
			"color": info.color,
			"hobby": info.hobby,
			"desc": info.desc,
			"cap": int(round(estimate * cap_mult)),
			"jump_chance": info.jump_chance,
			"active": true,
			"last_bid": 0,
			"bids": 0,
			"jumped": 0,
			"bluffed": 0,
			"bluff_left": rng.randi_range(1, bluff) if bluff > 0 else 0,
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
