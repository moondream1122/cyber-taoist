class_name ArtifactPartData
extends Resource
## Phase 11：太古電子法器「部件」資料（陣核／法身／符座）。
##
## 三個部件（`Slot`）組成一件可動態編譯的法器；品質（`Rarity`）決定詞條上限與回收價值。
## 元素直接沿用 `WeaponData.Element`（FIRE / THUNDER / WIND 三才本源）。
## 本類別只存資料；詞條生成在 `ArtifactAffixLibrary`，數值編譯在 `ArtifactAssembler`。

enum Slot { CORE, FRAME, GRIP }
enum Rarity { WHITE, GREEN, BLUE, PURPLE, ORANGE, RED }

const RARITY_NAMES: Array[String] = ["普通", "精良", "稀有", "史詩", "傳說", "神話"]
const RARITY_COLORS: Array[Color] = [
	Color("#DCE6F2"),
	Color("#3CE8B8"),
	Color("#00C8FF"),
	Color("#B44BFF"),
	Color("#FF9900"),
	Color("#FF2244"),
]
const SLOT_NAMES: Array[String] = ["陣核", "法身", "符座"]
## 品質 0..5 的回收銅錢價值。
const RECYCLE_VALUES: Array[int] = [3, 5, 8, 13, 20, 30]
## 品質 0..5 的詞條欄位上限（紅裝 4 條＋專屬紅詞條）。
const AFFIX_SLOTS: Array[int] = [0, 1, 2, 3, 4, 4]

@export var part_id: String = ""
@export var part_name: String = "未命名部件"
@export var archetype: String = "sword"
@export var slot: int = Slot.CORE
@export var element: int = WeaponData.Element.FIRE
@export var rarity: int = Rarity.WHITE
## 供第二波分層精靈使用（0..2）。
@export var variant_index: int = 0
@export var base_damage: int = 0
@export var base_fire_interval_delta: float = 0.0
@export var base_mp_cost_delta: int = 0
@export var base_extra_projectiles: int = 0
@export var base_melee_range_delta: float = 0.0
## 每項 {"id": String, "tier": int}（tier 1..5）。
@export var affixes: Array[Dictionary] = []
## 僅紅色品質部件持有（例："red_double_cast"）。
@export var red_effect_id: String = ""

## 深拷貝（詞條逐項複製），供鍛造／交換時避免共享參考。
func duplicate_part() -> ArtifactPartData:
	var copy: ArtifactPartData = ArtifactPartData.new()
	copy.part_id = part_id
	copy.part_name = part_name
	copy.archetype = archetype
	copy.slot = slot
	copy.element = element
	copy.rarity = rarity
	copy.variant_index = variant_index
	copy.base_damage = base_damage
	copy.base_fire_interval_delta = base_fire_interval_delta
	copy.base_mp_cost_delta = base_mp_cost_delta
	copy.base_extra_projectiles = base_extra_projectiles
	copy.base_melee_range_delta = base_melee_range_delta
	copy.affixes = []
	for affix: Dictionary in affixes:
		copy.affixes.append({"id": String(affix.get("id", "")), "tier": int(affix.get("tier", 1))})
	copy.red_effect_id = red_effect_id
	return copy

func max_affix_slots() -> int:
	return AFFIX_SLOTS[clampi(rarity, 0, RARITY_NAMES.size() - 1)]

func rarity_name() -> String:
	return RARITY_NAMES[clampi(rarity, 0, RARITY_NAMES.size() - 1)]

func rarity_color() -> Color:
	return RARITY_COLORS[clampi(rarity, 0, RARITY_COLORS.size() - 1)]

func slot_name() -> String:
	return SLOT_NAMES[clampi(slot, 0, SLOT_NAMES.size() - 1)]

func recycle_value() -> int:
	return RECYCLE_VALUES[clampi(rarity, 0, RECYCLE_VALUES.size() - 1)]

## 元素顯示名（FIRE / THUNDER / WIND）。
func element_name() -> String:
	match element:
		WeaponData.Element.THUNDER:
			return "THUNDER"
		WeaponData.Element.WIND:
			return "WIND"
		_:
			return "FIRE"

## 元素中文短名（炎火／紫雷／青風）。
func element_label() -> String:
	match element:
		WeaponData.Element.THUNDER:
			return "紫雷"
		WeaponData.Element.WIND:
			return "青風"
		_:
			return "炎火"

func element_color() -> Color:
	match element:
		WeaponData.Element.THUNDER:
			return Color("#B44BFF")
		WeaponData.Element.WIND:
			return Color("#3CE8B8")
		_:
			return Color("#FF5A1F")

## 是否為紅色品質（帶專屬紅詞條）。
func is_red() -> bool:
	return rarity == Rarity.RED
