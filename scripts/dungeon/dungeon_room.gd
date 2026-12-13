class_name DungeonRoom
extends RefCounted
## 地牢房間資料（Phase 4）。只存資料，邏輯在 DungeonGenerator。

enum Kind { START, COMBAT, TREASURE, SHOP, EXIT, BOSS }

var index: int = 0
var grid_pos: Vector2i = Vector2i.ZERO
## 房間「內部」可站立區域的世界座標矩形（不含牆）。
var rect: Rect2 = Rect2()
var kind: Kind = Kind.COMBAT
## 與此房間相連的門（DungeonDoor）。
var doors: Array[DungeonDoor] = []
var visited: bool = false
var cleared: bool = false
## 是否正在進行戰鬥封鎖。
var active: bool = false

func center() -> Vector2:
	return rect.position + rect.size * 0.5

func kind_name() -> String:
	match kind:
		Kind.START:
			return "START"
		Kind.COMBAT:
			return "COMBAT"
		Kind.TREASURE:
			return "TREASURE"
		Kind.SHOP:
			return "SHOP"
		Kind.BOSS:
			return "BOSS"
		_:
			return "EXIT"

func kind_label() -> String:
	match kind:
		Kind.START:
			return "出生房"
		Kind.COMBAT:
			return "戰鬥房"
		Kind.TREASURE:
			return "寶箱房"
		Kind.SHOP:
			return "商店房"
		Kind.BOSS:
			return "關底 Boss 房"
		_:
			return "傳送門房"
