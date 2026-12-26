extends Control
## صحنهٔ حراج «حراج»: هر دور چند لات با سرنخ‌های وزن، برچسب، ظاهر و «نگاه اول».
## بعضی لات‌ها آسیب‌دیده یا بدل‌اند (از روی ظاهر و اعتبار برچسب می‌شود حدس زد).
## بعد از برد، بازیکن قیمت واقعی را می‌بیند و انتخاب می‌کند: فروش فوری، تمیزکاری یا ویترین.

enum Phase { PREVIEW, BIDDING, REVEAL, RESULT, SUMMARY }

const HOLDER_NONE := -1
const HOLDER_PLAYER := -2
const PREVIEW_SECONDS := 4.0
const AI_DELAY := 0.5
const BG_COLOR := Color("#F4EFE6")
const INK := Color("#2C2A27")
const MUTED := Color("#7B7265")
const GREEN := Color("#2E8B57")
const RED := Color("#C9463D")
const GOLD_TEXT := Color("#A9691A")
const SOFT_BG := Color("#F3EEE4")
const TEAL := Color("#147D74")

## پنج نوع لات؛ وزن پایهٔ ظرف هم در سرنخ وزن مهم است.
const CONTAINERS := {
	"suitcase": {"title": "چمدان مسافرتی", "base_weight": 1.5},
	"warehouse": {"title": "انبار", "base_weight": 9.0},
	"antique_box": {"title": "جعبهٔ عتیقه", "base_weight": 1.8},
	"safe_box": {"title": "صندوق امانات", "base_weight": 4.5},
	"chest": {"title": "صندوقچهٔ چوبی", "base_weight": 2.6},
	"crate": {"title": "صندوق بار چوبی", "base_weight": 6.5},
}

## ظاهر لات و احتمال خرابی/بدل بودن آن. این عددها در راهنما هم گفته می‌شود.
const LOOKS := [
	{"id": "dry", "title": "سالم و خشک", "risk": 0.04, "color": Color("#2E8B57"), "weight": 0.38},
	{"id": "ok", "title": "معمولی", "risk": 0.12, "color": Color("#7B7265"), "weight": 0.34},
	{"id": "damp", "title": "نم‌خورده", "risk": 0.28, "color": Color("#A9691A"), "weight": 0.20},
	{"id": "rotten", "title": "پوسیده و آفتاب‌خورده", "risk": 0.50, "color": Color("#C9463D"), "weight": 0.08},
]

## منبع برچسب و اعتبار آن: هر چه اعتبار کمتر، احتمال دروغ بودن برچسب بیشتر.
const LABEL_SOURCES := [
	{"id": "official", "title": "برچسب رسمی انبار", "trust": 0.85, "trust_title": "زیاد", "color": Color("#2E8B57"), "weight": 0.28},
	{"id": "seller", "title": "برچسب فروشنده", "trust": 0.60, "trust_title": "متوسط", "color": Color("#3F6FB5"), "weight": 0.32},
	{"id": "old", "title": "برچسب قدیمی", "trust": 0.45, "trust_title": "کم", "color": Color("#A9691A"), "weight": 0.24},
	{"id": "shady", "title": "برچسب مشکوک", "trust": 0.20, "trust_title": "خیلی کم", "color": Color("#C9463D"), "weight": 0.16},
]

const CONFETTI_COLORS := [
	Color("#E39B2D"), Color("#147D74"), Color("#C9463D"),
	Color("#3F6FB5"), Color("#F5EBDD"), Color("#8A5FA8"),
]

# --- گره‌های صحنه ---
@onready var _exit_button: Button = %ExitButton
@onready var _round_label: Label = %RoundLabel
@onready var _coins_label: Label = %CoinsLabel
@onready var _stage: Control = %Stage
@onready var _lot_art: LotArt = %LotArt
@onready var _lot_title: Label = %LotTitle
@onready var _license_label: Label = %LicenseLabel
@onready var _look_chip: Label = %LookChip
@onready var _weight_chip: Label = %WeightChip
@onready var _label_text: Label = %LabelText
@onready var _trust_chip: Label = %TrustChip
@onready var _peek_label: Label = %PeekLabel
@onready var _xray_panel: PanelContainer = %XrayPanel
@onready var _xray_list: VBoxContainer = %XrayList
@onready var _preview_row: HBoxContainer = %PreviewRow
@onready var _preview_label: Label = %PreviewLabel
@onready var _preview_bar: ProgressBar = %PreviewBar
@onready var _xray_button: Button = %XrayButton
@onready var _lens_button: Button = %LensButton
@onready var _price_card: PanelContainer = %PriceCard
@onready var _holder_label: Label = %HolderLabel
@onready var _price_label: Label = %PriceLabel
@onready var _step_label: Label = %StepLabel
@onready var _base_label: Label = %BaseLabel
@onready var _rivals_list: VBoxContainer = %RivalsList
@onready var _rivals_scroll: ScrollContainer = $Main/Column/PriceCard/PriceLayout/RivalsScroll
@onready var _bid_button: Button = %BidButton
@onready var _pass_button: Button = %PassButton

# --- پوشش‌های ساخته‌شده در کد ---
var _result_overlay: Control
var _reveal_area: Control
var _reveal_art: LotArt
var _reveal_item: ItemArt
var _confetti_layer: Control
var _result_title: Label
var _items_row: HBoxContainer
var _expert_text: Label
var _appraisal_note: Label
var _breakdown: VBoxContainer
var _total_label: Label
var _sale_hint: Label
var _sale_box: VBoxContainer
var _quick_button: Button
var _clean_button: Button
var _repair_button: Button
var _customer_button: Button
var _danger_button: Button
var _vitrine_button: Button
var _sale_error: Label
var _next_button: Button
var _why_box: PanelContainer
var _why_list: VBoxContainer

var _summary_overlay: Control
var _summary_lines: VBoxContainer
var _result_scroll: ScrollContainer
var _summary_scroll: ScrollContainer
var _summary_total: Label
var _summary_note: Label
var _summary_next_button: Button
var _summary_shop_button: Button
var _summary_can_start := false
var _customer_order_index := -1

var _confirm_overlay: Control

# --- وضعیت دور ---
var rng := RandomNumberGenerator.new()
var chapter: Dictionary = {}
var chapter_id := 1
var lots: Array[Dictionary] = []
var lot_index := 0
var round_lots := 0
var round_profit := 0
var round_wins := 0
var round_losses := 0
var sold_pending := 0
var _round_active := false

# --- وضعیت لات ---
var phase: int = Phase.PREVIEW
var preview_left := 0.0
var _last_tick_second := -1
var xray_shown := false
var lens_shown := false
var current_price := 0
var step := 1000
var holder := HOLDER_NONE
var rivals: Array[Dictionary] = []
var license_amount := 0
var license_paid := 0
var player_last_bid := 0
var player_bid_count := 0
var pass_price := 0
var ai_busy := false
var turn_token := 0
var last_result: Dictionary = {}
var _last_price_text := ""


func _ready() -> void:
	rng.randomize()
	GameState.coins_changed.connect(_refresh_coins)
	_exit_button.pressed.connect(_on_exit_pressed)
	_bid_button.pressed.connect(_on_bid_pressed)
	_pass_button.pressed.connect(_on_pass_pressed)
	_xray_button.pressed.connect(_on_xray_pressed)
	_lens_button.pressed.connect(_on_lens_pressed)
	_refresh_coins()
	SafeArea.apply($Main)
	_build_result_overlay()
	_build_summary_overlay()
	Sfx.play_music("auction")
	if not GameState.begin_round():
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
		return
	_round_active = true
	_begin_new_round()


func _process(delta: float) -> void:
	if phase != Phase.PREVIEW:
		return
	preview_left -= delta
	_preview_bar.value = maxf(0.0, preview_left)
	_preview_label.text = "%s ثانیه تا شروع حراج…" % Fmt.fa_digits(str(int(ceil(maxf(0.0, preview_left)))))
	var sec := int(ceil(preview_left))
	if sec != _last_tick_second and sec >= 1 and sec <= int(PREVIEW_SECONDS):
		_last_tick_second = sec
		Sfx.play("tick", -14.0)
	if preview_left <= 0.0:
		_start_bidding()


func _refresh_coins() -> void:
	_coins_label.text = Fmt.toman(GameState.coins)


# ============================================================ ساخت دور و لات‌ها

func _begin_new_round() -> void:
	chapter_id = GameState.chapter_active
	chapter = GameState.chapter_def(chapter_id)
	if chapter.is_empty():
		chapter = Chapters.LIST[0]
	chapter_id = int(chapter["id"])
	round_profit = 0
	round_wins = 0
	round_losses = 0
	sold_pending = 0
	round_lots = rng.randi_range(int(chapter["lots_min"]), int(chapter["lots_max"]))
	lots.clear()
	for i in round_lots:
		lots.append(_make_lot())
	lot_index = 0
	_start_lot(0)


## ساخت یک لات بر اساس فصل فعلی. (در تست هم مستقیم صدا زده می‌شود.)
func _make_lot() -> Dictionary:
	var coins := maxi(3000, GameState.coins)
	# --- نوع ظرف ---
	var container_roll := rng.randf()
	var kind := "suitcase"
	var acc := 0.0
	var weights: Dictionary = chapter.get("containers", {"suitcase": 0.6, "warehouse": 0.3, "antique_box": 0.1, "safe_box": 0.0})
	for candidate in ["suitcase", "warehouse", "antique_box", "safe_box", "chest", "crate"]:
		acc += float(weights.get(candidate, 0.0))
		if container_roll <= acc:
			kind = candidate
			break
	# --- ظاهر و شانس خرابی ---
	var look := _pick_weighted(LOOKS, "weight")
	var bad_risk := clampf(float(look["risk"]) + float(chapter.get("bad_bonus", 0.0)), 0.0, 0.85)
	var bad := rng.randf() < bad_risk

	# --- آیتم‌ها ---
	var item_cap := mini(int(chapter.get("max_value", 200000)), maxi(60000, int(coins * 1.8)))
	var main_item := _pick_item(kind, item_cap, [])
	var lot_items: Array = [main_item]
	var extra_count := 0
	match kind:
		"suitcase": extra_count = rng.randi_range(0, 1)
		"warehouse": extra_count = rng.randi_range(1, 2)
		"antique_box": extra_count = rng.randi_range(1, 2)
		"safe_box":
			extra_count = rng.randi_range(0, 1)
		"chest":
			extra_count = rng.randi_range(1, 2)
		"crate":
			extra_count = rng.randi_range(1, 2)
	for i in extra_count:
		var max_extra := maxi(25000, int(main_item["value"]) * 0.6)
		var used: Array = []
		for it in lot_items:
			used.append(it["id"])
		lot_items.append(_pick_item(kind, max_extra, used))
	lot_items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["value"]) > int(b["value"]))

	var nominal := 0
	var total_weight := float(CONTAINERS[kind]["base_weight"])
	for it in lot_items:
		nominal += int(it["value"])
		total_weight += float(it["weight"])
	total_weight = maxf(0.3, total_weight + rng.randf_range(-0.2, 0.5))

	# --- ارزش واقعی: لات خراب (آسیب‌دیده/بدل) خیلی کمتر می‌ارزد ---
	var real_factor := 1.0
	if bad:
		real_factor = rng.randf_range(0.28, 0.45)
	var real_value := int(round(float(nominal) * real_factor / 1000.0)) * 1000

	# --- برچسب با منبع و اعتبار ---
	var source := _pick_weighted(LABEL_SOURCES, "weight")
	var truthful := rng.randf() < float(source["trust"])
	var claim_theme := str(main_item["theme"])
	if not truthful:
		var themes: Array = ["فرش و پارچه", "ظروف و زیورآلات", "ساعت‌های قدیمی", "کتاب و قاب", "لوازم برقی و مکانیکی", "وسایل خانه"]
		var lot_themes: Array = []
		for it in lot_items:
			lot_themes.append(str(it["theme"]))
		themes = themes.filter(func(t: String) -> bool: return not (t in lot_themes))
		if themes.is_empty():
			themes = ["وسایل خانه"]
		claim_theme = str(themes[rng.randi_range(0, themes.size() - 1)])
	var label := {
		"source_id": source["id"],
		"source_title": source["title"],
		"trust_title": source["trust_title"],
		"color": source["color"],
		"theme": claim_theme,
		"truthful": truthful,
	}

	# --- نگاه اول: سرنخ یکی از آیتم‌های داخل لات (همیشه راست است) ---
	var peek_index := 0
	if lot_items.size() > 1 and rng.randf() < 0.45:
		peek_index = rng.randi_range(1, lot_items.size() - 1)
	var peek_item: Dictionary = lot_items[peek_index]

	# --- قیمت پایه، پله و پول مجوز ---
	var factor := rng.randf_range(0.32, 0.56)
	var base_price := int(round(float(nominal) * factor / 1000.0)) * 1000
	var affordable_cap := maxi(2000, int(coins * 0.55 / 1000.0) * 1000)
	if base_price > affordable_cap:
		base_price = affordable_cap
	base_price = maxi(1000, base_price)
	var step_value := maxi(1000, int(round(float(nominal) * 0.05 / 1000.0)) * 1000)
	var license := clampi(int(round(float(nominal) * GameState.LICENSE_PERCENT / 100.0 / 1000.0)) * 1000, GameState.LICENSE_MIN, GameState.LICENSE_MAX)

	return {
		"container": kind,
		"title": CONTAINERS[kind]["title"],
		"look": look,
		"label": label,
		"weight": snappedf(total_weight, 0.1),
		"weight_class": weight_class(total_weight),
		"peek_index": peek_index,
		"peek_hint": str(peek_item["hint"]),
		"peek_name": str(peek_item["name"]),
		"items": lot_items,
		"nominal": nominal,
		"real_value": real_value,
		"bad": bad,
		"base_price": base_price,
		"step": step_value,
		"license": license,
	}


## اگر لات با سفارش مشتری جور باشد، یک خط به «نگاه اول» اضافه می‌کند.
func _order_hint_for_lot(lot: Dictionary) -> String:
	var lines: Array[String] = []
	for order in GameState.orders:
		if GameState.lot_matches_order_theme(lot, str(order["theme"])):
			lines.append("سفارش %s: «%s»" % [str(order["customer"]), str(order["theme"])])
	if lines.is_empty():
		return ""
	return "\n" + "  •  ".join(lines)


func _pick_weighted(list: Array, weight_key: String) -> Dictionary:
	var total := 0.0
	for entry in list:
		total += float(entry[weight_key])
	var roll := rng.randf() * total
	var acc := 0.0
	for entry in list:
		acc += float(entry[weight_key])
		if roll <= acc:
			return entry
	return list[list.size() - 1]


func _item_rarity_weights(kind: String) -> Dictionary:
	var base: Dictionary = chapter.get("rarity", {"common": 50.0, "special": 32.0, "rare": 14.0, "legendary": 4.0})
	var out := {"common": float(base["common"]), "special": float(base["special"]), "rare": float(base["rare"]), "legendary": float(base["legendary"])}
	match kind:
		"warehouse":
			out["common"] *= 1.25
		"antique_box":
			out["common"] *= 0.8
			out["rare"] *= 1.35
			out["legendary"] *= 1.4
		"safe_box":
			out["common"] *= 0.7
			out["rare"] *= 1.5
			out["legendary"] *= 1.6
		"chest":
			out["common"] *= 0.65
			out["special"] *= 1.1
			out["rare"] *= 1.55
			out["legendary"] *= 1.8
		"crate":
			out["common"] *= 0.6
			out["special"] *= 1.1
			out["rare"] *= 1.5
			out["legendary"] *= 1.7
	return out


## انتخاب آیتم: اول کمیابی را با وزن فصل انتخاب می‌کند، بعد یک آیتم هم‌کمیابی که در سقف ارزش جا می‌شود.
## این‌طور شانس آیتم کمیاب/افسانه‌ای واقعاً همان وزن فصل است و به تعداد آیتم‌های هر کمیابی وابسته نیست.
func _pick_item(kind: String, max_value: int, exclude: Array) -> Dictionary:
	var rarity_weights := _item_rarity_weights(kind)
	var by_rarity := {"common": [], "special": [], "rare": [], "legendary": []}
	for it in GameState.items:
		if int(it["value"]) > max_value:
			continue
		if it["id"] in exclude:
			continue
		var r := str(it["rarity"])
		if by_rarity.has(r):
			by_rarity[r].append(it)
	if by_rarity["common"].is_empty() and by_rarity["special"].is_empty() and by_rarity["rare"].is_empty() and by_rarity["legendary"].is_empty():
		# هیچ آیتمی در سقف جا نمی‌شود: ارزان‌ترین‌ها را بردار.
		var sorted: Array = GameState.items.duplicate()
		sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["value"]) < int(b["value"]))
		for i in sorted.size():
			if not (sorted[i]["id"] in exclude):
				return sorted[i]
		return GameState.items[0]
	var available: Array[String] = []
	var total := 0.0
	for r in ["common", "special", "rare", "legendary"]:
		if not by_rarity[r].is_empty():
			available.append(r)
			total += maxf(1.0, float(rarity_weights.get(r, 10.0)))
	var roll := rng.randf() * total
	var acc := 0.0
	var chosen := available[available.size() - 1]
	for r in available:
		acc += maxf(1.0, float(rarity_weights.get(r, 10.0)))
		if roll <= acc:
			chosen = r
			break
	var pool: Array = by_rarity[chosen]
	return pool[rng.randi_range(0, pool.size() - 1)]


static func weight_class(weight: float) -> String:
	if weight < 2.0:
		return "سبک"
	if weight < 5.0:
		return "متوسط"
	if weight < 9.0:
		return "سنگین"
	return "خیلی سنگین"


# ============================================================ شروع لات

func _start_lot(index: int) -> void:
	turn_token += 1
	phase = Phase.PREVIEW
	lot_index = index
	var lot: Dictionary = lots[index]
	xray_shown = false
	lens_shown = false
	preview_left = PREVIEW_SECONDS
	_last_tick_second = -1
	holder = HOLDER_NONE
	rivals = []
	ai_busy = false
	current_price = int(lot["base_price"])
	step = int(lot["step"])
	license_amount = int(lot["license"])
	license_paid = 0
	player_last_bid = 0
	player_bid_count = 0
	pass_price = 0
	last_result = {}
	_last_price_text = ""

	_result_overlay.visible = false
	_summary_overlay.visible = false
	_why_box.visible = false
	_close_confirm()

	_round_label.text = "لات %s از %s" % [Fmt.fa_digits(str(index + 1)), Fmt.fa_digits(str(round_lots))]
	_lot_art.set_lot(lot["container"], 0.0)
	_lot_title.text = str(lot["title"])
	_license_label.text = "ورودی حراج: %s (با اولین قیمت)" % Fmt.toman(license_amount)

	var look: Dictionary = lot["look"]
	_look_chip.text = "ظاهر: %s" % look["title"]
	_look_chip.add_theme_color_override("font_color", look["color"])
	_weight_chip.text = "وزن: %s کیلو (%s)" % [Fmt.decimal(float(lot["weight"])), lot["weight_class"]]
	var label: Dictionary = lot["label"]
	_label_text.text = "برچسب: «%s» از %s" % [label["theme"], label["source_title"]]
	_trust_chip.text = "اعتبار برچسب: %s" % label["trust_title"]
	_trust_chip.add_theme_color_override("font_color", label["color"])
	_peek_label.text = "نگاه اول: «%s»%s" % [lot["peek_hint"], _order_hint_for_lot(lot)]
	_customer_order_index = -1

	_price_label.text = Fmt.toman(current_price)
	_holder_label.text = "قیمت پایه"
	_step_label.text = "هر پله: %s" % Fmt.toman(step)
	_base_label.text = "قیمت پایه: %s" % Fmt.toman(current_price)
	_xray_panel.visible = false
	_clear_children(_xray_list)
	_clear_children(_rivals_list)
	var waiting := _make_label("رقبا تا شروع حراج سر می‌رسند…", &"Muted", HORIZONTAL_ALIGNMENT_CENTER)
	waiting.size_flags_vertical = Control.SIZE_EXPAND_FILL
	waiting.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	waiting.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rivals_list.add_child(waiting)
	_preview_row.visible = true
	_preview_bar.max_value = PREVIEW_SECONDS
	_preview_bar.value = PREVIEW_SECONDS
	_preview_label.text = "%s ثانیه تا شروع حراج…" % Fmt.fa_digits(str(int(PREVIEW_SECONDS)))
	_xray_button.visible = GameState.xray > 0
	_xray_button.disabled = false
	_xray_button.text = "اشعهٔ ایکس (%s)" % Fmt.fa_digits(str(GameState.xray))
	_lens_button.visible = GameState.lens > 0
	_lens_button.disabled = false
	_lens_button.text = "ذره‌بین (%s)" % Fmt.fa_digits(str(GameState.lens))
	_bid_button.text = "صبر کن، لات دارد باز می‌شود…"
	_bid_button.disabled = true
	_pass_button.disabled = true
	GameState.record_event("lot_seen")


func _on_xray_pressed() -> void:
	if phase != Phase.PREVIEW or xray_shown:
		return
	if not GameState.use_xray():
		return
	xray_shown = true
	GameState.add_chapter_metric("tools_used", chapter_id)
	Sfx.play("pop")
	Sfx.vibrate(15)
	var lot: Dictionary = lots[lot_index]
	_clear_children(_xray_list)
	var head := _make_label("اشعهٔ ایکس: هر چه داخل این لات است", &"Caption")
	head.add_theme_color_override("font_color", GOLD_TEXT)
	_xray_list.add_child(head)
	for it in lot["items"]:
		var condition_text := "آسیب‌دیده/بدل" if bool(lot["bad"]) else "سالم"
		var line := _make_label("• %s — ارزش: %s (%s) — %s" % [
			it["name"], Fmt.toman(int(it["value"])), Fmt.rarity_label(str(it["rarity"])), condition_text,
		], &"BodyMedium")
		line.add_theme_font_size_override("font_size", 17)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_xray_list.add_child(line)
	if bool(lot["bad"]):
		var warn := _make_label("کارشناس: این لات خراب یا بدل است! ارزش واقعی: %s (ارزش اسمی: %s)" % [
			Fmt.toman(int(lot["real_value"])), Fmt.toman(int(lot["nominal"]))], &"TealText")
		warn.add_theme_color_override("font_color", RED)
		warn.add_theme_font_size_override("font_size", 18)
		warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_xray_list.add_child(warn)
	else:
		var total := _make_label("لات سالم است. ارزش واقعی: %s" % Fmt.toman(int(lot["real_value"])), &"TealText")
		total.add_theme_font_size_override("font_size", 18)
		total.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_xray_list.add_child(total)
	_xray_panel.visible = true
	_xray_button.visible = false
	_lens_button.visible = false


func _on_lens_pressed() -> void:
	if phase != Phase.PREVIEW or lens_shown or xray_shown:
		return
	if not GameState.use_lens():
		return
	lens_shown = true
	GameState.add_chapter_metric("tools_used", chapter_id)
	Sfx.play("pop")
	Sfx.vibrate(15)
	var lot: Dictionary = lots[lot_index]
	_clear_children(_xray_list)
	var head := _make_label("ذره‌بین: لات سالم است یا نه؟", &"Caption")
	head.add_theme_color_override("font_color", GOLD_TEXT)
	_xray_list.add_child(head)
	var verdict: String
	if bool(lot["bad"]):
		verdict = "این لات خراب یا بدل است؛ زیاد قیمت نده (ولی می‌شود بازسازی‌اش کرد)."
	else:
		verdict = "این لات سالم است."
	var line := _make_label(verdict, &"BodyMedium")
	line.add_theme_font_size_override("font_size", 18)
	line.add_theme_color_override("font_color", RED if bool(lot["bad"]) else GREEN)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_xray_list.add_child(line)
	_xray_panel.visible = true
	_lens_button.visible = false
	_xray_button.visible = false


# ============================================================ حراج

func _start_bidding() -> void:
	phase = Phase.BIDDING
	var lot: Dictionary = lots[lot_index]
	current_price = int(lot["base_price"])
	holder = HOLDER_NONE
	ai_busy = false
	license_paid = 0
	rivals = Rivals.build(int(lot["nominal"]), rng, GameState.trickster_level(), chapter, str(lot["container"]), GameState.rival_grudge, GameState.rival_capitals())
	_preview_row.visible = false
	_refresh_bidding_ui()


func _next_bid_price() -> int:
	return current_price + step


func _commission_for(price: int) -> int:
	return int(round(float(price) * GameState.COMMISSION_PERCENT / 100.0))


func _on_bid_pressed() -> void:
	if phase != Phase.BIDDING or ai_busy or holder == HOLDER_PLAYER:
		return
	var next_price := _next_bid_price()
	var license_due := license_amount if license_paid == 0 else 0
	if next_price + license_due + _commission_for(next_price) > GameState.coins:
		return
	if license_paid == 0:
		# ورودی حراج فقط با اولین پیشنهاد کم می‌شود؛ اگر ببری برمی‌گردد، اگر ببازی می‌سوزد.
		license_paid = GameState.pay_license(license_amount)
		if license_paid == 0:
			_refresh_bidding_ui()
			return
	Sfx.play("bid")
	Sfx.vibrate(18)
	holder = HOLDER_PLAYER
	current_price = next_price
	player_last_bid = next_price
	player_bid_count += 1
	GameState.record_event("bid")
	ai_busy = true
	_refresh_bidding_ui()

	var token := turn_token
	await _run_ai_cycle()
	if token != turn_token or phase != Phase.BIDDING:
		return
	if holder == HOLDER_PLAYER:
		_finish_win()
	else:
		ai_busy = false
		_refresh_bidding_ui()


func _on_pass_pressed() -> void:
	if phase != Phase.BIDDING or ai_busy:
		return
	if player_bid_count == 0:
		var lot_now: Dictionary = lots[lot_index]
		var risk_now := float(lot_now["look"]["risk"]) + float(chapter.get("bad_bonus", 0.0))
		if risk_now >= 0.24:
			GameState.add_chapter_metric("passed_risky", chapter_id)
	Sfx.play("pass")
	pass_price = current_price
	ai_busy = true
	# صاحب فعلی قیمت را نگه می‌داریم تا اگر رقبا تا آخر ادامه دهند، همان برنده حساب شود.
	GameState.record_event("lot_passed")
	_refresh_bidding_ui()

	# اگر بازیکن پیشنهادی نداده باشد، رقبا تا آخر با هم می‌جنگند و برنده و قیمت نهایی معلوم می‌شود؛
	# پول ورودی حراج هم کم نمی‌شود.
	var token := turn_token
	while token == turn_token and phase == Phase.BIDDING and _active_rival_count() > 1:
		await _run_ai_cycle()
		if token != turn_token or phase != Phase.BIDDING:
			return
	if token != turn_token:
		return
	_finish_loss(_winner_rival())


## یک نوبت به همهٔ رقبای فعال (به‌جز صاحب فعلی پیشنهاد) می‌دهد.
## رفتار هر رقیب هر لات فرق دارد: چند نوبت صبر می‌کند، فقط تا سقف تعداد پیشنهادش ادامه می‌دهد،
## شانس ول کردن دارد، پرش قیمتش عوض می‌شود و کلک‌زن گاهی بلوف می‌زند و گاهی نه.
func _run_ai_cycle() -> void:
	var token := turn_token
	var skip_index: int = holder if holder >= 0 else -99
	for rival in rivals:
		if token != turn_token or phase != Phase.BIDDING:
			return
		if not bool(rival["active"]) or int(rival["index"]) == skip_index:
			continue
		await get_tree().create_timer(AI_DELAY).timeout
		if token != turn_token or phase != Phase.BIDDING:
			return
		# چند نوبت اول ممکن است تماشا کند.
		if int(rival.get("skip_cycles", 0)) > 0:
			rival["skip_cycles"] = int(rival["skip_cycles"]) - 1
			_refresh_bidding_ui()
			continue
		var bids_now := int(rival["bids"])
		# بی‌حوصله شدن: حتی زیر سقف هم ول می‌کند.
		var tired := bids_now >= int(rival.get("max_bids", 99))
		if not tired and bids_now > 0 and rng.randf() < float(rival.get("quit_chance", 0.0)):
			tired = true
		if tired:
			_drop_rival(rival)
			Sfx.play("pass", -14.0)
			_refresh_bidding_ui()
			continue
		var next_price := current_price + step
		var cap := int(rival["cap"])
		var jump := 1
		if rng.randf() < float(rival["jump_chance"]) and next_price + step <= cap:
			jump = 2
		next_price = current_price + step * jump
		var can_bid := next_price <= cap
		var is_bluff := false
		if not can_bid and rival["persona"] == "trick" and int(rival.get("bluff_left", 0)) > 0 and rng.randf() < float(rival.get("bluff_odds", 0.75)):
			# مشدی رمضون بعضی لات‌ها الکی بالاتر از سقفش قیمت می‌دهد تا بازیکن را بترساند.
			next_price = current_price + step
			can_bid = true
			is_bluff = true
		if can_bid:
			if is_bluff:
				rival["bluff_left"] = int(rival["bluff_left"]) - 1
				rival["bluffed"] = int(rival["bluffed"]) + 1
			current_price = next_price
			holder = int(rival["index"])
			rival["last_bid"] = next_price
			rival["bids"] = int(rival["bids"]) + 1
			if jump > 1:
				rival["jumped"] = int(rival["jumped"]) + 1
			Sfx.play("bid", -9.0)
		else:
			_drop_rival(rival)
			Sfx.play("pass", -14.0)
		_refresh_bidding_ui()


func _drop_rival(rival: Dictionary) -> void:
	rival["active"] = false
	rival["last_bid"] = 0


func _active_rival_count() -> int:
	var n := 0
	for rival in rivals:
		if bool(rival["active"]):
			n += 1
	return n


func _winner_rival() -> Variant:
	if holder >= 0:
		return rivals[holder]
	for rival in rivals:
		if bool(rival["active"]):
			return rival
	return null


func _refresh_bidding_ui() -> void:
	var bidding := phase == Phase.BIDDING
	var new_price_text := Fmt.toman(current_price)
	if new_price_text != _last_price_text and _last_price_text != "":
		_pop_price()
	_last_price_text = new_price_text
	_price_label.text = new_price_text

	match holder:
		HOLDER_PLAYER:
			_holder_label.text = "بالاترین قیمت مال توست"
		HOLDER_NONE:
			_holder_label.text = "قیمت پایه" if player_bid_count == 0 and pass_price == 0 else "هنوز کسی قیمت نداده"
		_:
			_holder_label.text = "بالاترین قیمت: " + str(rivals[holder]["name"])

	var next_price := _next_bid_price()
	var license_due := license_amount if license_paid == 0 else 0
	var total_due := next_price + license_due + _commission_for(next_price)
	var can_bid := bidding and not ai_busy and holder != HOLDER_PLAYER and total_due <= GameState.coins
	if not bidding:
		_bid_button.text = "صبر کن، لات دارد باز می‌شود…"
	elif holder == HOLDER_PLAYER:
		_bid_button.text = "نوبت رقیب است…"
	elif total_due > GameState.coins:
		_bid_button.text = "پول کافی نداری (%s)" % Fmt.toman(total_due)
	else:
		_bid_button.text = "قیمت بده: %s" % Fmt.toman(next_price)
	_bid_button.disabled = not can_bid
	_pass_button.disabled = not bidding or ai_busy

	_clear_children(_rivals_list)
	for rival in rivals:
		_rivals_list.add_child(_make_rival_row(rival))
	ScrollFix.apply(_rivals_scroll)


func _pop_price() -> void:
	if not is_instance_valid(_price_label):
		return
	_price_label.pivot_offset = _price_label.size * 0.5
	var tw := create_tween()
	tw.tween_property(_price_label, "scale", Vector2(1.12, 1.12), 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_price_label, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _make_rival_row(rival: Dictionary) -> Control:
	var row := PanelContainer.new()
	var is_holder := holder == int(rival["index"])
	if is_holder:
		var box := _flat_style(Color("#FBF1DF"), 14, 10, 6)
		box.border_color = Color("#EBD3A6")
		box.set_border_width_all(2)
		row.add_theme_stylebox_override("panel", box)
	else:
		row.add_theme_stylebox_override("panel", _flat_style(SOFT_BG, 14, 10, 6))
	if not bool(rival["active"]):
		row.modulate = Color(1, 1, 1, 0.6)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	row.add_child(line)

	# آواتار تخت: دایرهٔ رنگی با حرف اول اسم
	var avatar := PanelContainer.new()
	avatar.custom_minimum_size = Vector2(44, 44)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var circle := StyleBoxFlat.new()
	circle.bg_color = rival["color"]
	circle.set_corner_radius_all(22)
	avatar.add_theme_stylebox_override("panel", circle)
	var initial := _make_label(str(rival["initial"]), &"WhiteTitle", HORIZONTAL_ALIGNMENT_CENTER)
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	initial.add_theme_font_size_override("font_size", 20)
	avatar.add_child(initial)
	line.add_child(avatar)

	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	names.add_theme_constant_override("separation", -1)
	line.add_child(names)
	var name_label := _make_label("%s  •  %s" % [rival["name"], rival["tag"]], &"BodyMedium")
	name_label.add_theme_font_size_override("font_size", 18)
	names.add_child(name_label)
	var hobby_label := _make_label(str(rival["hobby"]), &"Small")
	hobby_label.add_theme_font_size_override("font_size", 16)
	hobby_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	names.add_child(hobby_label)
	var rival_persona := str(rival["persona"])
	var rival_st := GameState.rival_state_for(rival_persona)
	var wealth_label := _make_label("سرمایه: %s  •  بردها: %s  •  کلکسیون: %s قلم" % [
		Fmt.toman(int(rival_st["coins"])), Fmt.fa_digits(str(int(rival_st["wins"]))),
		Fmt.fa_digits(str(GameState.rival_collection_count(rival_persona)))], &"Tiny")
	wealth_label.add_theme_font_size_override("font_size", 15)
	wealth_label.add_theme_color_override("font_color", MUTED)
	wealth_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	names.add_child(wealth_label)
	if int(rival.get("grudge", 0)) > 0:
		var grudge_label := _make_label("کینه‌ای (%s از %s) — سقفش بالاتر رفته" % [
			Fmt.fa_digits(str(int(rival["grudge"]))), Fmt.fa_digits(str(GameState.GRUDGE_MAX))], &"Tiny")
		grudge_label.add_theme_font_size_override("font_size", 15)
		grudge_label.add_theme_color_override("font_color", RED)
		grudge_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		names.add_child(grudge_label)

	var status_box := VBoxContainer.new()
	status_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status_box.add_theme_constant_override("separation", 0)
	line.add_child(status_box)
	var status := _make_label(Rivals.state_text(rival, current_price), &"BodyMedium", HORIZONTAL_ALIGNMENT_RIGHT)
	status.add_theme_font_size_override("font_size", 17)
	var state := Rivals.state_text(rival, current_price)
	match state:
		"کشید کنار":
			status.add_theme_color_override("font_color", MUTED)
		"نزدیک سقف":
			status.add_theme_color_override("font_color", Color("#A9691A"))
		"تیز می‌رود":
			status.add_theme_color_override("font_color", Color("#C9463D"))
		"سرگرم":
			status.add_theme_color_override("font_color", INK)
		_:
			status.add_theme_color_override("font_color", MUTED)
	status_box.add_child(status)
	if int(rival["last_bid"]) > 0:
		var bid_label := _make_label(Fmt.toman(int(rival["last_bid"])), &"Caption", HORIZONTAL_ALIGNMENT_RIGHT)
		bid_label.add_theme_font_size_override("font_size", 16)
		status_box.add_child(bid_label)
	return row


# ============================================================ پایان لات

func _finish_win() -> void:
	phase = Phase.REVEAL
	ai_busy = false
	turn_token += 1
	var lot: Dictionary = lots[lot_index]
	var vs_trickster := false
	for rival in rivals:
		if bool(rival["is_trickster"]) and int(rival["bids"]) > 0:
			vs_trickster = true
	GameState.bump_grudge_for_outbid(rivals)
	GameState.note_rival_lot(rivals, "", 0)
	var register := GameState.register_lot_win(lot["items"], vs_trickster, chapter_id)
	last_result = {
		"win": true, "profit": 0, "vs_trickster": vs_trickster,
		"rare_count": int(register["rare_count"]),
		"xp_interim": int(register["xp"]), "xp_interim_result": register["xp_result"],
		"leveled": bool(register["xp_result"].get("leveled", false)),
	}
	round_wins += 1
	Sfx.vibrate(35)
	_populate_result(lot, true, _winner_rival())
	_result_overlay.visible = true
	_play_win_reveal(lot)


func _finish_loss(winner: Variant) -> void:
	phase = Phase.RESULT
	ai_busy = false
	turn_token += 1
	var lot: Dictionary = lots[lot_index]
	var trickster_won: bool = winner != null and bool(winner.get("is_trickster", false))
	var winner_persona := str(winner.get("persona", "")) if winner != null else ""
	if winner_persona != "":
		GameState.cool_grudge(winner_persona, 1)
		# سرمایهٔ رقیب برنده کم و آیتم‌ها به کلکسیونش اضافه می‌شود.
		GameState.rival_win_lot(winner_persona, current_price if winner != null else 0, lot["items"])
	GameState.note_rival_lot(rivals, winner_persona, current_price if winner != null else 0)
	var loss_result := GameState.complete_lot_loss(trickster_won, license_paid, chapter_id)
	round_losses += 1
	round_profit -= license_paid
	last_result = {"win": false, "profit": -license_paid, "winner": winner,
		"near_loss": _calc_near_loss(), "xp": int(loss_result["xp"])}
	_populate_result(lot, false, winner)
	_result_overlay.visible = true
	_next_button.disabled = false
	Sfx.play("lose", -8.0)


## اگر بازیکن نزدیک باخت بوده، مقدار کم‌آوردن را حساب می‌کند (فقط برای نشان دادن).
func _calc_near_loss() -> Dictionary:
	if player_bid_count <= 0 or license_paid <= 0:
		return {"is_near": false, "shortfall": 0}
	var declined_next := pass_price + step
	var shortfall := 0
	if declined_next > GameState.coins:
		shortfall = declined_next - GameState.coins
	else:
		shortfall = maxi(step, current_price - player_last_bid)
	if shortfall <= step * 2:
		return {"is_near": true, "shortfall": shortfall}
	return {"is_near": false, "shortfall": 0}


func _play_win_reveal(lot: Dictionary) -> void:
	_reveal_art.set_lot(lot["container"], 0.0)
	_clear_children(_confetti_layer)
	_reveal_item.setup(lot["items"][0], true)
	_reveal_item.visible = true
	_reveal_item.modulate.a = 0.0
	_reveal_item.scale = Vector2(0.1, 0.1)
	_reveal_item.rotation = -0.25
	_next_button.disabled = true
	_set_sale_buttons_enabled(false)
	_sale_hint.text = "لات دارد باز می‌شود…"
	Sfx.play("open")

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_method(_reveal_art.set_open, 0.0, 1.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_reveal_item, "modulate:a", 1.0, 0.10).set_delay(0.24)
	tw.tween_property(_reveal_item, "scale", Vector2(1.16, 1.16), 0.20).set_delay(0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_reveal_item, "rotation", 0.07, 0.20).set_delay(0.24)
	tw.tween_property(_reveal_item, "scale", Vector2(1.0, 1.0), 0.18).set_delay(0.46).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_reveal_item, "rotation", 0.0, 0.18).set_delay(0.46)

	var sfx_tw := create_tween()
	sfx_tw.tween_callback(func() -> void: Sfx.play("pop")).set_delay(0.25)
	sfx_tw.tween_callback(_spawn_confetti).set_delay(0.32)
	sfx_tw.tween_callback(func() -> void: Sfx.play("coin")).set_delay(0.36)
	sfx_tw.tween_callback(_play_fanfare).set_delay(0.58)

	var token := turn_token
	await get_tree().create_timer(1.0).timeout
	if token == turn_token and phase == Phase.REVEAL:
		_set_sale_buttons_enabled(true)
		_sale_hint.text = "این لات مال توست؛ چطور بفروشی؟"


func _play_fanfare() -> void:
	var lot: Dictionary = lots[lot_index]
	if not bool(lot["bad"]) and (int(last_result.get("rare_count", 0)) > 0 or _lot_has_rare(lot)):
		Sfx.play("rare")
	elif bool(lot["bad"]):
		Sfx.play("bad", -6.0)
	else:
		Sfx.play("win")


func _lot_has_rare(lot: Dictionary) -> bool:
	for it in lot["items"]:
		if it["rarity"] in ["rare", "legendary"]:
			return true
	return false


## کاغذرنگی‌های تخت که از وسط لات به هوا می‌پرند.
func _spawn_confetti() -> void:
	_clear_children(_confetti_layer)
	var lot: Dictionary = lots[lot_index]
	if bool(lot["bad"]):
		return
	var center := _reveal_art.position + _reveal_art.size * 0.5
	for i in 10:
		var piece := ColorRect.new()
		piece.color = CONFETTI_COLORS[i % CONFETTI_COLORS.size()]
		piece.size = Vector2(rng.randf_range(9, 15), rng.randf_range(9, 15))
		piece.pivot_offset = piece.size * 0.5
		piece.position = center
		piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
		piece.rotation = rng.randf_range(-1.0, 1.0)
		_confetti_layer.add_child(piece)
		var angle := rng.randf_range(-PI * 0.92, -PI * 0.08)
		var distance := rng.randf_range(110, 220)
		var apex := center + Vector2(cos(angle), sin(angle)) * distance
		var landing := apex + Vector2(rng.randf_range(-30, 30), rng.randf_range(160, 240))
		var tw := create_tween()
		tw.tween_property(piece, "position", apex, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(piece, "position", landing, 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(piece, "rotation", rng.randf_range(-5.0, 5.0), 0.70)
		tw.parallel().tween_property(piece, "modulate:a", 0.0, 0.26).set_delay(0.44)
		tw.tween_callback(piece.queue_free)


func _items_phrase(items: Array) -> String:
	var text := "«%s»" % items[0]["name"]
	if items.size() > 1:
		text += " و %s آیتم دیگر" % Fmt.fa_digits(str(items.size() - 1))
	return text


func _make_expert_comment(lot: Dictionary, win: bool) -> String:
	var phrase := _items_phrase(lot["items"])
	var nominal := int(lot["nominal"])
	var real_value := int(lot["real_value"])
	var bad := bool(lot["bad"])
	var label_truthful := bool(lot["label"]["truthful"])
	if not win:
		if bad:
			return "داخلش %s بود، ولی لات آسیب‌دیده/بدل بود؛ ارزش واقعی‌اش %s است، نه %s." % [phrase, Fmt.toman(real_value), Fmt.toman(nominal)]
		return "داخلش %s بود و ارزش واقعی‌اش %s است." % [phrase, Fmt.toman(real_value)]
	if bad:
		return "آخ! داخلش %s بود، ولی لات آسیب‌دیده/بدل بود. ارزش واقعی %s است، نه %s." % [phrase, Fmt.toman(real_value), Fmt.toman(nominal)]
	var base := "داخلش %s بود و سالم است. ارزش واقعی‌اش %s است." % [phrase, Fmt.toman(real_value)]
	if label_truthful:
		return base + " برچسب هم درست بود."
	return base + " برچسبش غلط بود؛ به منبع برچسب شک کن."


# ============================================================ نمایش نتیجه

func _populate_result(lot: Dictionary, win: bool, winner: Variant) -> void:
	var winner_name := "رقیب"
	if winner != null:
		winner_name = str(winner["name"])

	# بخش باز شدن
	_reveal_art.set_lot(lot["container"], 0.55)
	_reveal_item.visible = false
	_clear_children(_confetti_layer)

	# عنوان
	_result_title.text = "بردی!" if win else "%s برد" % winner_name
	_result_title.add_theme_color_override("font_color", GREEN if win else INK)

	# آیتم‌های داخل لات (با انیمیشن ورود پله‌ای)
	_clear_children(_items_row)
	var delay := 0.25
	for it in lot["items"]:
		var card := _make_result_item_card(it)
		card.modulate.a = 0.0
		_items_row.add_child(card)
		var tw := create_tween()
		tw.tween_property(card, "modulate:a", 1.0, 0.22).set_delay(delay).set_trans(Tween.TRANS_SINE)
		delay += 0.08

	# نظر کارشناس و وضعیت واقعی
	_expert_text.text = _make_expert_comment(lot, win)
	var bad := bool(lot["bad"])
	var good_text := "برچسب درست بود" if bool(lot["label"]["truthful"]) else "برچسب غلط بود"
	var note_color := RED if bad else GREEN
	_appraisal_note.text = "ارزش اسمی: %s  •  ارزش واقعی: %s\nوضعیت: %s%s" % [
		Fmt.toman(int(lot["nominal"])), Fmt.toman(int(lot["real_value"])),
		"آسیب‌دیده/بدل" if bad else "سالم", "" if not win else "  •  " + good_text]
	_appraisal_note.add_theme_color_override("font_color", note_color)
	_fill_why(lot, win, winner)

	# ریز حساب و کل
	_clear_children(_breakdown)
	_total_label.text = ""
	_sale_error.text = ""
	_sale_error.visible = false

	if win:
		_sale_box.visible = true
		_sale_hint.visible = true
		_set_sale_buttons_enabled(false)
		_sale_hint.text = "لات دارد باز می‌شود…"
		var real_value := int(lot["real_value"])
		var nominal := int(lot["nominal"])
		var quick := int(round(float(real_value) * GameState.SALE_QUICK))
		var clean_cost := int(round(float(nominal) * GameState.CLEAN_COST_PERCENT / 100.0 / 1000.0)) * 1000
		var clean_payout := int(round(float(real_value) * (GameState.SALE_CLEAN_BAD if bad else GameState.SALE_CLEAN_GOOD)))
		var vitrine := int(round(float(real_value) * GameState.SALE_VITRINE))
		_quick_button.text = "فروش فوری: %s (۸۵٪ ارزش واقعی)" % Fmt.toman(quick)
		_clean_button.text = "تمیزکاری و فروش: خالص %s (هزینه %s)" % [Fmt.toman(clean_payout - clean_cost), Fmt.toman(clean_cost)]
		var repair_cost := int(round(float(nominal) * GameState.REPAIR_COST_PERCENT / 100.0 / 1000.0)) * 1000
		var repair_payout := int(round(float(nominal) * GameState.REPAIR_RECOVER_PERCENT / 100.0 / 1000.0)) * 1000
		if bad:
			_repair_button.text = "بازسازی و فروش: خالص %s (هزینه %s)" % [Fmt.toman(repair_payout - repair_cost), Fmt.toman(repair_cost)]
		else:
			_repair_button.text = "بازسازی لازم نیست (لات سالم است)"
		var matched := GameState.order_for_lot_index(lot, -1)
		_customer_order_index = int(matched.get("index", -1))
		if matched.is_empty():
			_customer_button.text = "فروش به مشتری: این لات با سفارش‌ها جور نیست"
		else:
			var cust_pay := int(round(float(real_value) * GameState.SALE_CUSTOMER))
			_customer_button.text = "فروش به مشتری (%s): %s + پاداش %s" % [
				str(matched["customer"]), Fmt.toman(cust_pay), Fmt.toman(int(matched["bonus"]))]
		var danger_max := int(round(float(real_value) * GameState.DANGER_SUCCESS))
		var danger_fail := int(round(float(real_value) * GameState.DANGER_FAIL))
		_danger_button.text = "معاملهٔ خطرناک: %s نقد — ۳۵٪ احتمال برگشت جنس (آن وقت %s)" % [Fmt.toman(danger_max), Fmt.toman(danger_fail)]
		if GameState.vitrine_full():
			_vitrine_button.text = "ویترین پر است (%s قلم) — نقد بفروش" % Fmt.fa_digits(str(GameState.VITRINE_SLOTS))
		else:
			_vitrine_button.text = "ویترین: %s در شروع دور بعد (%s از %s جا)" % [Fmt.toman(vitrine), Fmt.fa_digits(str(GameState.vitrine.size())), Fmt.fa_digits(str(GameState.VITRINE_SLOTS))]
		_next_button.visible = false
		_next_button.disabled = true
		_return_title_reveal()
	else:
		_sale_box.visible = false
		_sale_hint.visible = false
		_next_button.visible = true
		_next_button.text = "یکی دیگه"
		_next_button.disabled = false

		_add_line(_breakdown, "برندهٔ لات", winner_name, INK)
		if license_paid > 0:
			_add_line(_breakdown, "ورودی حراج (سوخت)", Fmt.toman(license_paid), RED)
		else:
			_add_line(_breakdown, "ورودی حراج", "پرداخت نشد (قیمت ندادی)", MUTED)
		_next_button.text = "خلاصهٔ دور" if lot_index + 1 >= lots.size() else "لات بعدی"
		var loss_amount := absi(int(last_result.get("profit", 0)))
		if loss_amount == 0:
			_total_label.text = "ضرری نکردی"
			_total_label.add_theme_color_override("font_color", MUTED)
			_total_label.theme_type_variation = &"Money"
		else:
			_total_label.text = "ضرر: %s" % Fmt.toman(loss_amount)
			_total_label.add_theme_color_override("font_color", RED)
			_total_label.theme_type_variation = &"Danger"

		var near: Dictionary = last_result.get("near_loss", {"is_near": false})
		if bool(near.get("is_near", false)):
			_sale_hint.visible = true
			_sale_hint.text = "فقط %s تومان کم آورده بودی! پس‌انداز بیشتر یا بی‌خیال شدنِ زودتر، ضرر را کم می‌کند." % Fmt.money(int(near["shortfall"]))
	ScrollFix.apply(_result_scroll)


## کادر «چرا؟»: بعد از باخت یا خرید لات خراب، سرنخ‌ها را روشن توضیح می‌دهد.
func _fill_why(lot: Dictionary, win: bool, winner: Variant) -> void:
	_clear_children(_why_list)
	_why_box.visible = false
	var bad := bool(lot["bad"])
	var entries: Array = []  # [متن، رنگ]
	if not win:
		var winner_name := str(winner["name"]) if winner != null else "رقیب"
		var persona := str(winner.get("persona", "")) if winner != null else ""
		if bad:
			entries.append(["خوش‌شانس بودی که نبردی: این لات خراب بود و ارزش واقعی‌اش فقط %s است (اسمی %s)." % [
				Fmt.toman(int(lot["real_value"])), Fmt.toman(int(lot["nominal"]))], GREEN])
		if player_bid_count == 0:
			entries.append(["بی‌خیال شدی و هیچ هزینه‌ای ندادی. %s این لات را با %s برد." % [winner_name, Fmt.toman(current_price)], INK])
		else:
			entries.append(["قیمت نهایی %s بود؛ تو تا %s پیش رفتی و بعد کشیدی کنار." % [
				Fmt.toman(current_price), Fmt.toman(player_last_bid)], INK])
		if winner != null:
			var cap := int(winner.get("cap", 0))
			var nominal := maxi(1, int(lot["nominal"]))
			var cap_pct := int(round(100.0 * float(cap) / float(nominal)))
			var bluffed := int(winner.get("bluffed", 0))
			match persona:
				"trick":
					if bluffed > 0:
						entries.append(["%s کلک‌زن است: %s بار الکی قیمت را بالا برد. سقف واقعی‌اش این لات %s (حدود %s٪ اسمی) بود؛ یک پله دیگر ادامه می‌دادی کنار می‌کشید." % [
							winner_name, Fmt.fa_digits(str(bluffed)), Fmt.toman(cap), Fmt.fa_digits(str(cap_pct))], GOLD_TEXT])
					else:
						entries.append(["%s کلک‌زن است؛ این لات تا %s (حدود %s٪ اسمی) می‌رفت و بلوفی هم نزد." % [
							winner_name, Fmt.toman(cap), Fmt.fa_digits(str(cap_pct))], GOLD_TEXT])
				"hasty":
					entries.append(["%s عجول است و این لات تا %s (حدود %s٪ اسمی) می‌رفت؛ زود بالا می‌برد ولی کم‌طاقت است." % [
						winner_name, Fmt.toman(cap), Fmt.fa_digits(str(cap_pct))], GOLD_TEXT])
				"collector":
					entries.append(["%s عتیقه‌شناس است؛ روی عتیقه‌ها تا %s (حدود %s٪ اسمی) می‌رود. جنگ قیمت با او گران تمام می‌شود." % [
						winner_name, Fmt.toman(cap), Fmt.fa_digits(str(cap_pct))], GOLD_TEXT])
				"calc":
					entries.append(["%s حسابگر است و این لات تا %s (حدود %s٪ اسمی) می‌رفت؛ بیشتر از این نمی‌داد." % [
						winner_name, Fmt.toman(cap), Fmt.fa_digits(str(cap_pct))], GOLD_TEXT])
				"moody":
					entries.append(["%s دمدمی است: این لات حالش خوب بود و تا %s (حدود %s٪ اسمی) رفت. لات بعدی را ممکن است ارزان ول کند." % [
						winner_name, Fmt.toman(cap), Fmt.fa_digits(str(cap_pct))], GOLD_TEXT])
	elif win and bad:
		var risk := float(lot["look"]["risk"]) + float(chapter.get("bad_bonus", 0.0))
		var risk_pct := Fmt.fa_digits(str(int(round(risk * 100.0))))
		var look: Dictionary = lot["look"]
		var label: Dictionary = lot["label"]
		entries.append(["ظاهر لات «%s» بود؛ شانس خرابی یا بدل بودنش %s٪ بود. این بار بدشانسی آوردی." % [str(look["title"]), risk_pct], INK])
		if bool(label["truthful"]):
			entries.append(["برچسب %s راست بود، ولی برچسب فقط موضوع لات را می‌گوید، نه سالم بودنش." % str(label["source_title"]), INK])
		else:
			entries.append(["برچسب %s غلط بود (اعتبار %s): گفت «%s»، ولی لات از تم «%s» است." % [
				str(label["source_title"]), str(label["trust_title"]), str(label["theme"]), str(lot["items"][0]["theme"])], RED])
		var ev_payout := (1.0 - risk) * GameState.SALE_VITRINE + risk * 0.36 * GameState.SALE_VITRINE
		var fair_cap := int(round(float(lot["nominal"]) * clampf(ev_payout - 0.26, 0.30, 0.90) / 1000.0)) * 1000
		entries.append(["با این ظاهر، سقف منطقی حدود %s بود؛ ولی تو %s دادی." % [Fmt.toman(fair_cap), Fmt.toman(current_price)], MUTED])
		if not xray_shown and not lens_shown:
			entries.append(["می‌توانستی سالم بودنش را با ذره‌بین (%s تومان) یا اشعهٔ ایکس (%s تومان) ببینی." % [
				Fmt.money(GameState.product_price("lens")), Fmt.money(GameState.product_price("xray"))], GOLD_TEXT])
	if entries.is_empty():
		return
	_why_box.visible = true
	var head := _make_label("چرا؟", &"Caption")
	head.add_theme_color_override("font_color", Color("#A9691A"))
	_why_list.add_child(head)
	for entry in entries:
		var line := _make_label(str(entry[0]), &"BodyMedium")
		line.add_theme_font_size_override("font_size", 17)
		line.add_theme_color_override("font_color", entry[1])
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_why_list.add_child(line)


func _return_title_reveal() -> void:
	# در حالت برد، ریز حساب بعد از انتخاب شیوهٔ فروش پر می‌شود.
	_clear_children(_breakdown)


func _set_sale_buttons_enabled(enabled: bool) -> void:
	_quick_button.disabled = not enabled
	_danger_button.disabled = not enabled
	_vitrine_button.disabled = not enabled or GameState.vitrine_full()
	_customer_button.disabled = not enabled or _customer_order_index < 0
	var can_clean := enabled
	var can_repair := enabled
	if enabled:
		var lot: Dictionary = lots[lot_index]
		var left_after_buy := GameState.coins - current_price - _commission_for(current_price)
		var clean_cost := int(round(float(lot["nominal"]) * GameState.CLEAN_COST_PERCENT / 100.0 / 1000.0)) * 1000
		if left_after_buy < clean_cost:
			can_clean = false
		if not bool(lot["bad"]):
			can_repair = false
		else:
			var repair_cost := int(round(float(lot["nominal"]) * GameState.REPAIR_COST_PERCENT / 100.0 / 1000.0)) * 1000
			if left_after_buy < repair_cost:
				can_repair = false
	_clean_button.disabled = not can_clean
	_repair_button.disabled = not can_repair


func _on_sale_pressed(option: String) -> void:
	if phase != Phase.REVEAL:
		return
	var lot: Dictionary = lots[lot_index]
	var order_index := _customer_order_index if option == "customer" else -1
	var result := GameState.apply_sale(option, lot, current_price, license_paid, chapter_id, -1.0, order_index)
	if not bool(result["ok"]):
		_sale_error.text = str(result.get("error", "این گزینه الان ممکن نیست."))
		_sale_error.visible = true
		Sfx.play("pass")
		return
	Sfx.vibrate(25)
	var net := int(result["net"])
	last_result.merge(result, true)
	last_result["win"] = true
	last_result["profit"] = net
	round_profit += net
	if option == "vitrine":
		sold_pending += int(result["payout"])
	if option == "customer":
		_customer_order_index = -1
	phase = Phase.RESULT
	_sale_box.visible = false
	_sale_hint.visible = false
	_sale_error.visible = false
	if option == "danger" and bool(result.get("danger_returned", false)):
		Sfx.play("bad", 0.0)
	_build_win_breakdown(lot, result)
	_next_button.visible = true
	_next_button.disabled = false
	_next_button.text = "لات بعدی" if lot_index + 1 < lots.size() else "خلاصهٔ دور"
	_coins_label.text = Fmt.toman(GameState.coins)
	if not (option == "danger" and bool(result.get("danger_returned", false))):
		_popular_coin_feedback(net)
	if bool(result.get("leveled", false)) or bool(last_result.get("leveled", false)):
		get_tree().create_timer(0.30).timeout.connect(func() -> void: Sfx.play("levelup"))


func _popular_coin_feedback(net: int) -> void:
	if net > 0:
		Sfx.play("coin")
	elif net < 0:
		Sfx.play("lose", -4.0)
	if net > 0:
		var tw := create_tween()
		_coins_label.pivot_offset = _coins_label.size * 0.5
		tw.tween_property(_coins_label, "scale", Vector2(1.15, 1.15), 0.10).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_coins_label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_SINE)


func _build_win_breakdown(lot: Dictionary, result: Dictionary) -> void:
	_clear_children(_breakdown)
	var option := str(result["option"])
	match option:
		"quick":
			_add_line(_breakdown, "فروش فوری (۸۵٪)", Fmt.toman(int(result["payout"])), GREEN)
		"clean":
			_add_line(_breakdown, "تمیزکاری و فروش", Fmt.toman(int(result["payout"])), GREEN)
			_add_line(_breakdown, "هزینهٔ تمیزکاری", "− " + Fmt.toman(int(result["clean_cost"])), RED)
		"repair":
			_add_line(_breakdown, "بازسازی و فروش", Fmt.toman(int(result["payout"])), GREEN)
			_add_line(_breakdown, "هزینهٔ بازسازی", "− " + Fmt.toman(int(result["repair_cost"])), RED)
		"customer":
			_add_line(_breakdown, "فروش به مشتری (۱۴۵٪)", Fmt.toman(int(result["payout"])), GREEN)
			if int(result.get("order_bonus", 0)) > 0:
				_add_line(_breakdown, "پاداش سفارش «%s»" % str(result.get("order_customer", "")), Fmt.toman(int(result["order_bonus"])), GOLD_TEXT)
		"danger":
			if bool(result.get("danger_returned", false)):
				_add_line(_breakdown, "معاملهٔ خطرناک — جنس برگشت (۳۵٪)", Fmt.toman(int(result["payout"])), RED)
			else:
				_add_line(_breakdown, "معاملهٔ خطرناک — موفق (۱۳۵٪)", Fmt.toman(int(result["payout"])), GREEN)
		"vitrine":
			_add_line(_breakdown, "ویترین (پرداخت در شروع دور بعد)", Fmt.toman(int(result["payout"])), GOLD_TEXT)
			_add_line(_breakdown, "فروش فوری امروز", "۰", MUTED)
	_add_line(_breakdown, "خرید لات", "− " + Fmt.toman(current_price), INK)
	if int(result.get("commission", 0)) > 0:
		_add_line(_breakdown, "کارمزد حراج (%s٪)" % Fmt.fa_digits(str(GameState.COMMISSION_PERCENT)), "− " + Fmt.toman(int(result["commission"])), RED)
	if license_paid > 0:
		_add_line(_breakdown, "ورودی حراج", "برگشت", MUTED)
	if int(result.get("debt_paid", 0)) > 0:
		_add_line(_breakdown, "قسط وام نجات", "− " + Fmt.toman(int(result["debt_paid"])), RED)
	var piggy_added := int(result.get("piggy_added", 0))
	if piggy_added > 0:
		_add_line(_breakdown, "پس‌انداز قلک (%s٪)" % Fmt.fa_digits(str(GameState.PIGGY_PERCENT)), Fmt.toman(piggy_added), GOLD_TEXT)
	var net := int(result["net"])
	if net > 0:
		_total_label.text = "سود: %s" % Fmt.toman(net)
		_total_label.add_theme_color_override("font_color", GREEN)
		_total_label.theme_type_variation = &"Success"
	elif net < 0:
		_total_label.text = "ضرر: %s" % Fmt.toman(absi(net))
		_total_label.add_theme_color_override("font_color", RED)
		_total_label.theme_type_variation = &"Danger"
	else:
		_total_label.text = "سر به سر"
		_total_label.add_theme_color_override("font_color", MUTED)
		_total_label.theme_type_variation = &"Money"
	if option == "vitrine":
		var small := _make_label("این مبلغ در شروع دور بعد به حسابت واریز می‌شود.", &"Small")
		small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_breakdown.add_child(small)
	elif option == "customer":
		var small_c := _make_label("سفارش «%s» تحویل داده شد و یک سفارش تازه جایش آمد." % str(result.get("order_theme", "")), &"Small")
		small_c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_breakdown.add_child(small_c)
	elif option == "repair":
		var small_r := _make_label("لات خراب بازسازی شد و به قیمت سالم فروخته شد.", &"Small")
		small_r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_breakdown.add_child(small_r)
	elif option == "danger":
		var small_d := _make_label("جنس را تا آخرین لحظه نگه می‌داری؛ اگر دلال برگرداندش فقط ۳۵٪ می‌گیری و اگر بپسندد ۱۳۵٪. این بار %s." % ("برگرداند" if bool(result.get("danger_returned", false)) else "پسندید و نبرد"), &"Small")
		if bool(result.get("danger_returned", false)):
			small_d.add_theme_color_override("font_color", RED)
		small_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_breakdown.add_child(small_d)
	var xp_total := int(last_result.get("xp_interim", 0)) + int(result.get("xp", 0)) + int(result.get("order_xp", 0))
	if xp_total > 0:
		_add_line(_breakdown, "تجربه", "+%s" % Fmt.fa_digits(str(xp_total)), TEAL)
	var leveled := bool(last_result.get("leveled", false)) or bool(result.get("leveled", false))
	if leveled:
		_add_line(_breakdown, "مرحلهٔ جدید", "%s  (+۱ بلیط)" % Fmt.fa_digits(str(GameState.level)), GOLD_TEXT)
	var unlocked: Array = result.get("new_achievements", [])
	for ach_id in unlocked:
		for def in GameState.ACHIEVEMENTS:
			if def["id"] == ach_id:
				_add_line(_breakdown, "دستاورد: %s" % def["title"], GameState.achievement_reward_text(def), GOLD_TEXT)
				break


func _on_next_pressed() -> void:
	if phase != Phase.REVEAL and phase != Phase.RESULT:
		return
	Sfx.play("click")
	if lot_index + 1 < lots.size():
		turn_token += 1
		_start_lot(lot_index + 1)
	else:
		_show_summary()


# ============================================================ خلاصهٔ دور

func _show_summary() -> void:
	phase = Phase.SUMMARY
	turn_token += 1
	GameState.finish_round()
	_round_active = false
	_result_overlay.visible = false
	_summary_overlay.visible = true
	_clear_children(_summary_lines)

	_add_line(_summary_lines, "لات‌های این دور", "%s برد  •  %s باخت" % [
		Fmt.fa_digits(str(round_wins)), Fmt.fa_digits(str(round_losses))])
	_add_line(_summary_lines, "فصل", "%s (فصل %s)" % [chapter["title"], Fmt.fa_digits(str(chapter_id))])

	if round_profit > 0:
		_summary_total.text = "سود این دور: %s" % Fmt.toman(round_profit)
		_summary_total.theme_type_variation = &"Success"
	elif round_profit < 0:
		_summary_total.text = "ضرر این دور: %s" % Fmt.toman(absi(round_profit))
		_summary_total.theme_type_variation = &"Danger"
	else:
		_summary_total.text = "سر به سر"
		_summary_total.theme_type_variation = &"Money"

	# هدف‌های فصل
	for goal in GameState.chapter_goals(chapter_id):
		_add_line(_summary_lines, "• %s%s" % [goal["title"], " — انجام شد" if bool(goal["done"]) else ""],
			"%s از %s" % [Fmt.fa_digits(str(int(goal["progress"]))), Fmt.fa_digits(str(int(goal["target"])))],
			GREEN if bool(goal["done"]) else INK)
	if GameState.chapter_claimable(chapter_id):
		_add_line(_summary_lines, "جایزهٔ فصل آماده است!", "از بخش فصل‌ها بگیر", GOLD_TEXT)

	# مرحله و تجربه
	var lp := GameState.level_progress()
	_add_line(_summary_lines, "مرحله", "%s — تجربه %s از %s" % [
		Fmt.fa_digits(str(int(lp["level"]))), Fmt.fa_digits(str(int(lp["current"]))), Fmt.fa_digits(str(int(lp["need"])))])

	# رقیب همیشگی
	var status_text := "هم‌قدم شده‌اید"
	match GameState.rivalry_status():
		1: status_text = "از او جلوتری"
		-1: status_text = "از تو جلوتر است"
	_add_line(_summary_lines, "رقیب همیشگی", "%s — مرحلهٔ %s (%s)" % [
		Rivals.TRICKSTER_NAME, Fmt.fa_digits(str(GameState.trickster_level())), status_text])
	# رفتار رقبا در همین دور (خوانا برای دور بعد)
	var rival_lines: Array[String] = []
	for persona in ["calc", "hasty", "trick", "collector", "moody"]:
		var rival_text := GameState.rival_last_round_text(persona)
		if rival_text != "":
			rival_lines.append("%s: %s" % [Rivals.PERSONAS[persona]["name"], rival_text])
	if not rival_lines.is_empty():
		var rv_head := _make_label("رقبای این دور (جزئیات در «رقبا» از منو)", &"Caption")
		rv_head.add_theme_color_override("font_color", GOLD_TEXT)
		_summary_lines.add_child(rv_head)
		for rv_text in rival_lines:
			var rv_label := _make_label(rv_text, &"Small")
			rv_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_summary_lines.add_child(rv_label)
	if sold_pending > 0:
		_add_line(_summary_lines, "ویترین (دور بعد)", Fmt.toman(sold_pending), GOLD_TEXT)
	if GameState.debt > 0:
		_add_line(_summary_lines, "قرض وام نجات", Fmt.toman(GameState.debt), RED)
	if GameState.piggy > 0:
		_add_line(_summary_lines, "پس‌انداز قلک", Fmt.toman(GameState.piggy), GOLD_TEXT)

	var can_play := GameState.tickets > 0 and GameState.coins >= GameState.MIN_COINS_TO_PLAY
	_summary_can_start = can_play
	_summary_shop_button.visible = true
	if can_play:
		_summary_next_button.text = "دور بعد"
		_summary_next_button.theme_type_variation = &"PrimaryButton"
		_summary_next_button.disabled = false
		_summary_note.text = "دور بعد یک بلیط کم می‌شود و پول ویترین هم واریز می‌شود."
	else:
		_summary_next_button.text = "بازگشت به منو"
		_summary_next_button.theme_type_variation = &"PrimaryButton"
		_summary_next_button.disabled = false
		if GameState.coins < GameState.MIN_COINS_TO_PLAY:
			_summary_note.text = "ورشکست شدی! برو منو و وام نجات بگیر."
		else:
			_summary_note.text = "بلیطت تمام شد. از فروشگاه بلیط بخر یا صبر کن تا بلیط بعدی بیاید."
		_summary_shop_button.visible = true
	ScrollFix.apply(_summary_scroll)


func _on_summary_next_pressed() -> void:
	Sfx.play("click")
	if _summary_can_start:
		if GameState.begin_round():
			_round_active = true
			_begin_new_round()
			return
		_show_summary()
	else:
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_summary_shop_pressed() -> void:
	Sfx.play("click")
	if _round_active:
		GameState.cancel_round()
		_round_active = false
	get_tree().change_scene_to_file("res://scenes/shop.tscn")


func _on_summary_menu_pressed() -> void:
	Sfx.play("click")
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


# ============================================================ خروج از دور

func _on_exit_pressed() -> void:
	Sfx.play("click")
	if phase == Phase.SUMMARY:
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
		return
	var message := "از دور برمی‌گردی بیرون؟ لات‌های بعدی را از دست می‌دهی، ولی بلیط این دور برمی‌گردد. ورودی لات فعلی هم برنمی‌گردد."
	if phase == Phase.REVEAL:
		message = "از دور برمی‌گردی بیرون؟ لات فعلی با فروش فوری (۸۵٪) حساب می‌شود؛ لات‌های بعدی را از دست می‌دهی و بلیط این دور برمی‌گردد."
	_show_confirm(message)


func _show_confirm(message: String) -> void:
	_close_confirm()
	_confirm_overlay = Control.new()
	add_child(_confirm_overlay)
	_confirm_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_overlay.z_index = 20

	var dim := ColorRect.new()
	dim.color = Color(0.17, 0.16, 0.15, 0.45)
	_confirm_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	_confirm_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	card.custom_minimum_size = Vector2(580, 0)
	center.add_child(card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)
	var label := _make_label(message, &"Body", HORIZONTAL_ALIGNMENT_CENTER)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	var yes := _make_button("بله، برو بیرون", &"AccentButton", Vector2(240, 62))
	yes.pressed.connect(_on_confirm_yes)
	row.add_child(yes)
	var no := _make_button("نه، ادامه می‌دهم", &"GhostButton", Vector2(220, 62))
	no.pressed.connect(_close_confirm)
	row.add_child(no)


## اگر بازیکن بعد از برد و قبل از انتخاب فروش از دور خارج شود، لات فعلی بی‌صدا با فروش فوری
## تسویه می‌شود تا برد و پولش هدر نرود و راهی برای جمع کردن برد بدون پرداخت قیمت نباشد.
func _settle_pending_sale() -> void:
	if phase != Phase.REVEAL:
		return
	var lot: Dictionary = lots[lot_index]
	var result := GameState.apply_sale("quick", lot, current_price, license_paid, chapter_id)
	if bool(result.get("ok", false)):
		var net := int(result["net"])
		last_result.merge(result, true)
		last_result["win"] = true
		last_result["profit"] = net
		round_profit += net
	phase = Phase.RESULT


func _on_confirm_yes() -> void:
	Sfx.play("click")
	_close_confirm()
	turn_token += 1
	_settle_pending_sale()
	if _round_active:
		GameState.cancel_round()
		_round_active = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _close_confirm() -> void:
	if is_instance_valid(_confirm_overlay):
		remove_child(_confirm_overlay)
		_confirm_overlay.queue_free()
	_confirm_overlay = null


## دکمهٔ بازگشت گوشی: پوشش تأیید را می‌بندد، در خلاصه به منو می‌رود و در بقیهٔ حالت‌ها
## همان پرسش خروج را نشان می‌دهد (بلیط برمی‌گردد و پیشرفت لات‌های این دور تمام می‌شود).
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if is_instance_valid(_confirm_overlay) and _confirm_overlay != null:
		_close_confirm()
		return
	if phase == Phase.SUMMARY:
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
		return
	_on_exit_pressed()


# ============================================================ ساخت پوشش‌ها (کد)

func _build_result_overlay() -> void:
	_result_overlay = _make_overlay(5)
	var bg := ColorRect.new()
	bg.color = BG_COLOR
	_result_overlay.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# نتیجه در یک اسکرول است تا روی گوشی‌های کوچک هیچ دکمه یا متنی بیرون نماند.
	var scroll := ScrollContainer.new()
	_result_scroll = scroll
	_result_overlay.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	var margin := MarginContainer.new()
	scroll.add_child(margin)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 12)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SafeArea.apply(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.alignment = BoxContainer.ALIGNMENT_BEGIN
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)

	# --- صحنهٔ باز شدن ---
	_reveal_area = Control.new()
	_reveal_area.custom_minimum_size = Vector2(0, 250)
	_reveal_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reveal_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_reveal_area)

	_reveal_art = LotArt.new()
	_reveal_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reveal_area.add_child(_reveal_art)
	_place_center(_reveal_art, Vector2(215, 215), Vector2(0, 22))

	_reveal_item = ItemArt.new()
	_reveal_item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reveal_item.size = Vector2(140, 140)
	_reveal_item.pivot_offset = Vector2(70, 70)
	_reveal_item.z_index = 1
	_reveal_item.visible = false
	_reveal_area.add_child(_reveal_item)
	_place_center(_reveal_item, Vector2(140, 140), Vector2(0, -62))

	_confetti_layer = Control.new()
	_confetti_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confetti_layer.z_index = 2
	_reveal_area.add_child(_confetti_layer)
	_confetti_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# --- کارت نتیجه ---
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	column.add_child(card)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 7)
	card.add_child(body)

	_result_title = _make_label("", &"Title", HORIZONTAL_ALIGNMENT_CENTER)
	body.add_child(_result_title)

	_items_row = HBoxContainer.new()
	_items_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_items_row.add_theme_constant_override("separation", 8)
	body.add_child(_items_row)

	var expert_box := PanelContainer.new()
	expert_box.add_theme_stylebox_override("panel", _flat_style(SOFT_BG, 16, 14, 9))
	body.add_child(expert_box)
	var expert_layout := VBoxContainer.new()
	expert_layout.add_theme_constant_override("separation", 2)
	expert_box.add_child(expert_layout)
	expert_layout.add_child(_make_label("نظر کارشناس", &"Caption"))
	_expert_text = _make_label("", &"Body")
	_expert_text.add_theme_font_size_override("font_size", 18)
	_expert_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	expert_layout.add_child(_expert_text)
	_appraisal_note = _make_label("", &"Caption")
	_appraisal_note.add_theme_font_size_override("font_size", 16)
	_appraisal_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	expert_layout.add_child(_appraisal_note)

	# کادر «چرا؟»: بعد از باخت یا خرید لات خراب توضیح می‌دهد کدام سرنخ چه می‌گفت.
	_why_box = PanelContainer.new()
	_why_box.add_theme_stylebox_override("panel", _flat_style(Color("#FFF6E6"), 16, 14, 9))
	_why_box.visible = false
	body.add_child(_why_box)
	_why_list = VBoxContainer.new()
	_why_list.add_theme_constant_override("separation", 3)
	_why_box.add_child(_why_list)

	_breakdown = VBoxContainer.new()
	_breakdown.add_theme_constant_override("separation", 2)
	body.add_child(_breakdown)

	_total_label = _make_label("", &"Money", HORIZONTAL_ALIGNMENT_CENTER)
	body.add_child(_total_label)

	# انتخاب شیوهٔ فروش (بعد از برد)
	_sale_hint = _make_label("", &"Caption", HORIZONTAL_ALIGNMENT_CENTER)
	_sale_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_sale_hint)

	_sale_box = VBoxContainer.new()
	_sale_box.add_theme_constant_override("separation", 6)
	body.add_child(_sale_box)
	_quick_button = _make_button("فروش فوری", &"AccentButton", Vector2(0, 62))
	_quick_button.pressed.connect(_on_sale_pressed.bind("quick"))
	_sale_box.add_child(_quick_button)
	_clean_button = _make_button("تمیزکاری و فروش", &"SmallButton", Vector2(0, 62))
	_clean_button.add_theme_font_size_override("font_size", 19)
	_clean_button.pressed.connect(_on_sale_pressed.bind("clean"))
	_sale_box.add_child(_clean_button)
	_repair_button = _make_button("بازسازی و فروش", &"SmallButton", Vector2(0, 62))
	_repair_button.add_theme_font_size_override("font_size", 19)
	_repair_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_repair_button.pressed.connect(_on_sale_pressed.bind("repair"))
	_sale_box.add_child(_repair_button)
	_customer_button = _make_button("فروش به مشتری", &"AccentButton", Vector2(0, 64))
	_customer_button.add_theme_font_size_override("font_size", 19)
	_customer_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_customer_button.pressed.connect(_on_sale_pressed.bind("customer"))
	_sale_box.add_child(_customer_button)
	_danger_button = _make_button("معاملهٔ خطرناک", &"SmallButton", Vector2(0, 66))
	_danger_button.add_theme_font_size_override("font_size", 18)
	_danger_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var danger_style := _flat_style(Color("#FFF6E6"), 12, 12, 8)
	danger_style.border_color = Color("#E39B2D")
	danger_style.set_border_width_all(2)
	_danger_button.add_theme_stylebox_override("normal", danger_style)
	var danger_hover := _flat_style(Color("#FDEBCB"), 12, 12, 8)
	danger_hover.border_color = Color("#E39B2D")
	danger_hover.set_border_width_all(2)
	_danger_button.add_theme_stylebox_override("hover", danger_hover)
	var danger_pressed := _flat_style(Color("#F6DFB4"), 12, 12, 8)
	danger_pressed.border_color = Color("#E39B2D")
	danger_pressed.set_border_width_all(2)
	_danger_button.add_theme_stylebox_override("pressed", danger_pressed)
	_danger_button.add_theme_color_override("font_color", Color("#6B4A12"))
	_danger_button.add_theme_color_override("font_hover_color", Color("#6B4A12"))
	_danger_button.add_theme_color_override("font_pressed_color", Color("#6B4A12"))
	_danger_button.add_theme_color_override("font_disabled_color", Color("#B9A98F"))
	_danger_button.pressed.connect(_on_sale_pressed.bind("danger"))
	_sale_box.add_child(_danger_button)
	_vitrine_button = _make_button("ویترین", &"SmallButton", Vector2(0, 62))
	_vitrine_button.add_theme_font_size_override("font_size", 19)
	_vitrine_button.add_theme_color_override("font_color", Color("#6B4A12"))
	var vitrine_style := _flat_style(Color("#FBF1DF"), 12, 14, 8)
	vitrine_style.border_color = Color("#EBD3A6")
	vitrine_style.set_border_width_all(2)
	_vitrine_button.add_theme_stylebox_override("normal", vitrine_style)
	_vitrine_button.pressed.connect(_on_sale_pressed.bind("vitrine"))
	_sale_box.add_child(_vitrine_button)
	var sale_tip := _make_label("هر لات را فقط یک بار می‌فروشی. ویترین پول بیشتری می‌دهد ولی یک دور دیرتر و فقط ۲ جا دارد. بازسازی فقط برای لات خراب است. فروش به مشتری فقط وقتی است که لات با سفارش جور باشد.", &"Tiny", HORIZONTAL_ALIGNMENT_CENTER)
	sale_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sale_box.add_child(sale_tip)

	_sale_error = _make_label("", &"Small", HORIZONTAL_ALIGNMENT_CENTER)
	_sale_error.add_theme_color_override("font_color", RED)
	_sale_error.visible = false
	body.add_child(_sale_error)

	_next_button = _make_button("لات بعدی", &"PrimaryButton", Vector2(0, 62))
	_next_button.pressed.connect(_on_next_pressed)
	body.add_child(_next_button)
	ScrollFix.apply(scroll)


func _build_summary_overlay() -> void:
	_summary_overlay = _make_overlay(6)
	var bg := ColorRect.new()
	bg.color = BG_COLOR
	_summary_overlay.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var scroll := ScrollContainer.new()
	_summary_scroll = scroll
	_summary_overlay.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SafeArea.apply(margin)
	scroll.add_child(margin)

	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)

	box.add_child(_make_label("دور تمام شد", &"Title", HORIZONTAL_ALIGNMENT_CENTER))
	_summary_lines = VBoxContainer.new()
	_summary_lines.add_theme_constant_override("separation", 5)
	box.add_child(_summary_lines)
	_summary_total = _make_label("", &"Success", HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(_summary_total)
	_summary_note = _make_label("", &"Small", HORIZONTAL_ALIGNMENT_CENTER)
	_summary_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_summary_note)

	_summary_next_button = _make_button("دور بعد", &"PrimaryButton", Vector2(0, 64))
	_summary_next_button.pressed.connect(_on_summary_next_pressed)
	box.add_child(_summary_next_button)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	_summary_shop_button = _make_button("فروشگاه", &"AccentButton", Vector2(0, 62))
	_summary_shop_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary_shop_button.pressed.connect(_on_summary_shop_pressed)
	row.add_child(_summary_shop_button)
	var menu_button := _make_button("منوی اصلی", &"GhostButton", Vector2(0, 62))
	menu_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_button.pressed.connect(_on_summary_menu_pressed)
	row.add_child(menu_button)
	ScrollFix.apply(scroll)


# ============================================================ کمک‌کننده‌های رابط

func _make_overlay(z: int) -> Control:
	var overlay := Control.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = z
	overlay.visible = false
	return overlay


func _place_center(node: Control, node_size: Vector2, offset_from_center: Vector2) -> void:
	node.anchor_left = 0.5
	node.anchor_top = 0.5
	node.anchor_right = 0.5
	node.anchor_bottom = 0.5
	node.offset_left = -node_size.x * 0.5 + offset_from_center.x
	node.offset_top = -node_size.y * 0.5 + offset_from_center.y
	node.offset_right = node_size.x * 0.5 + offset_from_center.x
	node.offset_bottom = node_size.y * 0.5 + offset_from_center.y
	node.grow_horizontal = Control.GROW_DIRECTION_BOTH
	node.grow_vertical = Control.GROW_DIRECTION_BOTH


func _clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _make_label(text: String, variation: StringName = &"Body", align: int = -1) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	if align >= 0:
		label.horizontal_alignment = align
	return label


func _make_button(text: String, variation: StringName, min_size: Vector2 = Vector2(0, 62)) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.custom_minimum_size = min_size
	return button


func _flat_style(bg: Color, radius: int, pad_h: int, pad_v: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.set_corner_radius_all(radius)
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	return box


func _make_result_item_card(item: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _flat_style(SOFT_BG, 14, 7, 7))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	card.add_child(line)

	var art := ItemArt.new()
	art.custom_minimum_size = Vector2(56, 56)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	art.setup(item, true)
	line.add_child(art)

	var info := VBoxContainer.new()
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 0)
	line.add_child(info)

	var name_label := _make_label(str(item["name"]), &"BodyMedium", HORIZONTAL_ALIGNMENT_LEFT)
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.custom_minimum_size = Vector2(104, 0)
	info.add_child(name_label)

	var value_label := _make_label(Fmt.toman(int(item["value"])), &"Caption", HORIZONTAL_ALIGNMENT_LEFT)
	value_label.add_theme_color_override("font_color", INK)
	value_label.add_theme_font_size_override("font_size", 16)
	info.add_child(value_label)

	var rarity_label := _make_label(Fmt.rarity_label(str(item["rarity"])), &"Tiny", HORIZONTAL_ALIGNMENT_LEFT)
	rarity_label.add_theme_color_override("font_color", Fmt.rarity_color(str(item["rarity"])))
	info.add_child(rarity_label)
	return card


func _add_line(parent: VBoxContainer, caption: String, value: String, value_color: Color = INK) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	parent.add_child(line)
	var key := _make_label(caption, &"Muted")
	key.add_theme_font_size_override("font_size", 18)
	key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	key.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_child(key)
	var val := _make_label(value, &"BodyMedium", HORIZONTAL_ALIGNMENT_RIGHT)
	val.add_theme_font_size_override("font_size", 18)
	val.add_theme_color_override("font_color", value_color)
	line.add_child(val)
