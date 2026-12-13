class_name CharacterLibrary
extends RefCounted
## Phase 7.1 三位可切換的賽博道士職業。
## 全部以 `CharacterData` 資源物件集中定義，與 `WeaponData` 相同風格（數據驅動）。

const WANDERER: String = "wanderer"
const SWORD_SAINT: String = "sword_saint"
const TALISMAN_MASTER: String = "talisman_master"

static func build_all() -> Array[CharacterData]:
	var list: Array[CharacterData] = []
	list.append(_wanderer())
	list.append(_sword_saint())
	list.append(_talisman_master())
	return list

static func find(class_id: String) -> CharacterData:
	for character: CharacterData in build_all():
		if character.class_id == class_id:
			return character
	return build_all()[0]

static func default_id() -> String:
	return WANDERER

# ---------------------------------------------------------------------------
# 1. 外勤道士・阿玄（均衡全能）
# ---------------------------------------------------------------------------
static func _wanderer() -> CharacterData:
	var data: CharacterData = CharacterData.new()
	data.class_id = WANDERER
	data.class_label = "外勤道士・阿玄"
	data.title = "均衡全能型"
	data.description = "在霓虹與符咒之間游走的標準道脈，攻守兼備、容錯最高。"
	data.max_hp = 6
	data.max_shield = 5
	data.max_mp = 150
	data.move_speed = 360.0
	data.primary_color = Color("#00F0FF")
	data.accent_color = Color("#FFE600")
	data.starting_weapons = ["鎮煞電子符槍", "高壓雷擊桃木劍"]
	data.skill_name = "賽博縮地術"
	data.skill_cooldown = 4.5
	data.skill_desc = "向移動方向高速瞬移 300px，0.35 秒無敵幀並留下青色殘影；\n起點留下 0.6 秒後引爆的爆破符咒（半徑 150、12 傷、清敵彈）。"
	return data

# ---------------------------------------------------------------------------
# 2. 雷法劍修・紫霄（高護盾近戰突進）
# ---------------------------------------------------------------------------
static func _sword_saint() -> CharacterData:
	var data: CharacterData = CharacterData.new()
	data.class_id = SWORD_SAINT
	data.class_label = "雷法劍修・紫霄"
	data.title = "高護盾近戰突進型"
	data.description = "以雷法淬鍊劍身的近戰道脈，護體金光極厚，靠貼身斬擊換取傷害。"
	data.max_hp = 4
	data.max_shield = 8
	data.max_mp = 120
	data.move_speed = 390.0
	data.primary_color = Color("#9D00FF")
	data.accent_color = Color("#00F0FF")
	data.starting_weapons = ["高壓雷擊桃木劍", "青冥風雷摺扇"]
	data.skill_name = "萬劍歸宗・電磁斬"
	data.skill_cooldown = 5.5
	data.skill_desc = "向前突進 320px（0.4 秒無敵），同時綻放半徑 240px 紫青環形劍氣：\n瞬間劈碎範圍內所有敵彈，對敵人造成 18 傷並定身 1 秒。"
	return data

# ---------------------------------------------------------------------------
# 3. 符籙術士・丹青（高靈力法陣爆發）
# ---------------------------------------------------------------------------
static func _talisman_master() -> CharacterData:
	var data: CharacterData = CharacterData.new()
	data.class_id = TALISMAN_MASTER
	data.class_label = "符籙術士・丹青"
	data.title = "高靈力法陣爆發型"
	data.description = "以符籙驅動法陣的術士道脈，靈力充沛，天生讓「雙武結印」冷卻額外縮短 1.5 秒。"
	data.max_hp = 5
	data.max_shield = 4
	data.max_mp = 220
	data.move_speed = 340.0
	data.primary_color = Color("#FF4500")
	data.accent_color = Color("#FFD700")
	data.starting_weapons = ["紅蓮業火噴射器", "八卦算力浮游砲"]
	data.skill_name = "八門遁甲・超頻法陣"
	data.skill_cooldown = 7.0
	data.skill_desc = "在腳下展開半徑 260px 金紅八卦陣 3.5 秒：銷毀接觸邊緣的敵彈、\n每秒回復 12 點靈力，並使陣內射速提升 35%。"
	return data
