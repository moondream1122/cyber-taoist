extends Node
## Autoload：GameManager — 單局（Run）進程狀態（Phase 4）。
##
## 只負責「跨場景、跨層數」的宏觀狀態：目前層數、擊殺數、是否在局內。
## 玩家自身的天賦層數保留在 `Player.perk_stacks`（效果套用處），避免雙份真相。

const BASE_FLOOR: int = 1
## 4 大關（每大關 3 層探索，共 12 層；煉器模式第 13 層為終局單房）。
const FLOORS_PER_WORLD: int = 3
const TOTAL_WORLDS: int = 4
const KILL_BASE: int = 3
const KILL_PER_FLOOR: int = 1
const KILL_MAX: int = 7
## 煉器模式長征敵人上限（F11+ 戰鬥房 8 隻；常規模式維持上限 7 隻）。
const ARTIFACT_KILL_MAX: int = 8
const HP_SCALE_PER_FLOOR: float = 0.10
const ARTIFACT_HP_SCALE_PER_FLOOR: float = 0.11
## Phase 11：出征模式。
const MODE_STANDARD: String = "standard"
const MODE_ARTIFACT: String = "artifact"
## 煉器模式敵人血量倍率（平衡拼裝武器的高成長）。
const ARTIFACT_HP_MULTIPLIER: float = 1.6

var current_floor: int = BASE_FLOOR
var kills: int = 0
var run_active: bool = false
## Phase 7.1：目前選定的職業（`CharacterLibrary` 的 class_id），跨場景保留。
var selected_character_id: String = CharacterLibrary.WANDERER
## Phase 11：出征模式與法器原型（大廳選定後跨局保留 game_mode；原型每局重新三選一）。
var game_mode: String = MODE_STANDARD
var artifact_archetype: String = ""
## 新手教學：從主選單點選新手教學進入大廳時自動啟動的單次消費旗標。
var tutorial_auto_start: bool = false

func _ready() -> void:
	EventBus.enemy_died.connect(_on_enemy_died)

## 開始新的一局（首次啟動或死亡重開）。
func start_run() -> void:
	current_floor = BASE_FLOOR
	kills = 0
	run_active = true
	# Phase 11：模式跨局保留（大廳選定），法器原型每局重新三選一。
	artifact_archetype = ""
	EventBus.run_started.emit()
	EventBus.floor_changed.emit(current_floor)
	EventBus.kills_changed.emit(kills)

## 進入下一層。
func advance_floor() -> void:
	current_floor += 1
	EventBus.floor_changed.emit(current_floor)

## 選擇職業（大廳的三清道脈傳承台呼叫）。
func select_character(class_id: String) -> void:
	var data: CharacterData = CharacterLibrary.find(class_id)
	selected_character_id = data.class_id
	EventBus.character_changed.emit(data.class_id, data.class_label)

## 離開單局（死亡結算／暫停選單「返回道觀」）：清空層數與擊殺，天賦由玩家重置。
func leave_run() -> void:
	run_active = false
	current_floor = BASE_FLOOR
	kills = 0
	artifact_archetype = ""
	EventBus.floor_changed.emit(current_floor)
	EventBus.kills_changed.emit(kills)

## 新手教學：預約進入大廳時自動啟動教學。
func request_tutorial_start() -> void:
	tutorial_auto_start = true

## 新手教學：單次消費自動啟動旗標（回傳原值並立即清回 false）。
func consume_tutorial_auto_start() -> bool:
	var should_start: bool = tutorial_auto_start
	tutorial_auto_start = false
	return should_start

## Phase 11：切換出征模式（"standard" / "artifact"），模式跨局保留。
func set_game_mode(mode: String) -> void:
	game_mode = MODE_ARTIFACT if mode == MODE_ARTIFACT else MODE_STANDARD
	EventBus.game_mode_changed.emit(game_mode)

## 是否為賽博煉器（太古電子法器）模式。
func is_artifact_mode() -> bool:
	return game_mode == MODE_ARTIFACT

## Phase 11：設定本局法器原型（"sword" / "gun" / "bagua"；其餘一律清空）。
func set_artifact_archetype(archetype: String) -> void:
	match archetype:
		ArtifactAssembler.ARCHETYPE_SWORD:
			artifact_archetype = ArtifactAssembler.ARCHETYPE_SWORD
		ArtifactAssembler.ARCHETYPE_GUN:
			artifact_archetype = ArtifactAssembler.ARCHETYPE_GUN
		ArtifactAssembler.ARCHETYPE_BAGUA:
			artifact_archetype = ArtifactAssembler.ARCHETYPE_BAGUA
		_:
			artifact_archetype = ""

## 直接設定層數（除錯快捷鍵 F3 用）。
func set_floor(floor_number: int) -> void:
	current_floor = maxi(floor_number, BASE_FLOOR)
	EventBus.floor_changed.emit(current_floor)

func register_kill() -> void:
	kills += 1
	EventBus.kills_changed.emit(kills)

## 該層每間戰鬥房的敵人數量（每 2 層 +1；常規上限 7、煉器模式上限 8）。
func enemy_count_for_floor(floor_number: int) -> int:
	var step: int = floori(float(maxi(floor_number - 1, 0)) / 2.0)
	var count: int = KILL_BASE + step
	var cap: int = ARTIFACT_KILL_MAX if is_artifact_mode() else KILL_MAX
	return clampi(count, KILL_BASE, cap)

## 該層敵人血量倍率（常規每層 +10%；煉器每層 +11% 後再 ×1.6）。
func hp_multiplier_for_floor(floor_number: int) -> float:
	var floor_delta: float = float(maxi(floor_number - 1, 0))
	if is_artifact_mode():
		return (1.0 + ARTIFACT_HP_SCALE_PER_FLOOR * floor_delta) * ARTIFACT_HP_MULTIPLIER
	return 1.0 + HP_SCALE_PER_FLOOR * floor_delta

func _on_enemy_died(_enemy: Node2D, _at_position: Vector2) -> void:
	if run_active:
		register_kill()
