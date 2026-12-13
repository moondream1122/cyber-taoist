extends Camera2D
## 螢幕微震（Phase 2 打擊感）。
## 掛在 Main/Camera2D；訂閱 EventBus.screen_shake_requested，以隨機 offset 衰減抖動。
## 抖動幅度以原生 1080p 邏輯像素為單位（原 480x270 值 ×4）。

const DECAY_PER_SECOND: float = 136.0

var _strength: float = 0.0

func _ready() -> void:
	EventBus.screen_shake_requested.connect(_on_shake_requested)

func _on_shake_requested(strength: float) -> void:
	# Phase 10：套用系統設定的螢幕震動倍率（0% 時完全停用）。
	var scale: float = SettingsManager.get_screen_shake_scale()
	if scale <= 0.001:
		return
	_strength = maxf(_strength, strength * scale)

func _process(delta: float) -> void:
	if _strength <= 0.2:
		if offset != Vector2.ZERO:
			offset = Vector2.ZERO
		return
	offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _strength
	_strength = maxf(_strength - DECAY_PER_SECOND * delta, 0.0)
