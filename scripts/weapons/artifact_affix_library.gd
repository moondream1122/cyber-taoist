class_name ArtifactAffixLibrary
extends RefCounted
## Phase 11：法器部件「詞條庫」與隨機生成器。
##
## 15 種基礎詞條（tier 1..5 各自有真實數值，全部由 `ArtifactAssembler` 套用到實際戰鬥）
## ＋ 6 種僅紅色品質出現的專屬紅詞條（`red_effect_id`）。

# --- 15 種基礎詞條 id ---
const A_DAMAGE_FLAT: String = "damage_flat"
const A_DAMAGE_PCT: String = "damage_pct"
const A_FIRE_RATE_PCT: String = "fire_rate_pct"
const A_CRIT_CHANCE: String = "crit_chance"
const A_CRIT_DAMAGE: String = "crit_damage"
const A_EXTRA_PROJECTILE: String = "extra_projectile"
const A_KNOCKBACK_PCT: String = "knockback_pct"
const A_MP_COST_REDUCE: String = "mp_cost_reduce"
const A_BULLET_SPEED_PCT: String = "bullet_speed_pct"
const A_MELEE_RANGE_PCT: String = "melee_range_pct"
const A_MOVE_SPEED_PCT: String = "move_speed_pct"
const A_MAX_SHIELD_FLAT: String = "max_shield_flat"
const A_GRAZE_CHARGE_PCT: String = "graze_charge_pct"
const A_ARRAY_DAMAGE_PCT: String = "array_damage_pct"
const A_DIVINE_CHARGE_PCT: String = "divine_charge_pct"

# --- 6 種專屬紅詞條 id ---
const R_DOUBLE_CAST: String = "red_double_cast"
const R_VAMPIRIC_SHIELD: String = "red_vampiric_shield"
const R_OVERLOAD_CORE: String = "red_overload_core"
const R_CHAIN_SPARK: String = "red_chain_spark"
const R_CRIMSON_NOVA: String = "red_crimson_nova"
const R_DIVINE_ECHO: String = "red_divine_echo"

## 煉器模式探索層數（4 大關 × 3 層＝第 1–12 層探索＋第 13 層終局單房），品質曲線據此平滑成長。
const EXPLORE_FLOORS: int = 12

## 詞條顯示資料：name / template（%s 代入 tier 數值）/ percent（百分比型）。
const AFFIX_META: Dictionary = {
	A_DAMAGE_FLAT: {"name": "基礎傷害", "tpl": "基礎傷害 +%s", "pct": false},
	A_DAMAGE_PCT: {"name": "傷害增幅", "tpl": "武器傷害 +%s", "pct": true},
	A_FIRE_RATE_PCT: {"name": "攻速增幅", "tpl": "攻擊速度 +%s", "pct": true},
	A_CRIT_CHANCE: {"name": "暴擊機率", "tpl": "暴擊率 +%s", "pct": true},
	A_CRIT_DAMAGE: {"name": "暴擊傷害", "tpl": "暴擊倍率 +%s", "pct": true},
	A_EXTRA_PROJECTILE: {"name": "額外彈道", "tpl": "額外彈道 +%s", "pct": false},
	A_KNOCKBACK_PCT: {"name": "擊退力", "tpl": "擊退力 +%s", "pct": true},
	A_MP_COST_REDUCE: {"name": "耗靈減免", "tpl": "武器耗靈 -%s", "pct": false},
	A_BULLET_SPEED_PCT: {"name": "彈速延伸", "tpl": "彈速／揮斬延伸 +%s", "pct": true},
	A_MELEE_RANGE_PCT: {"name": "近戰範圍", "tpl": "近戰／光束範圍 +%s", "pct": true},
	A_MOVE_SPEED_PCT: {"name": "移速增幅", "tpl": "移動速度 +%s", "pct": true},
	A_MAX_SHIELD_FLAT: {"name": "護體上限", "tpl": "護體金光上限 +%s", "pct": false},
	A_GRAZE_CHARGE_PCT: {"name": "擦彈效率", "tpl": "擦彈充能效率 +%s", "pct": true},
	A_ARRAY_DAMAGE_PCT: {"name": "符陣傷害", "tpl": "電子符陣傷害 +%s", "pct": true},
	A_DIVINE_CHARGE_PCT: {"name": "神威充能", "tpl": "神威充能效率 +%s", "pct": true},
}

## tier 1..5 數值表（全部真實生效）。
const AFFIX_VALUES: Dictionary = {
	A_DAMAGE_FLAT: [2.0, 4.0, 6.0, 9.0, 12.0],
	A_DAMAGE_PCT: [6.0, 10.0, 15.0, 21.0, 28.0],
	A_FIRE_RATE_PCT: [5.0, 9.0, 13.0, 18.0, 24.0],
	A_CRIT_CHANCE: [4.0, 7.0, 10.0, 14.0, 18.0],
	A_CRIT_DAMAGE: [8.0, 14.0, 20.0, 28.0, 38.0],
	A_EXTRA_PROJECTILE: [1.0, 1.0, 2.0, 2.0, 3.0],
	A_KNOCKBACK_PCT: [10.0, 18.0, 26.0, 36.0, 48.0],
	A_MP_COST_REDUCE: [1.0, 1.0, 2.0, 2.0, 3.0],
	A_BULLET_SPEED_PCT: [6.0, 10.0, 15.0, 21.0, 28.0],
	A_MELEE_RANGE_PCT: [8.0, 13.0, 19.0, 26.0, 34.0],
	A_MOVE_SPEED_PCT: [3.0, 5.0, 7.0, 10.0, 13.0],
	A_MAX_SHIELD_FLAT: [1.0, 1.0, 2.0, 2.0, 3.0],
	A_GRAZE_CHARGE_PCT: [8.0, 14.0, 20.0, 28.0, 36.0],
	A_ARRAY_DAMAGE_PCT: [6.0, 10.0, 15.0, 21.0, 28.0],
	A_DIVINE_CHARGE_PCT: [6.0, 10.0, 15.0, 21.0, 28.0],
}

## 6 種專屬紅詞條：name / 完整說明（皆由 `ArtifactAssembler` 與 `Player` 實際執行）。
const RED_META: Dictionary = {
	R_DOUBLE_CAST: {"name": "雙重連發", "desc": "開火時額外發射一輪彈幕（額外彈道 +2）。"},
	R_VAMPIRIC_SHIELD: {"name": "噬彈金光", "desc": "暴擊命中時額外回復 +0.35 擦彈充能。"},
	R_OVERLOAD_CORE: {"name": "零耗超頻", "desc": "武器耗靈減半，且武器傷害 +35%。"},
	R_CHAIN_SPARK: {"name": "九霄電弧", "desc": "命中時 35% 機率劈出追蹤電弧，額外造成雷傷。"},
	R_CRIMSON_NOVA: {"name": "赤焰爆裂", "desc": "暴擊時對周圍敵人造成範圍爆焰傷害。"},
	R_DIVINE_ECHO: {"name": "天尊迴響", "desc": "神威充能效率 +60%，施放神威後返還 20% 充能。"},
}

## 各原型的部件名稱表（index = Slot 0..2）。
const PART_NAMES: Dictionary = {
	"sword": [
		["噬雷劍核", "赤霄劍魄", "青冥劍竅"],
		["太古劍骨", "雷紋劍身", "符鋼劍脊"],
		["馭劍指環", "劍符握柄", "雷引劍柄"],
	],
	"gun": [
		["符火機芯", "雷暴彈膛", "風行氣閥"],
		["玄鐵槍架", "電子符管", "賽博槍身"],
		["符槍握把", "靈能扳機", "馭彈指環"],
	],
	"bagua": [
		["算力卦核", "天機晶輪", "九宮盤心"],
		["八卦法身", "玄珠骨輪", "太極支架"],
		["馭卦符座", "靈樞握柄", "算珠手柄"],
	],
}

static var _fallback_rng: RandomNumberGenerator = RandomNumberGenerator.new()
static var _part_serial: int = 0

# ---------------------------------------------------------------------------
# 詞條查詢
# ---------------------------------------------------------------------------
static func all_affix_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: String in AFFIX_META.keys():
		ids.append(key)
	return ids

static func all_red_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: String in RED_META.keys():
		ids.append(key)
	return ids

static func affix_name(affix_id: String) -> String:
	var meta: Dictionary = AFFIX_META.get(affix_id, {}) as Dictionary
	return String(meta.get("name", affix_id))

static func affix_is_percent(affix_id: String) -> bool:
	var meta: Dictionary = AFFIX_META.get(affix_id, {}) as Dictionary
	return bool(meta.get("pct", false))

## tier（1..5）對應的數值；未知 id 回傳 0。
static func affix_value(affix_id: String, tier: int) -> float:
	var table: Array = AFFIX_VALUES.get(affix_id, []) as Array
	if table.is_empty():
		return 0.0
	return float(table[clampi(tier - 1, 0, table.size() - 1)])

## 詞條說明文字（例：「暴擊率 +14%」「額外彈道 +2」）。
static func describe_affix(affix: Dictionary) -> String:
	var affix_id: String = String(affix.get("id", ""))
	var tier: int = clampi(int(affix.get("tier", 1)), 1, 5)
	if not AFFIX_META.has(affix_id):
		return "未知詞條"
	var meta: Dictionary = AFFIX_META[affix_id] as Dictionary
	var value_text: String = _format_value(affix_id, tier)
	return String(meta.get("tpl", "%s")) % value_text

## 紅詞條名稱。
static func red_effect_name(red_id: String) -> String:
	var meta: Dictionary = RED_META.get(red_id, {}) as Dictionary
	return String(meta.get("name", red_id))

## 紅詞條完整說明；未知 id 回傳空字串。
static func describe_red_effect(red_id: String) -> String:
	var meta: Dictionary = RED_META.get(red_id, {}) as Dictionary
	return String(meta.get("desc", ""))

# ---------------------------------------------------------------------------
# 隨機生成
# ---------------------------------------------------------------------------
## 生成一件部件。`rarity` 為 `ArtifactPartData.Rarity`（0..5）。
static func generate_part(archetype: String, slot: int, rarity: int,
		rng: RandomNumberGenerator = null) -> ArtifactPartData:
	var random: RandomNumberGenerator = _resolve_rng(rng)
	var safe_archetype: String = archetype if PART_NAMES.has(archetype) else "sword"
	var safe_slot: int = clampi(slot, 0, 2)
	var safe_rarity: int = clampi(rarity, 0, ArtifactPartData.Rarity.RED)

	var part: ArtifactPartData = ArtifactPartData.new()
	_part_serial += 1
	part.part_id = "%s_%d_%d_%d" % [safe_archetype, safe_slot, safe_rarity, _part_serial]
	part.part_name = _pick_part_name(safe_archetype, safe_slot, random)
	part.archetype = safe_archetype
	part.slot = safe_slot
	part.element = _random_element(random)
	part.rarity = safe_rarity
	part.variant_index = random.randi_range(0, 2)
	_apply_slot_base_stats(part, safe_rarity)
	part.affixes = _roll_affixes(safe_archetype, safe_rarity, random)
	if safe_rarity == ArtifactPartData.Rarity.RED:
		part.red_effect_id = _random_red_id(random)
	return part

## 開局三件白裝（火＋雷＋風三才本源，分別為陣核／法身／符座）。
static func generate_starter_parts(archetype: String) -> Array[ArtifactPartData]:
	var safe_archetype: String = archetype if PART_NAMES.has(archetype) else "sword"
	var elements: Array[int] = [
		WeaponData.Element.FIRE,
		WeaponData.Element.THUNDER,
		WeaponData.Element.WIND,
	]
	var parts: Array[ArtifactPartData] = []
	for slot: int in range(3):
		_part_serial += 1
		var part: ArtifactPartData = ArtifactPartData.new()
		part.part_id = "%s_starter_%d_%d" % [safe_archetype, slot, _part_serial]
		part.part_name = _pick_part_name(safe_archetype, slot, _fallback_rng)
		part.archetype = safe_archetype
		part.slot = slot
		part.element = elements[slot]
		part.rarity = ArtifactPartData.Rarity.WHITE
		part.variant_index = slot
		part.base_damage = 2 if slot == ArtifactPartData.Slot.CORE else 1
		part.base_fire_interval_delta = -0.02 if slot == ArtifactPartData.Slot.FRAME else 0.0
		part.base_mp_cost_delta = -1 if slot == ArtifactPartData.Slot.GRIP else 0
		part.base_extra_projectiles = 0
		part.base_melee_range_delta = 8.0 if slot == ArtifactPartData.Slot.GRIP else 0.0
		part.affixes = []
		part.red_effect_id = ""
		parts.append(part)
	return parts

## 抽取一條「尚未持有」的新詞條（供鍛造進階／重鑄使用）；tier_override > 0 時固定該 tier。
static func roll_new_affix(archetype: String, rarity: int, existing_ids: Array[String],
		rng: RandomNumberGenerator = null, tier_override: int = 0) -> Dictionary:
	var random: RandomNumberGenerator = _resolve_rng(rng)
	var pool: Array[String] = _affix_pool(archetype, rarity)
	for existing: String in existing_ids:
		pool.erase(existing)
	if pool.is_empty():
		return {}
	var affix_id: String = pool[random.randi_range(0, pool.size() - 1)]
	var tier: int = tier_override if tier_override > 0 else random.randi_range(1, clampi(rarity, 1, 5))
	return {"id": affix_id, "tier": tier}

## 依層數／寶箱種類擲品質（契約不變：Boss 必定紅色、非 Boss 寶箱紅裝權重 0）。
## 拉伸至 4 大關 12 層探索（第 1–12 層探索 ＋ 第 13 層終局）的正規化平滑插值曲線：
##   WHITE 36 → 2／GREEN 38 → 12／BLUE 19 → 34／PURPLE 6 → 33／ORANGE 1 → 19。
## `min_rarity >= 0` 時保證抽出的品質不低於 `min_rarity`（供各大關守門 Boss 分階保底）。
static func roll_rarity_for_floor(floor_number: int, is_big_chest: bool = false,
		is_boss: bool = false, min_rarity: int = -1) -> int:
	if is_boss:
		return ArtifactPartData.Rarity.RED
	if min_rarity >= ArtifactPartData.Rarity.RED:
		return ArtifactPartData.Rarity.RED

	var t: float = clampf(
		float(maxi(floor_number, 1) - 1) / float(maxi(EXPLORE_FLOORS - 1, 1)), 0.0, 1.0)
	var weights: Array[float] = [
		lerpf(36.0, 2.0, t),            # WHITE
		lerpf(38.0, 12.0, t),           # GREEN
		lerpf(19.0, 34.0, t),           # BLUE
		lerpf(6.0, 33.0, t),            # PURPLE
		lerpf(1.0, 19.0, t),            # ORANGE
		0.0,                            # RED（僅 Boss 保底）
	]
	if is_big_chest:
		weights[ArtifactPartData.Rarity.WHITE] *= 0.45
		weights[ArtifactPartData.Rarity.BLUE] += 6.0
		weights[ArtifactPartData.Rarity.PURPLE] += 8.0
		weights[ArtifactPartData.Rarity.ORANGE] += 5.0
	if min_rarity >= 0:
		var floor_rarity: int = mini(min_rarity, weights.size())
		for i: int in range(floor_rarity):
			weights[i] = 0.0

	var total: float = 0.0
	for weight: float in weights:
		total += weight
	if total <= 0.0:
		if min_rarity >= 0:
			return clampi(min_rarity, 0, ArtifactPartData.Rarity.RED)
		return ArtifactPartData.Rarity.GREEN
	var roll: float = _resolve_rng(null).randf() * total
	var accumulated: float = 0.0
	for i: int in range(weights.size()):
		if weights[i] <= 0.0:
			continue
		accumulated += weights[i]
		if roll <= accumulated:
			return i
	if min_rarity >= 0:
		return clampi(min_rarity, 0, ArtifactPartData.Rarity.RED)
	return ArtifactPartData.Rarity.GREEN

# ---------------------------------------------------------------------------
# 內部工具
# ---------------------------------------------------------------------------
static func _resolve_rng(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	if rng != null:
		return rng
	_fallback_rng.randomize()
	return _fallback_rng

static func _format_value(affix_id: String, tier: int) -> String:
	var value: float = affix_value(affix_id, tier)
	if affix_is_percent(affix_id):
		if is_equal_approx(value, roundf(value)):
			return "%d%%" % int(roundf(value))
		return "%.1f%%" % value
	return "%d" % int(roundf(value))

static func _pick_part_name(archetype: String, slot: int, rng: RandomNumberGenerator) -> String:
	var table: Array = PART_NAMES.get(archetype, PART_NAMES["sword"]) as Array
	var slot_names: Array = table[clampi(slot, 0, table.size() - 1)] as Array
	if slot_names.is_empty():
		return "未命名部件"
	return String(slot_names[rng.randi_range(0, slot_names.size() - 1)])

static func _random_element(rng: RandomNumberGenerator) -> int:
	var roll: int = rng.randi_range(0, 2)
	match roll:
		1:
			return WeaponData.Element.THUNDER
		2:
			return WeaponData.Element.WIND
		_:
			return WeaponData.Element.FIRE

static func _random_red_id(rng: RandomNumberGenerator) -> String:
	var ids: Array[String] = all_red_ids()
	return ids[rng.randi_range(0, ids.size() - 1)]

## 各槽位的基礎數值傾向（品質越高越強）。
static func _apply_slot_base_stats(part: ArtifactPartData, rarity: int) -> void:
	match part.slot:
		ArtifactPartData.Slot.CORE:
			part.base_damage = 2 + rarity
			part.base_fire_interval_delta = 0.0
		ArtifactPartData.Slot.FRAME:
			part.base_damage = 1 + int(rarity / 2)
			part.base_fire_interval_delta = -0.012 * float(rarity + 1)
		_:
			part.base_damage = 1
			part.base_mp_cost_delta = -(1 + int(rarity / 2))
			part.base_extra_projectiles = 1 if rarity >= ArtifactPartData.Rarity.BLUE else 0
			part.base_melee_range_delta = 6.0 * float(rarity)

## 依品質抽不重複的詞條（tier 上限 = 品質階級，最高 5）。
static func _roll_affixes(archetype: String, rarity: int,
		rng: RandomNumberGenerator) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var slot_count: int = ArtifactPartData.AFFIX_SLOTS[clampi(rarity, 0, 5)]
	if slot_count <= 0:
		return result
	var pool: Array[String] = _affix_pool(archetype, rarity)
	var tier_cap: int = clampi(rarity, 1, 5)
	while result.size() < slot_count and not pool.is_empty():
		var index: int = rng.randi_range(0, pool.size() - 1)
		var affix_id: String = pool[index]
		pool.remove_at(index)
		result.append({"id": affix_id, "tier": rng.randi_range(1, tier_cap)})
	return result

## 詞條候選池（近戰不排斥彈速延伸；遠程不抽近戰範圍；額外彈道僅藍色以上）。
static func _affix_pool(archetype: String, rarity: int) -> Array[String]:
	var pool: Array[String] = all_affix_ids()
	if archetype != "sword":
		pool.erase(A_MELEE_RANGE_PCT)
	if rarity < ArtifactPartData.Rarity.BLUE:
		pool.erase(A_EXTRA_PROJECTILE)
	return pool
