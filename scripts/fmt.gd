class_name Fmt
extends RefCounted
## ابزارهای قالب‌بندی فارسی: ارقام فارسی، پول، زمان و برچسب کمیابی.

const FA_DIGITS := ["۰", "۱", "۲", "۳", "۴", "۵", "۶", "۷", "۸", "۹"]
const THOUSANDS_SEP := "٬"

const RARITY_LABELS := {
	"common": "عادی",
	"special": "خاص",
	"rare": "کمیاب",
	"legendary": "افسانه‌ای",
}
const RARITY_COLORS := {
	"common": Color("#7A8691"),
	"special": Color("#2F8F83"),
	"rare": Color("#3F6FB5"),
	"legendary": Color("#C07A1E"),
}


## همهٔ رقم‌های لاتین متن را به رقم فارسی تبدیل می‌کند.
static func fa_digits(text: String) -> String:
	var out := ""
	for ch in text:
		var code := ch.unicode_at(0)
		if code >= 48 and code <= 57:
			out += FA_DIGITS[code - 48]
		else:
			out += ch
	return out


## عدد را با جداکنندهٔ هزارگان فارسی برمی‌گرداند: 29000 → «۲۹٬۰۰۰»
static func money(amount: int) -> String:
	var raw := str(absi(amount))
	var out := ""
	var count := 0
	for i in range(raw.length() - 1, -1, -1):
		out = raw[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = THOUSANDS_SEP + out
	if amount < 0:
		out = "−" + out
	return fa_digits(out)


static func toman(amount: int) -> String:
	return money(amount) + " تومان"


## ثانیه را به شکل «۲۹:۴۵» نشان می‌دهد.
static func clock(seconds: float) -> String:
	var total := int(maxf(0.0, ceilf(seconds)))
	return fa_digits("%02d:%02d" % [total / 60, total % 60])


## یک رقم اعشار با ممیز فارسی: 4.2 → «۴٫۲»
static func decimal(value: float, digits: int = 1) -> String:
	return fa_digits(("%." + str(digits) + "f") % value).replace(".", "٫")


static func rarity_label(rarity: String) -> String:
	return RARITY_LABELS.get(rarity, rarity)


static func rarity_color(rarity: String) -> Color:
	return RARITY_COLORS.get(rarity, Color("#7A8691"))
