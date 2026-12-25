class_name Chapters
extends RefCounted
## فصل‌های بازی «حراج»: هر فصل نوع لات‌ها، سختی رقبا، آیتم‌ها، هدف‌ها و جایزهٔ خودش را دارد.
## بازیکن با بالا رفتن مرحله و تمام کردن فصل قبلی، فصل بعد را باز می‌کند.

const LIST := [
	{
		"id": 1, "title": "بازار محله", "subtitle": "اول از همه یاد بگیر چطور قیمت بدهی و ببری. ریسک هنوز کم است.",
		"unlock_level": 1, "prev": 0, "color": Color("#147D74"),
		"containers": {"suitcase": 0.58, "warehouse": 0.30, "antique_box": 0.12, "safe_box": 0.0},
		"max_value": 200000,
		"rarity": {"common": 52.0, "special": 32.0, "rare": 12.0, "legendary": 4.0},
		"lots_min": 5, "lots_max": 6, "max_rivals": 2, "rival_power": -0.10,
		"bad_bonus": 0.0,
		"goals": [{"metric": "wins", "target": 8, "title": "۸ لات را ببر"}],
		"reward": {"coins": 20000, "xray": 1}, "xp_reward": 50,
	},
	{
		"id": 2, "title": "انبارهای جنوب شهر", "subtitle": "یاد بگیر لات مشکوک را بی‌خیال شوی. بی‌خیال شدن قبل از قیمت دادن، هیچ هزینه‌ای ندارد.",
		"unlock_level": 2, "prev": 1, "color": Color("#3F6FB5"),
		"containers": {"suitcase": 0.25, "warehouse": 0.55, "antique_box": 0.15, "safe_box": 0.05},
		"max_value": 320000,
		"rarity": {"common": 46.0, "special": 34.0, "rare": 15.0, "legendary": 5.0},
		"lots_min": 5, "lots_max": 6, "max_rivals": 2, "rival_power": -0.05,
		"bad_bonus": 0.04,
		"goals": [
			{"metric": "wins", "target": 8, "title": "۸ لات را ببر"},
			{"metric": "passed_risky", "target": 3, "title": "۳ لات مشکوک را بی‌خیال شو"},
		],
		"reward": {"coins": 40000, "lens": 2}, "xp_reward": 80,
	},
	{
		"id": 3, "title": "حراج عتیقه‌فروش‌ها", "subtitle": "با ذره‌بین و اشعهٔ ایکس سالم بودن جنس را ببین. استاد مقدم روی عتیقه‌ها قیمت بالا می‌دهد.",
		"unlock_level": 3, "prev": 2, "color": Color("#A9691A"),
		"containers": {"suitcase": 0.10, "warehouse": 0.20, "antique_box": 0.55, "safe_box": 0.15},
		"max_value": 650000,
		"rarity": {"common": 38.0, "special": 34.0, "rare": 21.0, "legendary": 7.0},
		"lots_min": 6, "lots_max": 7, "max_rivals": 3, "rival_power": 0.0,
		"bad_bonus": 0.02,
		"goals": [
			{"metric": "wins", "target": 9, "title": "۹ لات را ببر"},
			{"metric": "rare", "target": 2, "title": "۲ آیتم کمیاب یا افسانه‌ای پیدا کن"},
			{"metric": "tools_used", "target": 1, "title": "۱ بار از ذره‌بین یا اشعهٔ ایکس استفاده کن"},
		],
		"reward": {"coins": 60000, "xray": 1}, "xp_reward": 120,
	},
	{
		"id": 4, "title": "حراج شبانهٔ بندر", "subtitle": "مشدی رمضون را بخوان. بعضی قیمت‌هایش الکی است؛ با ادامه دادن یا رد کردن، بلوفش را خنثی کن.",
		"unlock_level": 5, "prev": 3, "color": Color("#8A5FA8"),
		"containers": {"suitcase": 0.18, "warehouse": 0.25, "antique_box": 0.27, "safe_box": 0.30},
		"max_value": 1200000,
		"rarity": {"common": 34.0, "special": 32.0, "rare": 25.0, "legendary": 9.0},
		"lots_min": 6, "lots_max": 7, "max_rivals": 3, "rival_power": 0.02,
		"bad_bonus": 0.03,
		"goals": [
			{"metric": "wins", "target": 10, "title": "۱۰ لات را ببر"},
			{"metric": "beat_trickster", "target": 3, "title": "۳ لات را از مشدی رمضون ببر"},
		],
		"reward": {"coins": 100000, "lens": 2}, "xp_reward": 170,
	},
	{
		"id": 5, "title": "مزایدهٔ عمارت قدیمی", "subtitle": "لات‌های بزرگ و معاملهٔ خطرناک. وقتی نقد کم داری، ریسک ۳۵٪ را بسنج و عتیقه‌ها را از دست نده.",
		"unlock_level": 8, "prev": 4, "color": Color("#C9463D"),
		"containers": {"suitcase": 0.10, "warehouse": 0.20, "antique_box": 0.40, "safe_box": 0.30},
		"max_value": 2600000,
		"rarity": {"common": 26.0, "special": 32.0, "rare": 28.0, "legendary": 14.0},
		"lots_min": 6, "lots_max": 8, "max_rivals": 3, "rival_power": 0.04,
		"bad_bonus": 0.03,
		"goals": [
			{"metric": "wins", "target": 10, "title": "۱۰ لات را ببر"},
			{"metric": "rare", "target": 4, "title": "۴ آیتم کمیاب یا افسانه‌ای پیدا کن"},
			{"metric": "danger_wins", "target": 1, "title": "۱ معاملهٔ خطرناک را با موفقیت ببند"},
		],
		"reward": {"coins": 200000, "xray": 2}, "xp_reward": 240,
	},
	{
		"id": 6, "title": "استاد حراج", "subtitle": "همه‌چیز با هم: سود بزرگ، برد از کلک‌زن و خرید درست. جواد دمدمی هم از این فصل می‌آید.",
		"unlock_level": 10, "prev": 5, "color": Color("#2C2A27"),
		"containers": {"suitcase": 0.10, "warehouse": 0.25, "antique_box": 0.35, "safe_box": 0.30},
		"max_value": 4000000,
		"rarity": {"common": 22.0, "special": 30.0, "rare": 32.0, "legendary": 16.0},
		"lots_min": 7, "lots_max": 8, "max_rivals": 3, "rival_power": 0.06,
		"bad_bonus": 0.04,
		"goals": [
			{"metric": "wins", "target": 12, "title": "۱۲ لات را ببر"},
			{"metric": "beat_trickster", "target": 5, "title": "۵ لات را از مشدی رمضون ببر"},
			{"metric": "best_profit", "target": 3000000, "title": "۳٬۰۰۰٬۰۰۰ تومان سود خالص در این فصل"},
		],
		"reward": {"coins": 500000, "tickets": 2}, "xp_reward": 400,
	},
	{
		"id": 7, "title": "گنجینهٔ زیرشیروانی", "subtitle": "صندوقچه‌های چوبی و رقیب دمدمی. عتیقه و افسانه‌ای این‌جاست؛ ابزار کارشناسی را دریغ نکن.",
		"unlock_level": 10, "prev": 6, "color": Color("#6B4A8A"),
		"containers": {"suitcase": 0.04, "warehouse": 0.12, "antique_box": 0.28, "safe_box": 0.26, "chest": 0.30},
		"max_value": 6000000,
		"rarity": {"common": 14.0, "special": 26.0, "rare": 36.0, "legendary": 24.0},
		"lots_min": 7, "lots_max": 8, "max_rivals": 3, "rival_power": 0.08,
		"bad_bonus": 0.05,
		"goals": [
			{"metric": "wins", "target": 14, "title": "۱۴ لات را ببر"},
			{"metric": "rare", "target": 10, "title": "۱۰ آیتم کمیاب یا افسانه‌ای پیدا کن"},
			{"metric": "best_profit", "target": 5000000, "title": "۵٬۰۰۰٬۰۰۰ تومان سود خالص در این فصل"},
		],
		"reward": {"coins": 800000, "tickets": 2, "xray": 2}, "xp_reward": 500,
	},
	{
		"id": 8, "title": "بازار عتیقهٔ شهر", "subtitle": "حاج قنبر سرمایه‌دار پا به حراج می‌گذارد و روی صندوق‌های گران قیمت را بالا می‌برد. سفارش مشتری‌ها را جدی بگیر.",
		"unlock_level": 12, "prev": 7, "color": Color("#1F6E8C"),
		"containers": {"suitcase": 0.02, "warehouse": 0.08, "antique_box": 0.26, "safe_box": 0.30, "chest": 0.34},
		"max_value": 9000000,
		"rarity": {"common": 10.0, "special": 22.0, "rare": 38.0, "legendary": 30.0},
		"lots_min": 7, "lots_max": 9, "max_rivals": 4, "rival_power": 0.10,
		"bad_bonus": 0.06,
		"goals": [
			{"metric": "wins", "target": 15, "title": "۱۵ لات را ببر"},
			{"metric": "rare", "target": 12, "title": "۱۲ آیتم کمیاب یا افسانه‌ای پیدا کن"},
			{"metric": "orders_done", "target": 3, "title": "۳ سفارش مشتری را تحویل بده"},
		],
		"reward": {"coins": 1200000, "tickets": 2, "xray": 2, "lens": 2}, "xp_reward": 650,
	},
	{
		"id": 9, "title": "مزایدهٔ بارِ بندر", "subtitle": "صندوق‌های بار چوبی از راه رسیده‌اند. لات خراب را با بازسازی نجات بده و افسانه‌ای‌ها را شکار کن.",
		"unlock_level": 14, "prev": 8, "color": Color("#7A2E2E"),
		"containers": {"suitcase": 0.0, "warehouse": 0.05, "antique_box": 0.10, "safe_box": 0.25, "chest": 0.25, "crate": 0.35},
		"max_value": 14000000,
		"rarity": {"common": 8.0, "special": 18.0, "rare": 38.0, "legendary": 36.0},
		"lots_min": 8, "lots_max": 9, "max_rivals": 4, "rival_power": 0.12,
		"bad_bonus": 0.07,
		"goals": [
			{"metric": "wins", "target": 16, "title": "۱۶ لات را ببر"},
			{"metric": "legendary", "target": 4, "title": "۴ آیتم افسانه‌ای پیدا کن"},
			{"metric": "repairs", "target": 2, "title": "۲ لات خراب را بازسازی کن"},
		],
		"reward": {"coins": 1800000, "tickets": 2, "xray": 3}, "xp_reward": 800,
	},
	{
		"id": 10, "title": "شب طلایی حراج", "subtitle": "آخرین شب و بزرگ‌ترین حراج. هر شش رقیب سر میز هستند و فقط بهترین تصمیم‌ها جواب می‌دهند.",
		"unlock_level": 16, "prev": 9, "color": Color("#9A6B16"),
		"containers": {"suitcase": 0.0, "warehouse": 0.0, "antique_box": 0.15, "safe_box": 0.25, "chest": 0.30, "crate": 0.30},
		"max_value": 25000000,
		"rarity": {"common": 5.0, "special": 15.0, "rare": 38.0, "legendary": 42.0},
		"lots_min": 8, "lots_max": 10, "max_rivals": 4, "rival_power": 0.15,
		"bad_bonus": 0.08,
		"goals": [
			{"metric": "wins", "target": 18, "title": "۱۸ لات را ببر"},
			{"metric": "rare", "target": 16, "title": "۱۶ آیتم کمیاب یا افسانه‌ای پیدا کن"},
			{"metric": "best_profit", "target": 12000000, "title": "۱۲٬۰۰۰٬۰۰۰ تومان سود خالص در این فصل"},
		],
		"reward": {"coins": 3000000, "tickets": 3, "xray": 3, "lens": 3}, "xp_reward": 1000,
	},
]


static func get_def(id: int) -> Dictionary:
	for chapter in LIST:
		if int(chapter["id"]) == id:
			return chapter
	return {}


static func count() -> int:
	return LIST.size()
