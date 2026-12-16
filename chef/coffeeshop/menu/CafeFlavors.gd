extends RefCounted

const NAMES := {
	"vanilla":"وانیلی", "chocolate":"شکلاتی", "pistachio":"پسته‌ای", "strawberry":"توت‌فرنگی",
	"mango":"انبه", "coffee":"قهوه", "raspberry":"تمشک", "peach":"هلو",
	"saffron":"زعفرانی", "blueberry":"بلوبری", "mint":"نعنا", "caramel":"کارامل",
	"melon":"طالبی", "rose":"گل محمدی"
}
const LIMIT := 4

static func describe(entry: Dictionary) -> String:
	var names := PackedStringArray()
	for key in entry.get("Flavors",[]): names.append(NAMES[key])
	return entry.Name if names.is_empty() else entry.Name+" ("+"، ".join(names)+")"
