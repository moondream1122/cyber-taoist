class_name ArtifactAssembler
extends RefCounted
## Phase 11：動態法器編譯器。
##
## `compile()` 把「原型 ＋ 3 個部件（含所有詞條與紅詞條）」編譯成單一 `WeaponData`
## 與被動數值 `stats`；`resolve_divine_skill()` 依 3 個部件的元素多重集合決定神威技能。

const ARCHETYPE_SWORD: String = "sword"
const ARCHETYPE_GUN: String = "gun"
const ARCHETYPE_BAGUA: String = "bagua"

const ARCHETYPE_LABELS: Dictionary = {
	"sword": "太古飛劍",
	"gun": "太古符槍",
	"bagua": "太古算器",
}

## 各原型的攻速下限（安全夾限）。
const MIN_FIRE_INTERVAL: Dictionary = {
	"sword": 0.14,
	"gun": 0.08,
	"bagua": 0.16,
}

## 12 種神威技能資料：id / 名稱 / 說明 / 主色。
const DIVINE_SKILLS: Dictionary = {
	"sancai_sword": {"name": "萬劍亂舞", "desc": "召喚萬道飛劍環繞自身，連續斬擊周圍敵人並清除敵彈。", "accent": Color("#B44BFF")},
	"sancai_gun": {"name": "超頻鎖定", "desc": "鎖定全場敵人座標，發射超頻貫穿彈幕追獵每一個目標。", "accent": Color("#00F0FF")},
	"sancai_bagua": {"name": "算力解放", "desc": "釋放八卦算力洪流，全場敵人受持續雷射灼燒並大幅減速。", "accent": Color("#FFE600")},
	"fire_meteor": {"name": "赤焰天隕", "desc": "天降赤焰隕石，大範圍爆裂並留下持續燃燒的火海。", "accent": Color("#FF5A1F")},
	"fire_trail": {"name": "業火蔓延", "desc": "沿移動軌跡噴發業火，燒穿沿途敵人並引爆過載電池桶。", "accent": Color("#FF9900")},
	"fire_nova": {"name": "離火新星", "desc": "以自身為核心引爆離火新星，擊退敵人並清除全場敵彈。", "accent": Color("#FF3366")},
	"thunder_orbit": {"name": "浮游雷陣", "desc": "召喚 6 枚浮游雷球環繞自身，自動追擊靠近的敵人。", "accent": Color("#B44BFF")},
	"thunder_orb": {"name": "球形閃電", "desc": "凝聚巨型球形閃電緩慢推進，沿途麻痺並持續電擊敵人。", "accent": Color("#9D00FF")},
	"thunder_judgement": {"name": "天劫毀滅", "desc": "降下天劫雷柱，對全場敵人造成巨額雷傷並定身。", "accent": Color("#00F0FF")},
	"wind_typhoon": {"name": "太極颶風", "desc": "召喚旋轉太極颶風，吸引敵彈並將其甩回轉化為友彈。", "accent": Color("#3CE8B8")},
	"wind_storm": {"name": "風雷風暴", "desc": "風雷交加形成風暴，持續切割敵人並加速自身攻速。", "accent": Color("#8BF7D0")},
	"wind_blast": {"name": "三昧氣爆", "desc": "壓縮三昧真氣後引爆，造成大範圍擊退與浮空控制。", "accent": Color("#FFE600")},
}

# ---------------------------------------------------------------------------
# 神威技能映射（元素多重集合 → 12 種）
# ---------------------------------------------------------------------------
## 依 3 個部件的元素多重集合解析神威（回傳 id / name / desc / accent）。
static func resolve_divine_skill(archetype: String, parts: Array) -> Dictionary:
	var fire_count: int = 0
	var thunder_count: int = 0
	var wind_count: int = 0
	for part: ArtifactPartData in parts:
		match part.element:
			WeaponData.Element.FIRE:
				fire_count += 1
			WeaponData.Element.THUNDER:
				thunder_count += 1
			WeaponData.Element.WIND:
				wind_count += 1
			_:
				fire_count += 1

	var skill_id: String = _resolve_skill_id(archetype, fire_count, thunder_count, wind_count)
	return _skill_data(skill_id)

static func _resolve_skill_id(archetype: String, fire: int, thunder: int, wind: int) -> String:
	# 三種元素各一 → 三才本源（依原型）。
	if fire >= 1 and thunder >= 1 and wind >= 1:
		match archetype:
			ARCHETYPE_GUN:
				return "sancai_gun"
			ARCHETYPE_BAGUA:
				return "sancai_bagua"
			_:
				return "sancai_sword"
	# 單元素三件 → 極致型神威。
	if fire == 3:
		return "fire_meteor"
	if thunder == 3:
		return "thunder_orbit"
	if wind == 3:
		return "wind_typhoon"
	# 雙元素組合 → 複合型神威。
	if fire == 2:
		return "fire_nova" if thunder >= 1 else "fire_trail"
	if thunder == 2:
		return "thunder_judgement" if fire >= 1 else "thunder_orb"
	# 剩餘必為雙風（2 風 ＋ 1 其他）。
	return "wind_blast" if fire >= 1 else "wind_storm"

static func _skill_data(skill_id: String) -> Dictionary:
	var meta: Dictionary = DIVINE_SKILLS.get(skill_id, {}) as Dictionary
	return {
		"id": skill_id,
		"name": String(meta.get("name", skill_id)),
		"desc": String(meta.get("desc", "")),
		"accent": meta.get("accent", Color("#00F0FF")) as Color,
	}

# ---------------------------------------------------------------------------
# 法器編譯
# ---------------------------------------------------------------------------
## 回傳 {"weapon": WeaponData, "stats": Dictionary, "divine": Dictionary}。
## 數值一律做安全夾限：damage >= 1、mp_cost >= 0、fire_interval >= 原型下限、
## bullets_per_shot 1..9、crit_chance 0..0.75、crit_mult 1.75..3.5。
static func compile(archetype: String, parts: Array) -> Dictionary:
	var safe_archetype: String = archetype if ARCHETYPE_LABELS.has(archetype) else ARCHETYPE_SWORD
	var weapon: WeaponData = _make_base_weapon(safe_archetype)

	var element: int = _dominant_element(parts)
	_apply_element(weapon, element)
	weapon.projectile_color = _element_color(element)

	# --- 部件基礎修正 ---
	var base_damage: int = weapon.damage
	var interval: float = weapon.fire_interval
	var mp_cost: int = weapon.mp_cost
	var bullets: int = weapon.bullets_per_shot
	var melee_range: float = weapon.melee_range
	var knockback: float = weapon.knockback_force
	var bullet_speed: float = weapon.bullet_speed
	for part: ArtifactPartData in parts:
		base_damage += part.base_damage
		interval += part.base_fire_interval_delta
		mp_cost += part.base_mp_cost_delta
		bullets += part.base_extra_projectiles
		melee_range += part.base_melee_range_delta

	# --- 詞條彙總 ---
	var damage_flat: float = 0.0
	var damage_pct: float = 0.0
	var fire_rate_pct: float = 0.0
	var crit_chance_pct: float = 0.0
	var crit_damage_pct: float = 0.0
	var extra_bullets: float = 0.0
	var knockback_pct: float = 0.0
	var mp_reduce: float = 0.0
	var bullet_speed_pct: float = 0.0
	var melee_range_pct: float = 0.0
	var move_speed_pct: float = 0.0
	var max_shield_flat: float = 0.0
	var graze_pct: float = 0.0
	var array_pct: float = 0.0
	var divine_pct: float = 0.0
	var red_effects: Array[String] = []

	for part: ArtifactPartData in parts:
		for affix: Dictionary in part.affixes:
			var affix_id: String = String(affix.get("id", ""))
			var tier: int = int(affix.get("tier", 1))
			var value: float = ArtifactAffixLibrary.affix_value(affix_id, tier)
			match affix_id:
				ArtifactAffixLibrary.A_DAMAGE_FLAT:
					damage_flat += value
				ArtifactAffixLibrary.A_DAMAGE_PCT:
					damage_pct += value
				ArtifactAffixLibrary.A_FIRE_RATE_PCT:
					fire_rate_pct += value
				ArtifactAffixLibrary.A_CRIT_CHANCE:
					crit_chance_pct += value
				ArtifactAffixLibrary.A_CRIT_DAMAGE:
					crit_damage_pct += value
				ArtifactAffixLibrary.A_EXTRA_PROJECTILE:
					extra_bullets += value
				ArtifactAffixLibrary.A_KNOCKBACK_PCT:
					knockback_pct += value
				ArtifactAffixLibrary.A_MP_COST_REDUCE:
					mp_reduce += value
				ArtifactAffixLibrary.A_BULLET_SPEED_PCT:
					bullet_speed_pct += value
				ArtifactAffixLibrary.A_MELEE_RANGE_PCT:
					melee_range_pct += value
				ArtifactAffixLibrary.A_MOVE_SPEED_PCT:
					move_speed_pct += value
				ArtifactAffixLibrary.A_MAX_SHIELD_FLAT:
					max_shield_flat += value
				ArtifactAffixLibrary.A_GRAZE_CHARGE_PCT:
					graze_pct += value
				ArtifactAffixLibrary.A_ARRAY_DAMAGE_PCT:
					array_pct += value
				ArtifactAffixLibrary.A_DIVINE_CHARGE_PCT:
					divine_pct += value
				_:
					continue
		if part.red_effect_id != "":
			red_effects.append(part.red_effect_id)

	# --- 紅詞條：計算期生效者 ---
	if red_effects.has(ArtifactAffixLibrary.R_OVERLOAD_CORE):
		mp_cost = int(round(float(mp_cost) * 0.5))
		base_damage = int(round(float(base_damage) * 1.35))
	if red_effects.has(ArtifactAffixLibrary.R_DOUBLE_CAST):
		bullets += 2
	if red_effects.has(ArtifactAffixLibrary.R_DIVINE_ECHO):
		divine_pct += 60.0

	# --- 最終套用與夾限 ---
	var final_damage: int = int(round((float(base_damage) + damage_flat) * (1.0 + damage_pct / 100.0)))
	weapon.damage = maxi(final_damage, 1)

	var final_interval: float = interval * (1.0 - fire_rate_pct / 100.0)
	var min_interval: float = float(MIN_FIRE_INTERVAL.get(safe_archetype, 0.08))
	weapon.fire_interval = maxf(final_interval, min_interval)

	weapon.mp_cost = maxi(int(round(float(mp_cost) - mp_reduce)), 0)
	weapon.bullets_per_shot = clampi(int(round(float(bullets) + extra_bullets)), 1, 9)
	weapon.knockback_force = maxf(knockback * (1.0 + knockback_pct / 100.0), 0.0)
	weapon.bullet_speed = maxf(bullet_speed * (1.0 + bullet_speed_pct / 100.0), 120.0)
	if weapon.is_melee:
		var range_scale: float = 1.0 + (melee_range_pct + bullet_speed_pct) / 100.0
		weapon.melee_range = maxf(melee_range * range_scale, 48.0)

	weapon.weapon_name = "%s・%s" % [
		String(ARCHETYPE_LABELS.get(safe_archetype, "太古法器")),
		_element_label(element),
	]

	var stats: Dictionary = {
		"crit_chance": clampf(0.05 + crit_chance_pct / 100.0, 0.0, 0.75),
		"crit_mult": clampf(1.75 + crit_damage_pct / 100.0, 1.75, 3.5),
		"move_speed_bonus": move_speed_pct / 100.0,
		"max_shield_bonus": int(round(max_shield_flat)),
		"graze_charge_bonus": graze_pct / 100.0,
		"array_damage_bonus": array_pct / 100.0,
		"divine_charge_bonus": divine_pct / 100.0,
		"red_effects": red_effects,
	}
	return {
		"weapon": weapon,
		"stats": stats,
		"divine": resolve_divine_skill(safe_archetype, parts),
	}

# ---------------------------------------------------------------------------
# 內部工具
# ---------------------------------------------------------------------------
static func _make_base_weapon(archetype: String) -> WeaponData:
	var weapon: WeaponData = WeaponData.new()
	match archetype:
		ARCHETYPE_GUN:
			weapon.weapon_name = "太古符槍"
			weapon.damage = 4
			weapon.mp_cost = 0
			weapon.fire_interval = 0.20
			weapon.bullet_speed = 1080.0
			weapon.bullet_lifetime = 1.8
			weapon.bullets_per_shot = 1
			weapon.spread_degrees = 4.0
			weapon.knockback_force = 150.0
		ARCHETYPE_BAGUA:
			weapon.weapon_name = "太古算器"
			weapon.damage = 9
			weapon.mp_cost = 2
			weapon.fire_interval = 0.52
			weapon.is_beam = true
			weapon.knockback_force = 260.0
		_:
			weapon.weapon_name = "太古飛劍"
			weapon.damage = 9
			weapon.mp_cost = 0
			weapon.fire_interval = 0.42
			weapon.is_melee = true
			weapon.melee_range = 150.0
			weapon.melee_arc_degrees = 110.0
			weapon.destroys_enemy_bullets = true
			weapon.can_reflect_bullets = true
			weapon.knockback_force = 340.0
	weapon.element = WeaponData.Element.FIRE
	weapon.projectile_color = Color("#FFE600")
	return weapon

## 以部件元素數量決定法器主元素（平手時採用陣核／第一件的元素）。
static func _dominant_element(parts: Array) -> int:
	var counts: Dictionary = {
		WeaponData.Element.FIRE: 0,
		WeaponData.Element.THUNDER: 0,
		WeaponData.Element.WIND: 0,
	}
	for part: ArtifactPartData in parts:
		var key: int = part.element
		counts[key] = int(counts.get(key, 0)) + 1
	var first: int = WeaponData.Element.FIRE
	for i: int in range(parts.size()):
		var part: ArtifactPartData = parts[i]
		if i == 0:
			first = part.element
	var best: int = first
	var best_count: int = int(counts.get(first, 0))
	for key: int in counts.keys():
		if int(counts[key]) > best_count:
			best_count = int(counts[key])
			best = key
	return best

## 以 match 指派列舉元素（避免 int → enum 的隱式轉型警告）。
static func _apply_element(weapon: WeaponData, element: int) -> void:
	match element:
		WeaponData.Element.THUNDER:
			weapon.element = WeaponData.Element.THUNDER
		WeaponData.Element.WIND:
			weapon.element = WeaponData.Element.WIND
		_:
			weapon.element = WeaponData.Element.FIRE

static func _element_color(element: int) -> Color:
	match element:
		WeaponData.Element.THUNDER:
			return Color("#B44BFF")
		WeaponData.Element.WIND:
			return Color("#3CE8B8")
		_:
			return Color("#FF5A1F")

static func _element_label(element: int) -> String:
	match element:
		WeaponData.Element.THUNDER:
			return "紫雷"
		WeaponData.Element.WIND:
			return "青風"
		_:
			return "炎火"
