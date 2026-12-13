class_name WeaponData
extends Resource
## Phase 2 武器數據（資源）。
## 所有武器數值必須封裝於此，禁止把傷害／射速／耗靈硬編碼在玩家或子彈腳本內。
## 對應 AGENTS.md：Element { NONE, FIRE, THUNDER, WIND }、is_melee、can_reflect_bullets。
## 距離類數值皆以原生 1080p 邏輯像素為單位（P1 時代的 480x270 數值已乘 4）。

enum Element { NONE, FIRE, THUNDER, WIND }

@export var weapon_name: String = "未命名武器"
@export var element: Element = Element.NONE

@export_group("數值")
@export var damage: int = 1
@export var mp_cost: int = 0
@export var fire_interval: float = 0.25
@export var bullet_speed: float = 960.0
@export var bullet_lifetime: float = 2.0
@export var bullets_per_shot: int = 1
@export var spread_degrees: float = 0.0

@export_group("近戰")
@export var is_melee: bool = false
@export var melee_range: float = 144.0
@export var melee_arc_degrees: float = 110.0
@export var can_reflect_bullets: bool = false
@export var destroys_enemy_bullets: bool = false

@export_group("外觀")
@export var is_beam: bool = false
@export var projectile_color: Color = Color("#FFE600")
@export var knockback_force: float = 160.0

## 元素顯示名（HUD 與結印判定訊息用）。
func element_name() -> String:
	match element:
		Element.FIRE:
			return "FIRE"
		Element.THUNDER:
			return "THUNDER"
		Element.WIND:
			return "WIND"
		_:
			return "NONE"

## 元素代表色（法陣／提示用）。
func element_color() -> Color:
	match element:
		Element.FIRE:
			return Color("#FF5A1F")
		Element.THUNDER:
			return Color("#B44BFF")
		Element.WIND:
			return Color("#3CE8B8")
		_:
			return Color("#FFE600")
