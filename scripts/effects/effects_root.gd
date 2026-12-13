class_name EffectsRoot
extends RefCounted
## 統一的「效果容器」解析工具（Phase 4）。
##
## 換層時整個關卡會被 `queue_free()`，因此所有執行期生成的節點（子彈、刀光、雷射、
## 法陣、傷害跳字、掉落物）都必須掛在**關卡根節點**底下，否則會殘留到下一層。
##
## 解析順序：
##   1. 群組 `"level_root"` 的節點（`DungeonGenerator` 會把自己加入此群組）
##   2. `get_tree().current_scene`（Phase 1–3 的相容路徑）
##   3. 呼叫者自己的父節點

static func of(node: Node) -> Node:
	if node == null:
		return null
	var tree: SceneTree = node.get_tree()
	if tree != null:
		var level: Node = tree.get_first_node_in_group("level_root")
		if level != null and is_instance_valid(level):
			return level
		if tree.current_scene != null:
			return tree.current_scene
	return node.get_parent()
