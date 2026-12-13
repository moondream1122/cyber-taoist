class_name WeaponLibrary
extends RefCounted
## Phase 2 首發 6 把武器。
## 以 WeaponData 資源物件集中定義，順序即測試快捷鍵 1–6（index 0–5）。
## 距離／速度類數值以原生 1080p 邏輯像素為單位（原 480x270 值 ×4）。

static func build_all() -> Array[WeaponData]:
	var list: Array[WeaponData] = []
	list.append(_energy_talisman_gun())
	list.append(_thunder_peach_sword())
	list.append(_five_thunder_shotgun())
	list.append(_red_lotus_flamethrower())
	list.append(_wind_thunder_fan())
	list.append(_bagua_floating_cannon())
	return list

## 依武器名稱查找（Phase 7.1：職業初始武器以名稱為識別）。
static func find_by_name(weapon_name: String) -> WeaponData:
	for weapon: WeaponData in build_all():
		if weapon.weapon_name == weapon_name:
			return weapon
	return null

## 1. 鎮煞電子符槍 — FIRE / 遠程連射 / 耗靈 0
static func _energy_talisman_gun() -> WeaponData:
	var weapon: WeaponData = WeaponData.new()
	weapon.weapon_name = "鎮煞電子符槍"
	weapon.element = WeaponData.Element.FIRE
	weapon.damage = 3
	weapon.mp_cost = 0
	weapon.fire_interval = 0.18
	weapon.bullet_speed = 1040.0
	weapon.bullet_lifetime = 2.0
	weapon.bullets_per_shot = 1
	weapon.spread_degrees = 0.0
	weapon.projectile_color = Color("#FFE600")
	weapon.knockback_force = 160.0
	return weapon

## 2. 高壓雷擊桃木劍 — THUNDER / 近戰揮砍 / 刀光摧毀 Layer 5 敵彈
static func _thunder_peach_sword() -> WeaponData:
	var weapon: WeaponData = WeaponData.new()
	weapon.weapon_name = "高壓雷擊桃木劍"
	weapon.element = WeaponData.Element.THUNDER
	weapon.damage = 10
	weapon.mp_cost = 0
	weapon.fire_interval = 0.45
	weapon.is_melee = true
	weapon.melee_range = 136.0
	weapon.melee_arc_degrees = 110.0
	weapon.destroys_enemy_bullets = true
	weapon.projectile_color = Color("#C77DFF")
	weapon.knockback_force = 360.0
	return weapon

## 3. 五雷轟頂散彈砲 — THUNDER / 5 發扇形 / 耗靈 4
static func _five_thunder_shotgun() -> WeaponData:
	var weapon: WeaponData = WeaponData.new()
	weapon.weapon_name = "五雷轟頂散彈砲"
	weapon.element = WeaponData.Element.THUNDER
	weapon.damage = 4
	weapon.mp_cost = 4
	weapon.fire_interval = 0.55
	weapon.bullet_speed = 880.0
	weapon.bullet_lifetime = 0.6
	weapon.bullets_per_shot = 5
	weapon.spread_degrees = 44.0
	weapon.projectile_color = Color("#9B5CFF")
	weapon.knockback_force = 220.0
	return weapon

## 4. 紅蓮業火噴射器 — FIRE / 短程高射速 / 耗靈 1
static func _red_lotus_flamethrower() -> WeaponData:
	var weapon: WeaponData = WeaponData.new()
	weapon.weapon_name = "紅蓮業火噴射器"
	weapon.element = WeaponData.Element.FIRE
	weapon.damage = 2
	weapon.mp_cost = 1
	weapon.fire_interval = 0.06
	weapon.bullet_speed = 600.0
	weapon.bullet_lifetime = 0.3
	weapon.bullets_per_shot = 1
	weapon.spread_degrees = 9.0
	weapon.projectile_color = Color("#FF5A1F")
	weapon.knockback_force = 72.0
	return weapon

## 5. 青冥風雷摺扇 — WIND / 近戰扇風 / 可反彈 Layer 5 敵彈並轉為 Layer 4 友彈
static func _wind_thunder_fan() -> WeaponData:
	var weapon: WeaponData = WeaponData.new()
	weapon.weapon_name = "青冥風雷摺扇"
	weapon.element = WeaponData.Element.WIND
	weapon.damage = 6
	weapon.mp_cost = 2
	weapon.fire_interval = 0.4
	weapon.is_melee = true
	weapon.melee_range = 160.0
	weapon.melee_arc_degrees = 140.0
	weapon.can_reflect_bullets = true
	weapon.projectile_color = Color("#3CE8B8")
	weapon.knockback_force = 280.0
	return weapon

## 6. 八卦算力浮游砲 — NONE / RayCast2D 貫穿雷射 / 耗靈 3
static func _bagua_floating_cannon() -> WeaponData:
	var weapon: WeaponData = WeaponData.new()
	weapon.weapon_name = "八卦算力浮游砲"
	weapon.element = WeaponData.Element.NONE
	weapon.damage = 8
	weapon.mp_cost = 3
	weapon.fire_interval = 0.5
	weapon.is_beam = true
	weapon.projectile_color = Color("#FFE600")
	weapon.knockback_force = 240.0
	return weapon
