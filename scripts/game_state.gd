extends Node
## وضعیت کلی بازی «حراج» (autoload «GameState»).
## پول بازی، بلیط‌ها، ابزارها، قلک، وام، ویترین، کلکسیون، تجربه و مرحله،
## فصل‌ها، دستاوردها، مأموریت‌های روزانه، رقیب همیشگی و ذخیرهٔ خودکار روی گوشی.
## همه‌چیز محلی و آفلاین است؛ نه سروری در کار است و نه پول واقعی.

signal coins_changed
signal tickets_changed
signal inventory_changed
signal collection_changed
signal missions_changed
signal level_changed
signal chapter_changed
signal achievements_changed
signal settings_changed
signal rivals_changed
signal orders_changed

const SAVE_VERSION := 4
const SAVE_PATH := "user://haraj_save.json"
const ITEMS_PATH := "res://data/items.json"

const MAX_TICKETS := 5
const TICKET_RECHARGE_SECONDS := 30 * 60        # هر ۳۰ دقیقه یک بلیط
const PIGGY_PERCENT := 10                       # ۱۰٪ سود خالص هر فروش به قلک می‌رود
const STARTING_COINS := 50000
const STARTING_TICKETS := 3
const MIN_COINS_TO_PLAY := 5000                 # کمتر از این = ورشکسته
const BAILOUT_COINS := 20000                    # وام نجات
const BAILOUT_DEBT := 25000                     # قرضی که باید پس داده شود
const DEBT_REPAY_PERCENT := 20                  # ۲۰٪ هر فروش به قرض می‌رود
const CLEAN_COST_PERCENT := 14                  # هزینهٔ تمیزکاری: ۱۴٪ ارزش اسمی لات
const TICKET_OVERFLOW_COINS := 8000              # جایزهٔ بلیط وقتی بلیط‌ها پر است، هر بلیط ۸٬۰۰۰ تومان می‌شود
const SALE_QUICK := 0.85                        # فروش فوری: ۸۵٪ ارزش واقعی
const SALE_CLEAN_GOOD := 1.12                   # تمیزکاری لات سالم: ۱۱۲٪ ارزش واقعی
const SALE_CLEAN_BAD := 0.95                    # تمیزکاری لات خراب: ۹۵٪ ارزش واقعی
const SALE_VITRINE := 1.20                      # ویترین: ۱۲۰٪ ارزش واقعی، پرداخت در دور بعد
const VITRINE_SLOTS := 2                        # ویترین فقط ۲ قلم جا دارد؛ بقیه باید نقد فروخته شوند
const DANGER_SUCCESS := 1.35                    # معاملهٔ خطرناک: اگر جنس برنگردد ۱۳۵٪ ارزش واقعی
const DANGER_FAIL := 0.35                       # اگر دلال جنس را برگرداند فقط ۳۵٪ ارزش واقعی
const DANGER_RISK := 0.35                       # احتمال برگشت جنس در معاملهٔ خطرناک
const LICENSE_PERCENT := 2                      # پول ورودی حراج: ۲٪ ارزش اسمی
const LICENSE_MIN := 2000
const LICENSE_MAX := 12000
const COMMISSION_PERCENT := 3                    # کارمزد حراج از برنده: ۳٪ قیمت نهایی
const SALE_CUSTOMER := 1.45                      # فروش به مشتری سفارشی: ۱۴۵٪ ارزش واقعی
const REPAIR_COST_PERCENT := 16                  # هزینهٔ بازسازی لات خراب: ۱۶٪ ارزش اسمی
const REPAIR_RECOVER_PERCENT := 88               # ارزش لات بازسازی‌شده: ۸۸٪ ارزش اسمی
const GRUDGE_MAX := 5                            # سقف کینهٔ هر رقیب
const GRUDGE_STEP := 0.015                       # هر پله کینه: ۱٫۵٪ سقف بالاتر (حداکثر ۷٫۵٪)
## سرمایهٔ پایه و ضریب ثروت هر رقیب (سرمایهٔ رقیب با فصل فعال بالا می‌رود).
const RIVAL_BASE_CAPITAL := {"calc": 150000, "hasty": 120000, "trick": 180000, "collector": 300000, "moody": 260000, "whale": 500000}
const RIVAL_WEALTH_FACTOR := {"calc": 1.2, "hasty": 1.0, "trick": 1.4, "collector": 2.2, "moody": 2.0, "whale": 3.5}
const RIVAL_OFFER_LIMIT := 3                    # حداکثر پیشنهاد باز رقبا به بازیکن
const ORDER_SLOTS := 3                           # تعداد سفارش‌های فعال مشتری‌ها
const ORDER_BONUS_PERCENT := 5                   # پاداش سفارش: ۵٪ سقف ارزش فصل فعال
const LEVEL_CAP := 30

## دسته‌بندی آیتم‌ها (از روی آیکن) که سفارش مشتری‌ها بر اساس آن است.
const THEMES := ["فرش و پارچه", "ظروف و زیورآلات", "ساعت‌های قدیمی", "کتاب و قاب", "لوازم برقی و مکانیکی", "وسایل خانه"]
const CUSTOMERS := {
	"فرش و پارچه": "حاج‌خانم فرش‌فروش",
	"ظروف و زیورآلات": "آقای زرگر",
	"ساعت‌های قدیمی": "ساعت‌ساز بازار",
	"کتاب و قاب": "کتاب‌فروش خیابان انقلاب",
	"لوازم برقی و مکانیکی": "مکانیکی پیر",
	"وسایل خانه": "خانم خانه‌دار",
}

## محصولات فروشگاه. همه با سکهٔ بازی خریده می‌شوند؛ پرداخت واقعی وجود ندارد.
const PRODUCTS := [
	{"id": "ticket1", "title": "یک بلیط حراج", "desc": "برای یک دور بازی", "price": 25000},
	{"id": "ticket3", "title": "سه بلیط حراج", "desc": "سه‌تایی و ارزان‌تر (تا سقف ۵ بلیط)", "price": 65000},
	{"id": "xray", "title": "اشعهٔ ایکس", "desc": "همهٔ آیتم‌ها و سالم یا خراب بودن لات را نشان می‌دهد", "price": 14000},
	{"id": "lens", "title": "ذره‌بین کارشناسی", "desc": "فقط می‌گوید لات سالم است یا خراب", "price": 7000},
]

## استخر مأموریت‌های روزانه. هر روز ۳ تای آن‌ها انتخاب می‌شود.
const MISSION_POOL := [
	{"id": "win_lots", "event": "lot_won", "target": 3, "title": "۳ لات را در حراج ببر", "reward": {"coins": 12000}},
	{"id": "profit_lots", "event": "profit_lot", "target": 2, "title": "از فروش ۲ لات سود کن", "reward": {"tickets": 1}},
	{"id": "beat_trickster", "event": "beat_trickster", "target": 1, "title": "یک لات را از مشدی رمضون ببر", "reward": {"coins": 8000}},
	{"id": "place_bids", "event": "bid", "target": 5, "title": "۵ بار قیمت بده", "reward": {"coins": 6000}},
	{"id": "see_lots", "event": "lot_seen", "target": 4, "title": "۴ لات را ببین", "reward": {"tickets": 1}},
	{"id": "find_rare", "event": "rare_found", "target": 1, "title": "یک آیتم کمیاب پیدا کن", "reward": {"coins": 20000}},
	{"id": "big_sale", "event": "big_sale", "target": 1, "title": "یک لات را با ۵۰٬۰۰۰ تومان سود بفروش", "reward": {"tickets": 1}},
	{"id": "clean_sale", "event": "clean_sale", "target": 1, "title": "یک لات را تمیزکاری و بفروش", "reward": {"coins": 9000}},
	{"id": "pass_lots", "event": "lot_passed", "target": 3, "title": "۳ بار بی‌خیال لات شو", "reward": {"coins": 5000}},
	{"id": "order_done", "event": "order_done", "target": 1, "title": "یک سفارش مشتری را تحویل بده", "reward": {"coins": 15000}},
	{"id": "repair_lot", "event": "repair_sale", "target": 1, "title": "یک لات خراب را بازسازی کن", "reward": {"coins": 9000}},
]

## دستاوردهای بلندمدت؛ خودکار باز می‌شوند و جایزه دارند.
const ACHIEVEMENTS := [
	{"id": "first_profit", "title": "اولین سود", "desc": "از یک لات سود کن", "metric": "profit_lots", "target": 1, "reward": {"coins": 5000}},
	{"id": "first_loss", "title": "درس گران", "desc": "از یک لات ضرر کن", "metric": "loss_lots", "target": 1, "reward": {"coins": 5000}},
	{"id": "win_10", "title": "حراج‌باز", "desc": "۱۰ لات ببر", "metric": "lots_won", "target": 10, "reward": {"coins": 15000}},
	{"id": "win_30", "title": "دلال محله", "desc": "۳۰ لات ببر", "metric": "lots_won", "target": 30, "reward": {"coins": 40000, "tickets": 1}},
	{"id": "win_75", "title": "استاد حراج", "desc": "۷۵ لات ببر", "metric": "lots_won", "target": 75, "reward": {"coins": 150000, "tickets": 2}},
	{"id": "big_deal", "title": "معاملهٔ بزرگ", "desc": "۵۰٬۰۰۰ تومان در یک لات سود کن", "metric": "big_deals", "target": 1, "reward": {"coins": 10000}},
	{"id": "huge_deal", "title": "شکار بزرگ", "desc": "۳۰۰٬۰۰۰ تومان در یک لات سود کن", "metric": "huge_deals", "target": 1, "reward": {"coins": 40000}},
	{"id": "rare_hunter", "title": "شکارچی کمیاب", "desc": "۵ آیتم کمیاب یا افسانه‌ای پیدا کن", "metric": "rare_found", "target": 5, "reward": {"tickets": 1}},
	{"id": "legend", "title": "افسانه", "desc": "یک آیتم افسانه‌ای پیدا کن", "metric": "legendary_found", "target": 1, "reward": {"coins": 50000}},
	{"id": "collector_25", "title": "کلکسیونر", "desc": "۲۵ آیتم کلکسیون کن", "metric": "discovered", "target": 25, "reward": {"coins": 20000}},
	{"id": "collector_80", "title": "دفترچهٔ کامل", "desc": "همهٔ ۱۲۰ آیتم را پیدا کن", "metric": "discovered", "target": 120, "reward": {"coins": 500000, "tickets": 3}},
	{"id": "trickster_10", "title": "مچ مشدی", "desc": "۱۰ لات را از مشدی رمضون ببر", "metric": "beat_trickster", "target": 10, "reward": {"coins": 40000}},
	{"id": "clean_sale", "title": "تمیزکار محل", "desc": "۵ بار لات را تمیزکاری و بفروش", "metric": "clean_sales", "target": 5, "reward": {"coins": 20000}},
	{"id": "order_master", "title": "مشتری‌ها راضی", "desc": "۱۰ سفارش مشتری را تحویل بده", "metric": "orders_done", "target": 10, "reward": {"coins": 50000, "tickets": 1}},
	{"id": "repair_master", "title": "دست به آچار", "desc": "۵ لات خراب را بازسازی کن", "metric": "repairs", "target": 5, "reward": {"coins": 40000}},
	{"id": "survivor", "title": "از ورشکستگی برگشتم", "desc": "ورشکست شو و وام نجات بگیر", "metric": "bankruptcies", "target": 1, "reward": {"coins": 10000}},
	{"id": "chapter_master", "title": "استاد فصل‌ها", "desc": "هر ۱۰ فصل را تمام کن", "metric": "chapters_done", "target": 10, "reward": {"coins": 1000000, "tickets": 3}},
]

# --- وضعیت ذخیره‌شونده ---
var coins: int = STARTING_COINS
var tickets: int = STARTING_TICKETS
var ticket_clock: float = 0.0
var xray: int = 0
var lens: int = 0
var piggy: int = 0
var debt: int = 0
var vitrine: Array = []                # [{name, payout}]
var collection: Dictionary = {}        # id آیتم → تعداد پیدا شدن
var stats: Dictionary = {}             # آمار کلی
var xp: int = 0
var level: int = 1
var player_wins: int = 0               # لات‌های برده‌شده (برای مرحلهٔ رقیب و نمایش)
var rival_wins: int = 0                # لات‌های برده‌شده توسط مشدی رمضون
var missions: Array = []
var mission_date: String = ""
var chapter_active: int = 1
var chapter_progress: Dictionary = {}  # "id" → {wins, profit, best_profit, rare, legendary, beat_trickster}
var chapter_done: Dictionary = {}      # "id" → true
var achievements: Dictionary = {}      # id → true
var settings: Dictionary = {"music": true, "sfx": true, "vibrate": true}
var progress_tab: String = "chapters"   # تب باز صحنهٔ فصل‌ها/دستاوردها (ذخیره نمی‌شود)
var round_pending: bool = false        # دور شروع شده و بلیطش کم شده؛ اگر نصفه رها شود برمی‌گردد
var rival_round: Dictionary = {}       # آمار رقبا در دور جاری (persona → {appeared,wins,bids,bluffed,spent})
var rival_last_round: Dictionary = {}  # آمار رقبا در دور قبل (برای صفحهٔ رقبا و منو)
var orders: Array = []                # سفارش‌های مشتری: [{id, theme, customer, bonus, xp}]
var order_seq: int = 0
var rival_grudge: Dictionary = {}     # persona → ۰..۵ (هر چه بیشتر، سقف رقیب بالاتر)
var rival_state: Dictionary = {}      # persona → {coins, wins, collection, trades, spent}
var rival_offers: Array = []          # پیشنهادهای باز رقبا به بازیکن: [{id, persona, kind, item_id, price}]
var rival_offer_seq: int = 0
var tutorial_seen: bool = false       # آموزش اول بازی یک بار نشان داده می‌شود

# --- وضعیت داخلی ---
var items: Array = []
var items_by_id: Dictionary = {}
var _last_tick_unix: float = 0.0
var _day_check_timer: float = 0.0


func _ready() -> void:
	_load_items()
	_reset_state()
	_load_save()
	ensure_orders()
	_last_tick_unix = Time.get_unix_time_from_system()
	_check_day_change()
	set_process(true)


func _process(delta: float) -> void:
	_tick_tickets()
	_day_check_timer += delta
	if _day_check_timer >= 5.0:
		_day_check_timer = 0.0
		_check_day_change()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			save_game()


# ---------------------------------------------------------------- دادهٔ آیتم‌ها

func _load_items() -> void:
	items.clear()
	items_by_id.clear()
	if not FileAccess.file_exists(ITEMS_PATH):
		push_error("فایل آیتم‌ها پیدا نشد: " + ITEMS_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ITEMS_PATH))
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("items"):
		push_error("ساختار data/items.json درست نیست.")
		return
	for raw in parsed["items"]:
		var item: Dictionary = raw
		item["value"] = int(item["value"])
		item["market_price"] = int(item["market_price"])
		item["weight"] = float(item["weight"])
		item["theme"] = item_theme_for_icon(str(item.get("icon", "box")))
		items.append(item)
		items_by_id[item["id"]] = item


func item_theme_for_icon(icon: String) -> String:
	match icon:
		"carpet":
			return "فرش و پارچه"
		"tray", "bowl", "samovar", "teapot", "coin", "ring", "jewel":
			return "ظروف و زیورآلات"
		"clock":
			return "ساعت‌های قدیمی"
		"book", "frame":
			return "کتاب و قاب"
		"radio", "phone", "typewriter", "cassette", "camera", "gramophone":
			return "لوازم برقی و مکانیکی"
		_:
			return "وسایل خانه"


func get_item(id: String) -> Dictionary:
	return items_by_id.get(id, {})


func total_items() -> int:
	return items.size()


func rare_items() -> Array:
	return items.filter(func(it: Dictionary) -> bool: return it["rarity"] in ["rare", "legendary"])


func discovered_count() -> int:
	var n := 0
	for id in collection:
		if int(collection[id]) > 0 and items_by_id.has(id):
			n += 1
	return n


func discovered_rare_count() -> int:
	var n := 0
	for it in rare_items():
		if int(collection.get(it["id"], 0)) > 0:
			n += 1
	return n


func owned_count(id: String) -> int:
	return int(collection.get(id, 0))


# ---------------------------------------------------------------- پول، بلیط، ابزار

func add_coins(amount: int) -> void:
	coins = maxi(0, coins + amount)
	coins_changed.emit()


func add_tickets(amount: int) -> void:
	tickets = clampi(tickets + amount, 0, MAX_TICKETS)
	if tickets >= MAX_TICKETS:
		ticket_clock = 0.0
	tickets_changed.emit()


## دادن جایزهٔ بلیط: اگر بلیط‌ها پر باشد، بلیط اضافه به سکه تبدیل می‌شود تا هدر نرود.
func grant_reward_tickets(amount: int) -> int:
	if amount <= 0:
		return 0
	var before := tickets
	add_tickets(amount)
	var added := tickets - before
	var overflow := amount - added
	if overflow > 0:
		add_coins(overflow * TICKET_OVERFLOW_COINS)
	return overflow


func spend_ticket() -> bool:
	if tickets <= 0:
		return false
	tickets -= 1
	tickets_changed.emit()
	return true


## شروع یک دور: بلیط کم می‌شود، ویترین قبلی واریز می‌شود و اگر وسط دور بازی بسته شود
## بلیط برمی‌گردد (چون round_pending در ذخیره می‌ماند).
func begin_round() -> bool:
	if tickets <= 0:
		return false
	release_vitrine()
	tickets -= 1
	round_pending = true
	rival_round = {}
	ensure_rival_economy()
	tickets_changed.emit()
	save_game()
	return true


## پایان درست دور (رسیدن به خلاصه). دیگر بلیطی برنمی‌گردد.
func finish_round() -> void:
	if not rival_round.is_empty():
		rival_last_round = rival_round.duplicate(true)
		rival_round = {}
		rivals_changed.emit()
	generate_rival_offers(false)
	if round_pending:
		round_pending = false
		save_game()


## ثبت رفتار رقبا در یک لات (برای صفحهٔ رقبا و «در دور قبل»).
func note_rival_lot(rivals_list: Array, winner_persona: String, spent: int) -> void:
	for r in rivals_list:
		var persona := str(r.get("persona", ""))
		if persona == "" or not Rivals.PERSONAS.has(persona):
			continue
		if not rival_round.has(persona):
			rival_round[persona] = {"appeared": 0, "wins": 0, "bids": 0, "bluffed": 0, "spent": 0}
		var st: Dictionary = rival_round[persona]
		st["appeared"] = int(st["appeared"]) + 1
		st["bids"] = int(st["bids"]) + int(r.get("bids", 0))
		st["bluffed"] = int(st["bluffed"]) + int(r.get("bluffed", 0))
		if winner_persona == persona:
			st["wins"] = int(st["wins"]) + 1
			st["spent"] = int(st["spent"]) + spent


## متن کوتاه «در دور قبل» برای یک رقیب؛ اگر در دور قبل نبود، رشتهٔ خالی.
func rival_last_round_text(persona: String) -> String:
	if not rival_last_round.has(persona):
		return ""
	var st: Dictionary = rival_last_round[persona]
	var parts: Array[String] = []
	parts.append("در %s لات بود" % Fmt.fa_digits(str(int(st["appeared"]))))
	parts.append("%s لات برد" % Fmt.fa_digits(str(int(st["wins"]))))
	parts.append("%s بار قیمت داد" % Fmt.fa_digits(str(int(st["bids"]))))
	if int(st.get("bluffed", 0)) > 0:
		parts.append("%s بار الکی قیمت را بالا برد" % Fmt.fa_digits(str(int(st["bluffed"]))))
	if int(st.get("spent", 0)) > 0:
		parts.append("%s تومان خرج کرد" % Fmt.money(int(st["spent"])))
	return "، ".join(parts)


## آیا ویترین جا دارد؟ (ویترین در هر دور فقط ۲ قلم جا دارد.)
func vitrine_full() -> bool:
	return vitrine.size() >= VITRINE_SLOTS


## ثبت یک رویداد در پیشرفت فصل جاری (هدف‌های آموزشی مثل «لات مشکوک را بی‌خیال شو»).
func add_chapter_metric(metric: String, chapter_id: int, amount: int = 1) -> void:
	var prog := chapter_progress_for(chapter_id)
	prog[metric] = int(prog.get(metric, 0)) + amount
	chapter_changed.emit()


## خروج وسط دور: بلیط دور برمی‌گردد. پول مجوزِ لاتِ نیمه‌کاره برنمی‌گردد.
func cancel_round() -> void:
	if not round_pending:
		return
	round_pending = false
	tickets = mini(MAX_TICKETS, tickets + 1)
	tickets_changed.emit()
	save_game()


## پول مجوز یک لات را کم می‌کند. اگر موجودی کافی نباشد ۰ برمی‌گرداند.
func pay_license(amount: int) -> int:
	if coins < amount:
		return 0
	coins -= amount
	coins_changed.emit()
	return amount


func ticket_seconds_left() -> float:
	if tickets >= MAX_TICKETS:
		return 0.0
	return maxf(0.0, TICKET_RECHARGE_SECONDS - ticket_clock)


func _tick_tickets() -> void:
	var now := Time.get_unix_time_from_system()
	var elapsed := now - _last_tick_unix
	_last_tick_unix = now
	if elapsed <= 0.0:
		return
	if tickets >= MAX_TICKETS:
		ticket_clock = 0.0
		return
	ticket_clock += elapsed
	var gained := false
	while ticket_clock >= TICKET_RECHARGE_SECONDS and tickets < MAX_TICKETS:
		ticket_clock -= TICKET_RECHARGE_SECONDS
		tickets += 1
		gained = true
	if tickets >= MAX_TICKETS:
		ticket_clock = 0.0
	if gained:
		tickets_changed.emit()


func use_xray() -> bool:
	if xray <= 0:
		return false
	xray -= 1
	inventory_changed.emit()
	save_game()
	return true


func use_lens() -> bool:
	if lens <= 0:
		return false
	lens -= 1
	inventory_changed.emit()
	save_game()
	return true


func withdraw_piggy() -> int:
	if piggy <= 0:
		return 0
	var amount := piggy
	piggy = 0
	add_coins(amount)
	inventory_changed.emit()
	save_game()
	return amount


# ---------------------------------------------------------------- تجربه و مرحله

func xp_needed(for_level: int) -> int:
	return 80 + 40 * (for_level - 1)


func total_xp_for_level(for_level: int) -> int:
	var total := 0
	for l in range(1, for_level):
		total += xp_needed(l)
	return total


func level_progress() -> Dictionary:
	var base := total_xp_for_level(level)
	var need := xp_needed(level)
	return {
		"level": level,
		"current": xp - base,
		"need": need,
		"ratio": clampf(float(xp - base) / float(need), 0.0, 1.0),
	}


## تجربه اضافه می‌کند؛ با هر مرحله جدید یک بلیط جایزه می‌گیرد.
## خروجی: {gained, leveled, levels, tickets, level}
func add_xp(amount: int) -> Dictionary:
	var gained := maxi(0, amount)
	xp += gained
	var old_level := level
	var new_level := level
	while new_level < LEVEL_CAP and xp >= total_xp_for_level(new_level + 1):
		new_level += 1
	var tickets_gained := 0
	if new_level > old_level:
		level = new_level
		tickets_gained = new_level - old_level
		add_tickets(tickets_gained)
		level_changed.emit()
		chapter_changed.emit()
	return {"gained": gained, "leveled": new_level > old_level, "levels": new_level - old_level,
		"tickets": tickets_gained, "level": level}


# ---------------------------------------------------------------- سفارش مشتری‌ها

## سفارش‌های مشتری را تا سه تا پر می‌کند. هر سفارش یک دستهٔ کالا می‌خواهد و
## اگر لاتی با آن دسته به مشتری بفروشی، پاداش نقدی و تجربه می‌گیری.
func ensure_orders() -> void:
	var changed := false
	while orders.size() < ORDER_SLOTS:
		orders.append(_make_order())
		changed = true
	if changed:
		orders_changed.emit()


func _make_order() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(today_string() + "|" + str(order_seq) + "|" + str(player_wins))
	order_seq += 1
	var used: Array = []
	for o in orders:
		used.append(str(o.get("theme", "")))
	var pool: Array = THEMES.filter(func(t: String) -> bool: return not (t in used))
	if pool.is_empty():
		pool = THEMES.duplicate()
	var theme: String = pool[rng.randi_range(0, pool.size() - 1)]
	var def := chapter_def(chapter_active)
	var base_value := maxi(200000, int(def.get("max_value", 200000)))
	var bonus := maxi(12000, int(round(float(base_value) * ORDER_BONUS_PERCENT / 100.0 / 1000.0)) * 1000)
	return {"id": order_seq, "theme": theme, "customer": str(CUSTOMERS.get(theme, "مشتری")), "bonus": bonus, "xp": 15}


## آیا لات آیتمی از این سفارش دارد؟
func lot_matches_order_theme(lot: Dictionary, theme: String) -> bool:
	for item in lot.get("items", []):
		if str(item.get("theme", "")) == theme:
			return true
	return false


## سفارشی که با این لات جور است. اگر index داده شود فقط همان بررسی می‌شود؛
## وگرنه پرسودترین سفارش جور انتخاب می‌شود. خروجی: {index, theme, customer, bonus, xp} یا {}
func order_for_lot_index(lot: Dictionary, order_index: int = -1) -> Dictionary:
	if order_index >= 0:
		if order_index >= orders.size():
			return {}
		var o: Dictionary = orders[order_index]
		if not lot_matches_order_theme(lot, str(o["theme"])):
			return {}
		return {"index": order_index, "theme": o["theme"], "customer": o["customer"], "bonus": int(o["bonus"]), "xp": int(o.get("xp", 15))}
	var best := {}
	for i in orders.size():
		var o2: Dictionary = orders[i]
		if not lot_matches_order_theme(lot, str(o2["theme"])):
			continue
		if best.is_empty() or int(o2["bonus"]) > int(best["bonus"]):
			best = {"index": i, "theme": o2["theme"], "customer": o2["customer"], "bonus": int(o2["bonus"]), "xp": int(o2.get("xp", 15))}
	return best


## تحویل سفارش: پاداش و تجربه داده می‌شود، سفارش از لیست می‌رود و یک سفارش تازه جایش می‌آید.
## خروجی: {bonus, customer, theme, xp, xp_result}
func complete_order(index: int, chapter_id: int = 0) -> Dictionary:
	if index < 0 or index >= orders.size():
		return {}
	var order: Dictionary = orders[index]
	orders.remove_at(index)
	var bonus := int(order.get("bonus", 0))
	var xp_gain := int(order.get("xp", 15))
	stats["orders_done"] = int(stats.get("orders_done", 0)) + 1
	if chapter_id > 0:
		var prog := chapter_progress_for(chapter_id)
		prog["orders_done"] = int(prog.get("orders_done", 0)) + 1
	record_event("order_done")
	var xp_result := add_xp(xp_gain)
	ensure_orders()
	chapter_changed.emit()
	coins_changed.emit()
	orders_changed.emit()
	save_game()
	return {"bonus": bonus, "customer": order["customer"], "theme": order["theme"], "xp": xp_gain, "xp_result": xp_result}


# ---------------------------------------------------------------- کینهٔ رقبا

func grudge_of(persona: String) -> int:
	return clampi(int(rival_grudge.get(persona, 0)), 0, GRUDGE_MAX)


## وقتی بازیکن از رقیبی می‌برد، آن رقیب کینه‌ای می‌شود و دفعهٔ بعد سقفش بالاتر می‌رود.
func add_grudge(persona: String, amount: int = 1) -> void:
	if not Rivals.PERSONAS.has(persona) or amount == 0:
		return
	rival_grudge[persona] = clampi(grudge_of(persona) + amount, 0, GRUDGE_MAX)
	rivals_changed.emit()


## وقتی رقیب لات را می‌برد، کینه‌اش کمی خوابیده می‌شود.
func cool_grudge(persona: String, amount: int = 1) -> void:
	if not Rivals.PERSONAS.has(persona) or not rival_grudge.has(persona):
		return
	rival_grudge[persona] = clampi(grudge_of(persona) - amount, 0, GRUDGE_MAX)
	rivals_changed.emit()


## برد لات: هر رقیبی که در این لات قیمت داده بود، کینه‌ای می‌شود.
func bump_grudge_for_outbid(rivals_list: Array) -> void:
	for r in rivals_list:
		if int(r.get("bids", 0)) > 0:
			add_grudge(str(r.get("persona", "")), 1)


func grudge_text(persona: String) -> String:
	var n := grudge_of(persona)
	if n <= 0:
		return "کینه‌ای نیست"
	return "کینه‌ای: %s از %s" % [Fmt.fa_digits(str(n)), Fmt.fa_digits(str(GRUDGE_MAX))]


# ---------------------------------------------------------------- سرمایه، کلکسیون و معاملهٔ رقبا

func _default_rival_state() -> Dictionary:
	var out := {}
	for persona in Rivals.PERSONAS:
		out[persona] = {
			"coins": int(RIVAL_BASE_CAPITAL.get(persona, 150000)),
			"wins": 0,
			"collection": {},
			"trades": 0,
			"spent": 0,
		}
	return out


func _ensure_rival_entry(persona: String) -> Dictionary:
	if not Rivals.PERSONAS.has(persona):
		return {}
	if not rival_state.has(persona) or typeof(rival_state[persona]) != TYPE_DICTIONARY:
		rival_state[persona] = {
			"coins": int(RIVAL_BASE_CAPITAL.get(persona, 150000)),
			"wins": 0,
			"collection": {},
			"trades": 0,
			"spent": 0,
		}
	var st: Dictionary = rival_state[persona]
	for key in ["coins", "wins", "trades", "spent"]:
		st[key] = maxi(0, int(st.get(key, 0)))
	if typeof(st.get("collection", null)) != TYPE_DICTIONARY:
		st["collection"] = {}
	return st


## سرمایهٔ لازمی که هر رقیب در فصل فعال دارد (کف سرمایه).
func rival_floor(persona: String) -> int:
	var ch := chapter_def(chapter_active)
	var max_val := int(ch.get("max_value", 200000))
	var factor := float(RIVAL_WEALTH_FACTOR.get(persona, 1.2))
	return maxi(int(RIVAL_BASE_CAPITAL.get(persona, 150000)), int(round(float(max_val) * factor)))


## قبل از هر دور، رقیبی که سرمایه‌اش زیر کف فصل است درآمد فروش می‌گیرد تا از حراج عقب نماند.
func ensure_rival_economy() -> void:
	var changed := false
	for persona in Rivals.PERSONAS:
		var st := _ensure_rival_entry(persona)
		var floor_now := rival_floor(persona)
		if int(st["coins"]) < floor_now:
			st["coins"] = floor_now
			changed = true
	if changed:
		rivals_changed.emit()


func rival_state_for(persona: String) -> Dictionary:
	return _ensure_rival_entry(persona)


func rival_capitals() -> Dictionary:
	var out := {}
	for persona in Rivals.PERSONAS:
		out[persona] = int(_ensure_rival_entry(persona)["coins"])
	return out


## رقیب لات را برده: قیمت از سرمایه‌اش کم و آیتم‌ها به کلکسیونش اضافه می‌شود.
func rival_win_lot(persona: String, price: int, lot_items: Array) -> void:
	if not Rivals.PERSONAS.has(persona):
		return
	var st := _ensure_rival_entry(persona)
	var paid := mini(maxi(0, price), int(st["coins"]))
	st["coins"] = int(st["coins"]) - paid
	st["wins"] = int(st["wins"]) + 1
	st["spent"] = int(st["spent"]) + paid
	for it in lot_items:
		var id := str(it.get("id", ""))
		if id == "":
			continue
		st["collection"][id] = int(st["collection"].get(id, 0)) + 1
	rivals_changed.emit()


func rival_collection_count(persona: String) -> int:
	var st := _ensure_rival_entry(persona)
	var n := 0
	for id in st["collection"]:
		if items_by_id.has(id):
			n += int(st["collection"][id])
	return n


func rival_collection_value(persona: String) -> int:
	var st := _ensure_rival_entry(persona)
	var total := 0
	for id in st["collection"]:
		if items_by_id.has(id):
			total += int(items_by_id[id]["value"]) * int(st["collection"][id])
	return total


## آیتم‌های کلکسیون یک رقیب: [{id, item, count}]، گران‌ترها اول.
func rival_collection_items(persona: String) -> Array:
	var st := _ensure_rival_entry(persona)
	var out: Array = []
	for id in st["collection"]:
		if not items_by_id.has(id) or int(st["collection"][id]) <= 0:
			continue
		out.append({"id": str(id), "item": items_by_id[id], "count": int(st["collection"][id])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["item"]["value"]) > int(b["item"]["value"]))
	return out


## خلاصهٔ خوانای کلکسیون رقیب برای صفحهٔ «شناخت رقبا».
func rival_collection_text(persona: String, max_names: int = 4) -> String:
	var entries := rival_collection_items(persona)
	if entries.is_empty():
		return "هنوز چیزی نبرده است"
	var total := 0
	for e in entries:
		total += int(e["count"])
	var parts: Array[String] = []
	for i in mini(max_names, entries.size()):
		var e: Dictionary = entries[i]
		var label := str(e["item"]["name"])
		if int(e["count"]) > 1:
			label += " ×%s" % Fmt.fa_digits(str(int(e["count"])))
		parts.append(label)
	var more := entries.size() - mini(max_names, entries.size())
	var suffix := "" if more <= 0 else " و %s قلم دیگر" % Fmt.fa_digits(str(more))
	return "%s قلم (ارزش %s): %s%s" % [
		Fmt.fa_digits(str(total)), Fmt.toman(rival_collection_value(persona)), "، ".join(parts), suffix]


## آیتم‌های قابل فروش بازیکن: [{id, item, count}]، گران‌ترها اول.
func player_owned_items() -> Array:
	var out: Array = []
	for id in collection:
		if not items_by_id.has(str(id)) or int(collection[id]) <= 0:
			continue
		out.append({"id": str(id), "item": items_by_id[str(id)], "count": int(collection[id])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["item"]["value"]) > int(b["item"]["value"]))
	return out


## کمترین قیمتی که رقیب برای فروش آیتمش به بازیکن قبول می‌کند.
func rival_buy_floor(persona: String, item: Dictionary) -> int:
	var st := _ensure_rival_entry(persona)
	var interest := Rivals.theme_interest(persona, str(item.get("theme", "")))
	var grudge := grudge_of(persona)
	var worth := float(int(item.get("value", 0))) * interest * (1.0 + 0.025 * float(grudge))
	if int(st["coins"]) < int(float(rival_floor(persona)) * 0.5):
		worth *= 0.85
	return maxi(1000, int(round(worth / 1000.0)) * 1000)


## بیشترین قیمتی که رقیب برای خرید آیتم از بازیکن می‌دهد.
func rival_sell_ceiling(persona: String, item: Dictionary) -> int:
	var st := _ensure_rival_entry(persona)
	var interest := Rivals.theme_interest(persona, str(item.get("theme", "")))
	var grudge := grudge_of(persona)
	var worth := float(int(item.get("value", 0))) * interest * (1.06 - 0.02 * float(grudge))
	if int(st["collection"].get(str(item.get("id", "")), 0)) > 0:
		worth *= 0.9
	var ceiling := maxi(1000, int(round(worth / 1000.0)) * 1000)
	var max_spend := int(int(st["coins"]) * 0.6)
	return mini(ceiling, max_spend)


## پیشنهاد بازیکن به رقیب: kind="buy" (بازیکن از رقیب می‌خرد) یا "sell" (به رقیب می‌فروشد).
## roll برای تست (۰ تا ۱)؛ اگر منفی باشد تصادفی است.
## خروجی: {accepted, applied, reason, reply, persona, kind, item_id, price}
func propose_trade(persona: String, kind: String, item_id: String, price: int, roll: float = -1.0) -> Dictionary:
	var base := {"accepted": false, "applied": false, "reason": "", "reply": "", "persona": persona,
		"kind": kind, "item_id": item_id, "price": price}
	var item := get_item(item_id)
	if not Rivals.PERSONAS.has(persona) or not (kind in ["buy", "sell"]) or item.is_empty() or price <= 0:
		base["reason"] = "invalid"
		base["reply"] = "این پیشنهاد معتبر نیست."
		return base
	var st := _ensure_rival_entry(persona)
	var item_name := str(item["name"])
	if kind == "buy":
		if int(st["collection"].get(item_id, 0)) <= 0:
			base["reason"] = "no_item"
			base["reply"] = Rivals.trade_reply(persona, false, "no_item", item_name, price)
			return base
		if coins < price:
			base["reason"] = "player_coins"
			base["reply"] = "پول کافی نداری؛ این خرید %s می‌خواهد." % Fmt.toman(price)
			return base
	else:
		if int(collection.get(item_id, 0)) <= 0:
			base["reason"] = "player_no_item"
			base["reply"] = "این قلم را در کلکسیونت نداری."
			return base

	var accepted := false
	var outcome := ""
	if kind == "buy":
		var floor_price := rival_buy_floor(persona, item)
		accepted = price >= floor_price
		if not accepted:
			outcome = "low_offer"
			# پیشنهاد توهین‌آمیز (کمتر از نصف قیمت) کینه‌اش را بیشتر می‌کند.
			if price * 2 < floor_price:
				add_grudge(persona, 1)
	else:
		var ceiling := rival_sell_ceiling(persona, item)
		if price > int(st["coins"]):
			accepted = false
			outcome = "no_coins"
		elif price > ceiling or ceiling <= 0:
			accepted = false
			outcome = "too_dear"
			if price > maxi(ceiling * 2, 1000):
				add_grudge(persona, 1)
		else:
			accepted = true
	if accepted:
		# گاهی رقیب (مخصوصاً دمدمی) حتی با قیمت خوب حال معامله ندارد؛ اگر قیمت خیلی خوب باشد رد نمی‌کند.
		var stubborn := 0.20 if persona == "moody" else 0.06
		var generous := false
		if kind == "buy":
			generous = price >= int(float(rival_buy_floor(persona, item)) * 1.15)
		else:
			generous = price <= int(float(rival_sell_ceiling(persona, item)) * 0.85)
		var r := roll if roll >= 0.0 else randf()
		if not generous and r < stubborn:
			accepted = false
			outcome = "not_today"
	if not accepted:
		if outcome == "":
			outcome = "not_today"
		base["reason"] = outcome
		base["reply"] = Rivals.trade_reply(persona, false, outcome, item_name, price)
		base["accepted"] = false
		base["applied"] = false
		return base

	# اعمال واقعی معامله
	if kind == "buy":
		_drop_rival_item(st, item_id)
		st["coins"] = int(st["coins"]) + price
		collection[item_id] = int(collection.get(item_id, 0)) + 1
		coins -= price
		outcome = "bought"
	else:
		_drop_player_item(item_id)
		st["collection"][item_id] = int(st["collection"].get(item_id, 0)) + 1
		st["coins"] = maxi(0, int(st["coins"]) - price)
		coins += price
		outcome = "sold"
	st["trades"] = int(st["trades"]) + 1
	stats["trades_done"] = int(stats.get("trades_done", 0)) + 1
	cool_grudge(persona, 1)
	coins_changed.emit()
	collection_changed.emit()
	inventory_changed.emit()
	rivals_changed.emit()
	save_game()
	base["accepted"] = true
	base["applied"] = true
	base["reason"] = "accepted"
	base["reply"] = Rivals.trade_reply(persona, true, outcome, item_name, price)
	return base


func _drop_rival_item(st: Dictionary, item_id: String) -> void:
	var n := int(st["collection"].get(item_id, 0)) - 1
	if n <= 0:
		st["collection"].erase(item_id)
	else:
		st["collection"][item_id] = n


func _drop_player_item(item_id: String) -> void:
	var n := int(collection.get(item_id, 0)) - 1
	if n <= 0:
		collection.erase(item_id)
	else:
		collection[item_id] = n


## ساخت پیشنهادهای تازه از طرف رقبا به بازیکن. guaranteed=true یعنی اگر ممکن باشد حداقل یکی می‌سازد.
func generate_rival_offers(guaranteed: bool = true) -> int:
	var made := 0
	var busy := {}
	for offer in rival_offers:
		busy[str(offer.get("persona", ""))] = true
	var personas: Array = Rivals.PERSONAS.keys()
	for i in range(personas.size() - 1, 0, -1):
		var j := randi_range(0, i)
		var tmp: Variant = personas[i]
		personas[i] = personas[j]
		personas[j] = tmp
	for persona_v in personas:
		if rival_offers.size() >= RIVAL_OFFER_LIMIT:
			break
		var persona := str(persona_v)
		if busy.has(persona):
			continue
		var st := _ensure_rival_entry(persona)
		var rival_items := rival_collection_items(persona)
		var player_items := player_owned_items()
		if rival_items.is_empty() and player_items.is_empty():
			continue
		var roll := randf()
		if not (guaranteed and made == 0) and roll > 0.45:
			continue
		var kind := "" if not rival_items.is_empty() else "buy"
		if kind == "":
			kind = "sell" if player_items.is_empty() else ("buy" if randf() < 0.5 else "sell")
		if kind == "buy":
			if player_items.is_empty() or int(st["coins"]) < 5000:
				continue
			var pick: Dictionary = player_items[randi_range(0, player_items.size() - 1)]
			var item: Dictionary = pick["item"]
			var interest := Rivals.theme_interest(persona, str(item["theme"]))
			var price := int(round(float(int(item["value"])) * interest * randf_range(0.92, 1.18) * (1.0 + 0.01 * float(grudge_of(persona))) / 1000.0)) * 1000
			price = clampi(price, 1000, maxi(1000, int(int(st["coins"]) * 0.6)))
			rival_offer_seq += 1
			rival_offers.append({"id": rival_offer_seq, "persona": persona, "kind": "buy", "item_id": str(pick["id"]), "price": price})
			made += 1
		else:
			if rival_items.is_empty():
				continue
			var pick: Dictionary = rival_items[randi_range(0, rival_items.size() - 1)]
			var item: Dictionary = pick["item"]
			var interest := Rivals.theme_interest(persona, str(item["theme"]))
			var factor := randf_range(1.02, 1.30)
			if int(st["coins"]) < rival_floor(persona):
				factor *= 0.9
			var price := maxi(1000, int(round(float(int(item["value"])) * interest * factor / 1000.0)) * 1000)
			rival_offer_seq += 1
			rival_offers.append({"id": rival_offer_seq, "persona": persona, "kind": "sell", "item_id": str(pick["id"]), "price": price})
			made += 1
	if made > 0:
		rivals_changed.emit()
		save_game()
	return made


## متن خوانای یک پیشنهاد رقیب به بازیکن.
func rival_offer_text(offer: Dictionary) -> String:
	var persona := str(offer.get("persona", ""))
	var item := get_item(str(offer.get("item_id", "")))
	var name := str(Rivals.PERSONAS.get(persona, {}).get("name", "رقیب"))
	var item_name := str(item.get("name", "آیتم"))
	var shown_item := item_name if item_name.contains("«") else "«%s»" % item_name
	var price := int(offer.get("price", 0))
	if str(offer.get("kind", "")) == "buy":
		return "%s می‌خواهد %s را از تو بخرد: %s" % [name, shown_item, Fmt.toman(price)]
	return "%s %s را به تو می‌فروشد: %s" % [name, shown_item, Fmt.toman(price)]


func _find_offer(offer_id: int) -> int:
	for i in rival_offers.size():
		if int(rival_offers[i].get("id", -1)) == offer_id:
			return i
	return -1


## قبول کردن پیشنهاد رقیب. خروجی: {accepted, reply, price, ...}
func accept_rival_offer(offer_id: int) -> Dictionary:
	var idx := _find_offer(offer_id)
	if idx < 0:
		return {"accepted": false, "reply": "این پیشنهاد دیگر باز نیست."}
	var offer: Dictionary = rival_offers[idx]
	var persona := str(offer.get("persona", ""))
	var kind := str(offer.get("kind", ""))
	var item_id := str(offer.get("item_id", ""))
	var price := int(offer.get("price", 0))
	var item := get_item(item_id)
	if item.is_empty() or not Rivals.PERSONAS.has(persona):
		rival_offers.remove_at(idx)
		save_game()
		return {"accepted": false, "reply": "این پیشنهاد معتبر نبود."}
	var st := _ensure_rival_entry(persona)
	var item_name := str(item["name"])
	if kind == "buy":
		# رقیب از بازیکن می‌خرد
		if int(collection.get(item_id, 0)) <= 0:
			return {"accepted": false, "reply": "این قلم را دیگر نداری."}
		if int(st["coins"]) < price:
			return {"accepted": false, "reply": "%s الان پول کافی ندارد؛ پیشنهادش را رد کن." % str(Rivals.PERSONAS[persona]["name"])}
		_drop_player_item(item_id)
		st["collection"][item_id] = int(st["collection"].get(item_id, 0)) + 1
		st["coins"] = int(st["coins"]) - price
		coins += price
		st["trades"] = int(st["trades"]) + 1
	else:
		# رقیب به بازیکن می‌فروشد
		if int(st["collection"].get(item_id, 0)) <= 0:
			return {"accepted": false, "reply": "این قلم را دیگر ندارد."}
		if coins < price:
			return {"accepted": false, "reply": "پول کافی نداری؛ این خرید %s می‌خواهد." % Fmt.toman(price)}
		_drop_rival_item(st, item_id)
		collection[item_id] = int(collection.get(item_id, 0)) + 1
		st["coins"] = int(st["coins"]) + price
		coins -= price
		st["trades"] = int(st["trades"]) + 1
	rival_offers.remove_at(idx)
	stats["trades_done"] = int(stats.get("trades_done", 0)) + 1
	cool_grudge(persona, 1)
	coins_changed.emit()
	collection_changed.emit()
	inventory_changed.emit()
	rivals_changed.emit()
	save_game()
	return {"accepted": true, "price": price, "persona": persona, "kind": kind, "item_id": item_id,
		"reply": Rivals.trade_reply(persona, true, "sold" if kind == "buy" else "bought", item_name, price)}


func reject_rival_offer(offer_id: int) -> bool:
	var idx := _find_offer(offer_id)
	if idx < 0:
		return false
	rival_offers.remove_at(idx)
	save_game()
	return true


func ensure_rival_offers() -> void:
	if rival_offers.is_empty():
		generate_rival_offers(true)


func mark_tutorial_seen() -> void:
	if tutorial_seen:
		return
	tutorial_seen = true
	save_game()


# ---------------------------------------------------------------- ثبت برد و فروش

## ثبت برد لات: کلکسیون، آمار، تجربه، پیشرفت فصل. پول فروش بعداً با apply_sale حساب می‌شود.
## خروجی: {xp, xp_result, rare_count, legendary_count}
func register_lot_win(lot_items: Array, vs_trickster: bool, chapter_id: int) -> Dictionary:
	var rare_count := 0
	var legendary_count := 0
	for item in lot_items:
		var id: String = item["id"]
		collection[id] = int(collection.get(id, 0)) + 1
		if item["rarity"] in ["rare", "legendary"]:
			rare_count += 1
		if item["rarity"] == "legendary":
			legendary_count += 1
	stats["lots_won"] = int(stats.get("lots_won", 0)) + 1
	player_wins += 1
	var prog := chapter_progress_for(chapter_id)
	prog["wins"] = int(prog["wins"]) + 1
	prog["rare"] = int(prog["rare"]) + rare_count
	prog["legendary"] = int(prog["legendary"]) + legendary_count
	if rare_count > 0:
		stats["rare_found"] = int(stats.get("rare_found", 0)) + rare_count
	if legendary_count > 0:
		stats["legendary_found"] = int(stats.get("legendary_found", 0)) + legendary_count
	if vs_trickster:
		stats["beat_trickster"] = int(stats.get("beat_trickster", 0)) + 1
		prog["beat_trickster"] = int(prog["beat_trickster"]) + 1
		record_event("beat_trickster")
	record_event("lot_won")
	if rare_count > 0:
		record_event("rare_found", rare_count)
	var xp_gain := 20 + (10 if rare_count > 0 else 0) + (15 if legendary_count > 0 else 0)
	var xp_result := add_xp(xp_gain)
	coins_changed.emit()
	collection_changed.emit()
	inventory_changed.emit()
	chapter_changed.emit()
	return {"xp": xp_gain, "xp_result": xp_result, "rare_count": rare_count, "legendary_count": legendary_count}


## فروش لات برده‌شده. option: "quick" | "clean" | "vitrine" | "danger" | "repair" | "customer"
## «danger» معاملهٔ خطرناک است: ۳۵٪ احتمال دارد دلال جنس را برگرداند و فقط ۳۵٪ ارزش واقعی بدهد،
## وگرنه ۱۳۵٪ ارزش واقعی را همان لحظه می‌دهد. danger_roll برای تست (۰ تا ۱) است.
## «repair» فقط برای لات خراب: هزینهٔ بازسازی ۱۶٪ ارزش اسمی و بعد فروش با ۸۸٪ ارزش اسمی.
## «customer» فقط وقتی لات آیتمی از سفارش مشتری داشته باشد: ۱۴۵٪ ارزش واقعی + پاداش سفارش.
## برندهٔ حراج ۳٪ قیمت نهایی را کارمزد حراج می‌دهد.
## خروجی: {ok, option, payout, clean_cost, repair_cost, commission, order_bonus, order_customer, order_theme,
##         debt_paid, net, piggy_added, xp, order_xp, xp_result, new_achievements, leveled,
##         danger_returned, danger_chance}
func apply_sale(option: String, lot: Dictionary, price_paid: int, license_paid: int, chapter_id: int, danger_roll: float = -1.0, order_index: int = -1) -> Dictionary:
	var real_value := int(lot["real_value"])
	var nominal := int(lot["nominal"])
	var bad := bool(lot["bad"])
	var clean_cost := 0
	var repair_cost := 0
	var payout := 0
	var immediate := 0
	var used_option := option
	var danger_returned := false
	var commission := int(round(float(price_paid) * COMMISSION_PERCENT / 100.0))
	if option == "vitrine" and vitrine.size() >= VITRINE_SLOTS:
		return {"ok": false, "error": "ویترین پر است (%s قلم). این لات را نقد بفروش." % Fmt.fa_digits(str(VITRINE_SLOTS))}
	var matched_order := {}
	match option:
		"clean":
			clean_cost = int(round(float(nominal) * CLEAN_COST_PERCENT / 100.0 / 1000.0)) * 1000
			if coins - price_paid - commission < clean_cost:
				return {"ok": false, "error": "پول تمیزکاری نداری."}
			payout = int(round(float(real_value) * (SALE_CLEAN_BAD if bad else SALE_CLEAN_GOOD)))
			immediate = payout
		"repair":
			if not bad:
				return {"ok": false, "error": "این لات سالم است؛ نیازی به بازسازی ندارد."}
			repair_cost = int(round(float(nominal) * REPAIR_COST_PERCENT / 100.0 / 1000.0)) * 1000
			if coins - price_paid - commission < repair_cost:
				return {"ok": false, "error": "پول بازسازی نداری."}
			payout = int(round(float(nominal) * REPAIR_RECOVER_PERCENT / 100.0 / 1000.0)) * 1000
			immediate = payout
		"vitrine":
			payout = int(round(float(real_value) * SALE_VITRINE))
			vitrine.append({"name": _lot_display_name(lot), "payout": payout})
		"danger":
			var roll := danger_roll if danger_roll >= 0.0 else randf()
			danger_returned = roll < DANGER_RISK
			payout = int(round(float(real_value) * (DANGER_FAIL if danger_returned else DANGER_SUCCESS)))
			immediate = payout
		"customer":
			matched_order = order_for_lot_index(lot, order_index)
			if matched_order.is_empty():
				return {"ok": false, "error": "این لات آیتمی از سفارش مشتری ندارد."}
			payout = int(round(float(real_value) * SALE_CUSTOMER))
			immediate = payout
		_:
			used_option = "quick"
			payout = int(round(float(real_value) * SALE_QUICK))
			immediate = payout

	var debt_paid := 0
	if immediate > 0:
		debt_paid = _pay_out(immediate)
	var order_bonus := 0
	var order_xp := 0
	var order_customer := ""
	var order_theme := ""
	if used_option == "customer":
		var done := complete_order(int(matched_order["index"]), chapter_id)
		order_bonus = int(done.get("bonus", 0))
		order_xp = int(done.get("xp", 0))
		order_customer = str(done.get("customer", ""))
		order_theme = str(done.get("theme", ""))
		if order_bonus > 0:
			debt_paid += _pay_out(order_bonus)
	# خرید لات، تمیزکاری، بازسازی و کارمزد حراج از حساب کم می‌شود؛ پول مجوز لات برنده‌شده برمی‌گردد.
	coins -= price_paid
	coins -= clean_cost
	coins -= repair_cost
	coins -= commission
	coins += license_paid
	var net := payout + order_bonus - price_paid - clean_cost - repair_cost - commission
	var piggy_added := 0
	if net > 0:
		piggy_added = int(net * PIGGY_PERCENT / 100)
		piggy += piggy_added

	stats["total_profit"] = int(stats.get("total_profit", 0)) + net
	stats["best_lot_profit"] = maxi(int(stats.get("best_lot_profit", 0)), net)
	stats["worst_lot_loss"] = mini(int(stats.get("worst_lot_loss", 0)), net)
	if net > 0:
		stats["profit_lots"] = int(stats.get("profit_lots", 0)) + 1
	elif net < 0:
		stats["loss_lots"] = int(stats.get("loss_lots", 0)) + 1
	if net >= 50000:
		stats["big_deals"] = int(stats.get("big_deals", 0)) + 1
	if net >= 300000:
		stats["huge_deals"] = int(stats.get("huge_deals", 0)) + 1
	if used_option == "clean":
		stats["clean_sales"] = int(stats.get("clean_sales", 0)) + 1
	if used_option == "vitrine":
		stats["vitrine_sales"] = int(stats.get("vitrine_sales", 0)) + 1
	if used_option == "repair":
		stats["repairs"] = int(stats.get("repairs", 0)) + 1
		add_chapter_metric("repairs", chapter_id)
		record_event("repair_sale")

	if used_option == "quick" and bad and net < 0:
		stats["bitten_by_bad_lot"] = int(stats.get("bitten_by_bad_lot", 0)) + 1
	if used_option == "danger":
		stats["danger_deals"] = int(stats.get("danger_deals", 0)) + 1
		if danger_returned:
			stats["danger_fails"] = int(stats.get("danger_fails", 0)) + 1
		else:
			stats["danger_wins"] = int(stats.get("danger_wins", 0)) + 1
			add_chapter_metric("danger_wins", chapter_id)

	var prog := chapter_progress_for(chapter_id)
	prog["profit"] = int(prog["profit"]) + net
	prog["best_profit"] = maxi(int(prog["best_profit"]), int(prog["profit"]))

	var xp_gain := 0
	if net > 0:
		xp_gain += 10
		record_event("profit_lot")
	if net >= 50000:
		xp_gain += 10
		record_event("big_sale")
	if net >= 300000:
		xp_gain += 15
	if used_option == "clean":
		record_event("clean_sale")
	if used_option == "vitrine":
		record_event("vitrine_sale")
	if net < 0:
		record_event("loss_lot")
	var xp_result := add_xp(xp_gain) if xp_gain > 0 else {"gained": 0, "leveled": false, "levels": 0, "tickets": 0, "level": level}
	var unlocked := check_achievements()

	coins_changed.emit()
	collection_changed.emit()
	inventory_changed.emit()
	chapter_changed.emit()
	save_game()
	return {
		"ok": true, "option": used_option, "payout": payout, "clean_cost": clean_cost,
		"repair_cost": repair_cost, "commission": commission,
		"order_bonus": order_bonus, "order_customer": order_customer, "order_theme": order_theme,
		"debt_paid": debt_paid, "net": net, "piggy_added": piggy_added,
		"xp": xp_gain, "order_xp": order_xp, "xp_result": xp_result, "new_achievements": unlocked,
		"leveled": bool(xp_result.get("leveled", false)),
		"danger_returned": danger_returned, "danger_chance": DANGER_RISK,
	}


## پایان لات باخته‌شده. پول مجوز قبلاً کم شده و برنمی‌گردد.
func complete_lot_loss(trickster_won: bool, license_paid: int, chapter_id: int) -> Dictionary:
	stats["lots_lost"] = int(stats.get("lots_lost", 0)) + 1
	if trickster_won:
		rival_wins += 1
	var prog := chapter_progress_for(chapter_id)
	prog["profit"] = int(prog["profit"]) - license_paid
	var xp_gain := 5
	var xp_result := add_xp(xp_gain)
	inventory_changed.emit()
	chapter_changed.emit()
	save_game()
	return {"xp": xp_gain, "xp_result": xp_result}


func _pay_out(amount: int) -> int:
	var debt_paid := 0
	if debt > 0 and amount > 0:
		debt_paid = mini(debt, int(amount * DEBT_REPAY_PERCENT / 100))
		debt -= debt_paid
	coins += amount - debt_paid
	return debt_paid


func _lot_display_name(lot: Dictionary) -> String:
	var items: Array = lot.get("items", [])
	if items.is_empty():
		return str(lot.get("title", "لات"))
	return str(items[0]["name"])


## واریز ویترین: در شروع دور بعد (یا وقتی بازیکن ورشکست شده) پولش آزاد می‌شود.
## خروجی: {count, total, debt_paid}
func release_vitrine() -> Dictionary:
	if vitrine.is_empty():
		return {"count": 0, "total": 0, "debt_paid": 0}
	var total := 0
	var debt_paid := 0
	var count := vitrine.size()
	for entry in vitrine:
		var payout := int(entry["payout"])
		total += payout
		debt_paid += _pay_out(payout)
	vitrine.clear()
	coins_changed.emit()
	inventory_changed.emit()
	return {"count": count, "total": total, "debt_paid": debt_paid}


# ---------------------------------------------------------------- ورشکستگی

func is_bankrupt() -> bool:
	if coins < MIN_COINS_TO_PLAY and not vitrine.is_empty():
		release_vitrine()
		save_game()
	return coins < MIN_COINS_TO_PLAY


## وام نجات: ۲۰٬۰۰۰ تومان نقد + ۲۵٬۰۰۰ تومان قرض که ۲۰٪ هر فروش را می‌خورد.
func take_bailout() -> Dictionary:
	if coins >= MIN_COINS_TO_PLAY:
		return {"ok": false}
	coins += BAILOUT_COINS
	debt += BAILOUT_DEBT
	stats["bankruptcies"] = int(stats.get("bankruptcies", 0)) + 1
	record_event("bailout")
	coins_changed.emit()
	inventory_changed.emit()
	check_achievements()
	save_game()
	return {"ok": true, "coins": BAILOUT_COINS, "debt": BAILOUT_DEBT}


# ---------------------------------------------------------------- فصل‌ها

func chapter_def(id: int) -> Dictionary:
	return Chapters.get_def(id)


func chapter_progress_for(id: int) -> Dictionary:
	var key := str(id)
	if not chapter_progress.has(key) or typeof(chapter_progress[key]) != TYPE_DICTIONARY:
		chapter_progress[key] = {"wins": 0, "profit": 0, "best_profit": 0, "rare": 0, "legendary": 0,
			"beat_trickster": 0, "passed_risky": 0, "tools_used": 0, "danger_wins": 0,
			"orders_done": 0, "repairs": 0}
	return chapter_progress[key]


func chapter_metric(chapter_id: int, metric: String) -> int:
	var prog := chapter_progress_for(chapter_id)
	match metric:
		"wins":
			return int(prog["wins"])
		"best_profit":
			return int(prog["best_profit"])
		"rare":
			return int(prog["rare"])
		"legendary":
			return int(prog["legendary"])
		"beat_trickster":
			return int(prog["beat_trickster"])
		"passed_risky":
			return int(prog.get("passed_risky", 0))
		"tools_used":
			return int(prog.get("tools_used", 0))
		"danger_wins":
			return int(prog.get("danger_wins", 0))
		"orders_done":
			return int(prog.get("orders_done", 0))
		"repairs":
			return int(prog.get("repairs", 0))
	return 0


func is_chapter_unlocked(id: int) -> bool:
	var def := chapter_def(id)
	if def.is_empty():
		return false
	if id == 1:
		return true
	var prev := int(def["prev"])
	if prev > 0 and not chapter_done.has(str(prev)):
		return false
	return player_level() >= int(def["unlock_level"])


func chapter_lock_reason(id: int) -> String:
	if is_chapter_unlocked(id):
		return ""
	var def := chapter_def(id)
	var prev := int(def["prev"])
	if prev > 0 and not chapter_done.has(str(prev)):
		var prev_def := chapter_def(prev)
		return "اول فصل «%s» را تمام کن" % prev_def.get("title", "")
	return "به مرحلهٔ %s برس (الان مرحلهٔ %s)" % [
		Fmt.fa_digits(str(int(def["unlock_level"]))), Fmt.fa_digits(str(player_level()))]


func chapter_goals(chapter_id: int) -> Array:
	var def := chapter_def(chapter_id)
	var out: Array = []
	for goal in def.get("goals", []):
		var target := int(goal["target"])
		var progress := mini(target, chapter_metric(chapter_id, str(goal["metric"])))
		out.append({"title": goal["title"], "metric": goal["metric"], "progress": progress,
			"target": target, "done": progress >= target})
	return out


func chapter_claimable(id: int) -> bool:
	if not is_chapter_unlocked(id) or chapter_done.has(str(id)):
		return false
	for goal in chapter_goals(id):
		if not bool(goal["done"]):
			return false
	return true


func claim_chapter(id: int) -> bool:
	if not chapter_claimable(id):
		return false
	var def := chapter_def(id)
	chapter_done[str(id)] = true
	var reward: Dictionary = def.get("reward", {})
	if reward.has("coins"):
		add_coins(int(reward["coins"]))
	if reward.has("tickets"):
		grant_reward_tickets(int(reward["tickets"]))
	if reward.has("xray"):
		xray += int(reward["xray"])
	if reward.has("lens"):
		lens += int(reward["lens"])
	add_xp(int(def.get("xp_reward", 0)))
	# فصل بعد را اگر باز شد، فعال کن.
	var next_id := id + 1
	if next_id <= Chapters.count() and is_chapter_unlocked(next_id):
		chapter_active = next_id
	chapter_changed.emit()
	inventory_changed.emit()
	check_achievements()
	save_game()
	return true


func set_active_chapter(id: int) -> bool:
	if not is_chapter_unlocked(id):
		return false
	chapter_active = id
	chapter_changed.emit()
	save_game()
	return true


func chapter_reward_text(def: Dictionary) -> String:
	var reward: Dictionary = def.get("reward", {})
	var parts: Array[String] = []
	if reward.has("coins"):
		parts.append("%s تومان" % Fmt.money(int(reward["coins"])))
	if reward.has("tickets"):
		parts.append("%s بلیط" % Fmt.fa_digits(str(reward["tickets"])))
	if reward.has("xray"):
		parts.append("%s اشعهٔ ایکس" % Fmt.fa_digits(str(reward["xray"])))
	if reward.has("lens"):
		parts.append("%s ذره‌بین" % Fmt.fa_digits(str(reward["lens"])))
	var xp_reward := int(def.get("xp_reward", 0))
	if xp_reward > 0:
		parts.append("%s تجربه" % Fmt.fa_digits(str(xp_reward)))
	return " + ".join(parts)


# ---------------------------------------------------------------- رقیب همیشگی

func player_level() -> int:
	return level


func trickster_level() -> int:
	return 1 + int(rival_wins / 3)


## وضعیت رقابت: ۱ یعنی بازیکن جلوتر، ۰ مساوی، ۱- یعنی مشدی رمضون جلوتر.
func rivalry_status() -> int:
	var p := 1 + int(player_wins / 3)
	var t := trickster_level()
	if p > t:
		return 1
	if p < t:
		return -1
	return 0


# ---------------------------------------------------------------- دستاوردها

func achievement_progress(def: Dictionary) -> int:
	var metric := str(def["metric"])
	if metric == "discovered":
		return discovered_count()
	if metric == "chapters_done":
		return chapter_done.size()
	return int(stats.get(metric, 0))


## دستاوردهای تازه را باز و جایزه‌شان را اضافه می‌کند. خروجی: فهرست شناسه‌ها.
func check_achievements() -> Array:
	var unlocked: Array = []
	for def in ACHIEVEMENTS:
		if achievements.has(def["id"]):
			continue
		if achievement_progress(def) >= int(def["target"]):
			achievements[def["id"]] = true
			unlocked.append(def["id"])
			var reward: Dictionary = def["reward"]
			if reward.has("coins"):
				add_coins(int(reward["coins"]))
			if reward.has("tickets"):
				grant_reward_tickets(int(reward["tickets"]))
			if reward.has("xray"):
				xray += int(reward["xray"])
			if reward.has("lens"):
				lens += int(reward["lens"])
	if not unlocked.is_empty():
		achievements_changed.emit()
		inventory_changed.emit()
	return unlocked


func achievement_reward_text(def: Dictionary) -> String:
	var reward: Dictionary = def["reward"]
	var parts: Array[String] = []
	if reward.has("coins"):
		parts.append("%s تومان" % Fmt.money(int(reward["coins"])))
	if reward.has("tickets"):
		parts.append("%s بلیط" % Fmt.fa_digits(str(reward["tickets"])))
	return " + ".join(parts)


# ---------------------------------------------------------------- فروشگاه (فقط سکهٔ بازی)

## خرید با سکهٔ بازی. خروجی: {ok: bool, message: String}
func buy_product(id: String) -> Dictionary:
	var product := {}
	for p in PRODUCTS:
		if p["id"] == id:
			product = p
			break
	if product.is_empty():
		return {"ok": false, "message": "این محصول وجود ندارد."}
	var block := product_block_reason(id)
	if block != "":
		return {"ok": false, "message": block}
	var price := product_price(id)
	if coins < price:
		return {"ok": false, "message": "پول کافی نداری."}
	coins -= price
	match id:
		"ticket1":
			add_tickets(1)
		"ticket3":
			add_tickets(3)
		"xray":
			xray += 1
			inventory_changed.emit()
		"lens":
			lens += 1
			inventory_changed.emit()
	coins_changed.emit()
	save_game()
	return {"ok": true, "message": "«" + str(product["title"]) + "» خریده شد."}


## ضریب قیمت فروشگاه بر اساس مقیاس فصل فعال: هر چه لات‌های فصل بزرگ‌تر باشند،
## بلیط و ابزار هم گران‌تر می‌شوند تا سکه در بازی‌های طولانی بی‌ارزش نشود.
func shop_scale() -> float:
	var def := chapter_def(chapter_active)
	var max_value := float(def.get("max_value", 200000))
	return pow(clampf(max_value / 200000.0, 1.0, 40.0), 0.55)


## قیمت روز محصول با سکهٔ بازی (قیمت پایه × ضریب فصل).
func product_price(id: String) -> int:
	var base := 0
	for product in PRODUCTS:
		if product["id"] == id:
			base = int(product["price"])
			break
	if base <= 0:
		return 0
	var exponent := 0.8 if id in ["lens", "xray"] else 1.0
	var price := float(base) * pow(shop_scale(), exponent)
	return maxi(base, int(round(price / 1000.0)) * 1000)


func product_block_reason(id: String) -> String:
	var product := {}
	for p in PRODUCTS:
		if p["id"] == id:
			product = p
			break
	if product.is_empty():
		return "ناموجود"
	var need := 0
	if id == "ticket1":
		need = 1
	elif id == "ticket3":
		need = 3
	if need > 0 and tickets + need > MAX_TICKETS:
		return "سقف ۵ بلیط پر شد"
	if coins < product_price(id):
		return "پول کافی نداری"
	return ""


# ---------------------------------------------------------------- مأموریت‌های روزانه

func today_string() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]


func _check_day_change() -> void:
	var today := today_string()
	if mission_date == today and missions.size() > 0:
		return
	mission_date = today
	missions = _generate_missions(today)
	missions_changed.emit()
	save_game()


func _generate_missions(date_key: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(date_key)
	var pool: Array = MISSION_POOL.duplicate()
	var picked: Array = []
	for i in 3:
		if pool.is_empty():
			break
		var idx := rng.randi_range(0, pool.size() - 1)
		var def: Dictionary = pool[idx]
		pool.remove_at(idx)
		picked.append({"id": def["id"], "progress": 0, "claimed": false})
	return picked


func mission_def(id: String) -> Dictionary:
	for def in MISSION_POOL:
		if def["id"] == id:
			return def
	return {}


## پیشرفت مأموریت‌های امروز را جلو می‌برد.
func record_event(event: String, amount: int = 1) -> void:
	var changed := false
	for m in missions:
		if m["claimed"]:
			continue
		var def := mission_def(m["id"])
		if def.is_empty() or def["event"] != event:
			continue
		var target := int(def["target"])
		if int(m["progress"]) < target:
			m["progress"] = mini(target, int(m["progress"]) + amount)
			changed = true
	if changed:
		missions_changed.emit()


func mission_claimable(index: int) -> bool:
	if index < 0 or index >= missions.size():
		return false
	var m: Dictionary = missions[index]
	if m["claimed"]:
		return false
	var def := mission_def(m["id"])
	return not def.is_empty() and int(m["progress"]) >= int(def["target"])


func claim_mission(index: int) -> bool:
	if not mission_claimable(index):
		return false
	var m: Dictionary = missions[index]
	var def := mission_def(m["id"])
	m["claimed"] = true
	var reward: Dictionary = def["reward"]
	if reward.has("coins"):
		add_coins(int(reward["coins"]))
	if reward.has("tickets"):
		grant_reward_tickets(int(reward["tickets"]))
	missions_changed.emit()
	save_game()
	return true


func mission_reward_text(def: Dictionary) -> String:
	var reward: Dictionary = def.get("reward", {})
	var parts: Array[String] = []
	if reward.has("coins"):
		parts.append("%s تومان" % Fmt.money(int(reward["coins"])))
	if reward.has("tickets"):
		parts.append("%s بلیط" % Fmt.fa_digits(str(reward["tickets"])))
	return " + ".join(parts)


# ---------------------------------------------------------------- تنظیمات

func set_setting(key: String, value: bool) -> void:
	settings[key] = value
	settings_changed.emit()
	save_game()


# ---------------------------------------------------------------- ذخیره و بازیابی

func _reset_state() -> void:
	coins = STARTING_COINS
	tickets = STARTING_TICKETS
	ticket_clock = 0.0
	xray = 0
	lens = 0
	piggy = 0
	debt = 0
	vitrine = []
	collection = {}
	rival_state = _default_rival_state()
	rival_offers = []
	rival_offer_seq = 0
	stats = {"lots_won": 0, "lots_lost": 0, "total_profit": 0, "best_lot_profit": 0, "worst_lot_loss": 0}
	xp = 0
	level = 1
	player_wins = 0
	rival_wins = 0
	missions = []
	mission_date = ""
	chapter_active = 1
	chapter_progress = {}
	chapter_done = {}
	achievements = {}
	round_pending = false
	rival_round = {}
	rival_last_round = {}
	orders = []
	order_seq = 0
	rival_grudge = {}
	tutorial_seen = false
	settings = {"music": true, "sfx": true, "vibrate": true}


func save_game() -> void:
	_tick_tickets()
	var data := {
		"version": SAVE_VERSION,
		"coins": coins,
		"tickets": tickets,
		"ticket_clock": ticket_clock,
		"last_seen": Time.get_unix_time_from_system(),
		"xray": xray,
		"lens": lens,
		"piggy": piggy,
		"debt": debt,
		"vitrine": vitrine,
		"collection": collection,
		"stats": stats,
		"xp": xp,
		"level": level,
		"player_wins": player_wins,
		"rival_wins": rival_wins,
		"mission_date": mission_date,
		"missions": missions,
		"chapter_active": chapter_active,
		"chapter_progress": chapter_progress,
		"chapter_done": chapter_done,
		"achievements": achievements,
		"settings": settings,
		"round_pending": round_pending,
		"rival_last_round": rival_last_round,
		"orders": orders,
		"order_seq": order_seq,
		"rival_grudge": rival_grudge,
		"rival_state": rival_state,
		"rival_offers": rival_offers,
		"rival_offer_seq": rival_offer_seq,
		"tutorial_seen": tutorial_seen,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("ذخیرهٔ بازی ممکن نشد: " + str(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data, "  "))
	file.close()


func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("فایل ذخیره خراب بود؛ بازی از اول شروع می‌شود.")
		return
	var data: Dictionary = parsed
	var save_ver := int(data.get("version", 0))
	if save_ver < 2 or save_ver > SAVE_VERSION:
		push_warning("نسخهٔ ذخیرهٔ قدیمی بود؛ بازی از اول شروع می‌شود.")
		return
	coins = maxi(0, int(data.get("coins", STARTING_COINS)))
	tickets = clampi(int(data.get("tickets", STARTING_TICKETS)), 0, MAX_TICKETS)
	xray = maxi(0, int(data.get("xray", 0)))
	lens = maxi(0, int(data.get("lens", 0)))
	piggy = maxi(0, int(data.get("piggy", 0)))
	debt = maxi(0, int(data.get("debt", 0)))
	vitrine = []
	var saved_vitrine: Variant = data.get("vitrine", [])
	if typeof(saved_vitrine) == TYPE_ARRAY:
		for raw in saved_vitrine:
			if typeof(raw) == TYPE_DICTIONARY and int(raw.get("payout", 0)) > 0:
				vitrine.append({"name": str(raw.get("name", "لات")), "payout": int(raw["payout"])})
	var saved_collection: Variant = data.get("collection", {})
	if typeof(saved_collection) == TYPE_DICTIONARY:
		collection = {}
		for id in saved_collection:
			if items_by_id.has(id):
				collection[id] = int(saved_collection[id])
	stats = {}
	var saved_stats: Variant = data.get("stats", {})
	if typeof(saved_stats) == TYPE_DICTIONARY:
		for key in saved_stats:
			stats[key] = int(saved_stats[key])
	xp = maxi(0, int(data.get("xp", 0)))
	level = clampi(int(data.get("level", 1)), 1, LEVEL_CAP)
	# اگر مرحله با تجربه نمی‌خواند، از تجربه حسابش کن.
	if level == 1 and xp >= xp_needed(1):
		var l := 1
		while l < LEVEL_CAP and xp >= total_xp_for_level(l + 1):
			l += 1
		level = l
	player_wins = maxi(0, int(data.get("player_wins", 0)))
	rival_wins = maxi(0, int(data.get("rival_wins", 0)))
	mission_date = str(data.get("mission_date", ""))
	var saved_missions: Variant = data.get("missions", [])
	if typeof(saved_missions) == TYPE_ARRAY:
		missions = []
		for raw in saved_missions:
			if typeof(raw) == TYPE_DICTIONARY and not mission_def(str(raw.get("id", ""))).is_empty():
				missions.append({
					"id": str(raw["id"]),
					"progress": int(raw.get("progress", 0)),
					"claimed": bool(raw.get("claimed", false)),
				})
	chapter_active = clampi(int(data.get("chapter_active", 1)), 1, Chapters.count())
	chapter_progress = {}
	var saved_progress: Variant = data.get("chapter_progress", {})
	if typeof(saved_progress) == TYPE_DICTIONARY:
		for key in saved_progress:
			if typeof(saved_progress[key]) == TYPE_DICTIONARY:
				var raw: Dictionary = saved_progress[key]
				chapter_progress[str(key)] = {
					"wins": int(raw.get("wins", 0)), "profit": int(raw.get("profit", 0)),
					"best_profit": int(raw.get("best_profit", 0)), "rare": int(raw.get("rare", 0)),
					"legendary": int(raw.get("legendary", 0)), "beat_trickster": int(raw.get("beat_trickster", 0)),
					"passed_risky": int(raw.get("passed_risky", 0)), "tools_used": int(raw.get("tools_used", 0)),
					"danger_wins": int(raw.get("danger_wins", 0)),
					"orders_done": int(raw.get("orders_done", 0)), "repairs": int(raw.get("repairs", 0)),
				}
	chapter_done = {}
	var saved_done: Variant = data.get("chapter_done", {})
	if typeof(saved_done) == TYPE_DICTIONARY:
		for key in saved_done:
			if bool(saved_done[key]) and int(key) >= 1 and int(key) <= Chapters.count():
				chapter_done[str(int(key))] = true
	achievements = {}
	var saved_ach: Variant = data.get("achievements", {})
	if typeof(saved_ach) == TYPE_DICTIONARY:
		for def in ACHIEVEMENTS:
			if bool(saved_ach.get(def["id"], false)):
				achievements[def["id"]] = true
	var saved_settings: Variant = data.get("settings", {})
	if typeof(saved_settings) == TYPE_DICTIONARY:
		for key in ["music", "sfx", "vibrate"]:
			if saved_settings.has(key):
				settings[key] = bool(saved_settings[key])
	rival_last_round = {}
	var saved_rival: Variant = data.get("rival_last_round", {})
	if typeof(saved_rival) == TYPE_DICTIONARY:
		for persona in saved_rival:
			if not Rivals.PERSONAS.has(persona) or typeof(saved_rival[persona]) != TYPE_DICTIONARY:
				continue
			var raw_r: Dictionary = saved_rival[persona]
			rival_last_round[persona] = {
				"appeared": maxi(0, int(raw_r.get("appeared", 0))), "wins": maxi(0, int(raw_r.get("wins", 0))),
				"bids": maxi(0, int(raw_r.get("bids", 0))), "bluffed": maxi(0, int(raw_r.get("bluffed", 0))),
				"spent": maxi(0, int(raw_r.get("spent", 0))),
			}
	# سفارش‌های مشتری
	orders = []
	var saved_orders: Variant = data.get("orders", [])
	if typeof(saved_orders) == TYPE_ARRAY:
		for raw_o in saved_orders:
			if typeof(raw_o) != TYPE_DICTIONARY:
				continue
			var otheme := str(raw_o.get("theme", ""))
			if not (otheme in THEMES):
				continue
			orders.append({
				"id": maxi(1, int(raw_o.get("id", 0))), "theme": otheme,
				"customer": str(raw_o.get("customer", CUSTOMERS.get(otheme, "مشتری"))),
				"bonus": maxi(0, int(raw_o.get("bonus", 0))), "xp": maxi(0, int(raw_o.get("xp", 15))),
			})
	order_seq = maxi(0, int(data.get("order_seq", 0)))
	# کینهٔ رقبا
	rival_grudge = {}
	var saved_grudge: Variant = data.get("rival_grudge", {})
	if typeof(saved_grudge) == TYPE_DICTIONARY:
		for persona in saved_grudge:
			if Rivals.PERSONAS.has(str(persona)):
				rival_grudge[str(persona)] = clampi(int(saved_grudge[persona]), 0, GRUDGE_MAX)
	# سرمایه و کلکسیون رقبا
	rival_state = _default_rival_state()
	var saved_rival_state: Variant = data.get("rival_state", {})
	if typeof(saved_rival_state) == TYPE_DICTIONARY:
		for persona in saved_rival_state:
			if not Rivals.PERSONAS.has(str(persona)) or typeof(saved_rival_state[persona]) != TYPE_DICTIONARY:
				continue
			var raw_s: Dictionary = saved_rival_state[persona]
			var st: Dictionary = _ensure_rival_entry(str(persona))
			st["coins"] = maxi(0, int(raw_s.get("coins", int(st["coins"]))))
			st["wins"] = maxi(0, int(raw_s.get("wins", 0)))
			st["trades"] = maxi(0, int(raw_s.get("trades", 0)))
			st["spent"] = maxi(0, int(raw_s.get("spent", 0)))
			st["collection"] = {}
			var saved_col: Variant = raw_s.get("collection", {})
			if typeof(saved_col) == TYPE_DICTIONARY:
				for id in saved_col:
					if items_by_id.has(str(id)) and int(saved_col[id]) > 0:
						st["collection"][str(id)] = int(saved_col[id])
	# پیشنهادهای باز رقبا
	rival_offers = []
	var saved_offers: Variant = data.get("rival_offers", [])
	if typeof(saved_offers) == TYPE_ARRAY:
		for raw_offer in saved_offers:
			if typeof(raw_offer) != TYPE_DICTIONARY:
				continue
			var opersona := str(raw_offer.get("persona", ""))
			var okind := str(raw_offer.get("kind", ""))
			var oitem := str(raw_offer.get("item_id", ""))
			var oprice := int(raw_offer.get("price", 0))
			if Rivals.PERSONAS.has(opersona) and okind in ["buy", "sell"] and items_by_id.has(oitem) and oprice > 0:
				rival_offers.append({"id": maxi(1, int(raw_offer.get("id", 0))), "persona": opersona,
					"kind": okind, "item_id": oitem, "price": oprice})
	rival_offer_seq = maxi(rival_offer_seq, int(data.get("rival_offer_seq", 0)))
	for offer in rival_offers:
		rival_offer_seq = maxi(rival_offer_seq, int(offer["id"]))
	tutorial_seen = bool(data.get("tutorial_seen", false))
	# اگر بازی وسط دور بسته شده، بلیط آن دور برمی‌گردد.
	round_pending = bool(data.get("round_pending", false))
	if round_pending:
		round_pending = false
		tickets = mini(MAX_TICKETS, tickets + 1)
	# بلیط‌هایی که موقع نبودن بازیکن شارژ شده‌اند.
	var elapsed := maxf(0.0, Time.get_unix_time_from_system() - float(data.get("last_seen", 0.0)))
	ticket_clock = float(data.get("ticket_clock", 0.0))
	if tickets >= MAX_TICKETS:
		ticket_clock = 0.0
	else:
		ticket_clock += elapsed
		while ticket_clock >= TICKET_RECHARGE_SECONDS and tickets < MAX_TICKETS:
			ticket_clock -= TICKET_RECHARGE_SECONDS
			tickets += 1
		if tickets >= MAX_TICKETS:
			ticket_clock = 0.0


## فقط برای تست/توسعه: بازی را به حالت اول برمی‌گرداند و ذخیره را پاک می‌کند.
func debug_reset_save() -> void:
	_reset_state()
	ensure_orders()
	_check_day_change()
	save_game()
	coins_changed.emit()
	tickets_changed.emit()
	inventory_changed.emit()
	collection_changed.emit()
	level_changed.emit()
	chapter_changed.emit()
	achievements_changed.emit()
	settings_changed.emit()
	rivals_changed.emit()
