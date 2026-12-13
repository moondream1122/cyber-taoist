class_name CharacterData
extends Resource
## 賽博道士職業資料（Phase 7.1）。
##
## 注意：GDScript 的 `class_name` 是保留字，因此「職業名稱」欄位命名為 `class_label`
## （語意等同規格中的 `class_name`）。
##
## 用途：由 `CharacterLibrary` 建立 3 位職業，`Player.apply_character()` 讀取後套用
## 數值上限、外觀配色、初始雙武器與專屬主動技能。

@export var class_id: String = ""
@export var class_label: String = "未命名道脈"
@export var title: String = "無稱號"
@export_multiline var description: String = ""

@export_group("三維數值")
@export var max_hp: int = 6
@export var max_shield: int = 5
@export var max_mp: int = 150
@export var move_speed: float = 360.0

@export_group("外觀配色")
@export var primary_color: Color = Color("#00F0FF")
@export var accent_color: Color = Color("#FFE600")

@export_group("裝備與技能")
## 初始雙武器（以 `WeaponData.weapon_name` 指定，由 `WeaponLibrary.find_by_name()` 解析）。
@export var starting_weapons: Array[String] = []
@export var skill_name: String = "賽博縮地術"
@export var skill_cooldown: float = 4.5
@export_multiline var skill_desc: String = ""

## 一行式數值摘要（大廳資訊卡用）。
func stats_summary() -> String:
	return "陽壽 %d ｜ 護體 %d ｜ 靈力 %d ｜ 移速 %d" % [max_hp, max_shield, max_mp, int(round(move_speed))]
