class_name PerkData
extends Resource
## 道術天賦（Phase 4）。純資料容器，實際效果由 `Player.apply_perk()` 依 `id` 派發。

@export var id: String = ""
@export var perk_name: String = "未命名天賦"
@export_multiline var description: String = ""
@export var accent: Color = Color("#00F0FF")
## 最多可疊加層數（1 = 唯一）。
@export var max_stack: int = 1

func is_maxed(stacks: int) -> bool:
	return stacks >= max_stack
