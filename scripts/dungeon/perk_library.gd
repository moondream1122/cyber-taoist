class_name PerkLibrary
extends RefCounted
## 道術天賦資料庫（Phase 4）。共 8 種，其中 6 種為 PROGRESS.md 4.3 指定項目。
## `pick_three()` 依玩家目前疊層過濾掉已滿的天賦，再隨機抽 3 張。

const P_SHIELD_MAX: String = "shield_max_up"
const P_RESONANCE_HALF: String = "resonance_cd_half"
const P_MELEE_RANGE: String = "melee_range_up"
const P_FIRE_RATE: String = "fire_rate_up"
const P_MP_ON_KILL: String = "mp_on_kill"
const P_SHIELD_WAVE: String = "shield_break_wave"
const P_HP_UP: String = "hp_up"
const P_MOVE_SPEED: String = "move_speed_up"

## Phase 8：賽博起卦（改寫系統規則）卦象卡。
const P_HEX_LI_FIRE: String = "hex_li_fire"
const P_HEX_TAIJI_REFLECT: String = "hex_taiji_reflect"
const P_HEX_ARRAY_OVERCLOCK: String = "hex_array_overclock"
const P_HEX_KARMA_WAGER: String = "hex_karma_wager"
const P_HEX_THUNDER_GRAZE: String = "hex_thunder_graze"

## 是否為賽博卦象（改寫規則）卡。
static func is_hexagram(perk_id: String) -> bool:
	return perk_id.begins_with("hex_")

static func build_all() -> Array[PerkData]:
	var list: Array[PerkData] = []
	list.append(_make(P_SHIELD_MAX, "護體金光・擴充",
		"護體金光上限 +2，並立即回滿。", Color("#FFD84A"), 3))
	list.append(_make(P_RESONANCE_HALF, "結印加速",
		"雙武結印的全域冷卻時間減半（6 秒 → 3 秒）。", Color("#B44BFF"), 2))
	list.append(_make(P_MELEE_RANGE, "桃木劍・延伸",
		"所有近戰武器的揮擊範圍 +40%。", Color("#C77DFF"), 2))
	list.append(_make(P_FIRE_RATE, "電子符・過載",
		"所有遠程武器的射速 +20%（發射間隔縮短）。", Color("#FF5A1F"), 3))
	list.append(_make(P_MP_ON_KILL, "殺伐回靈",
		"每擊殺一名妖魔回復 4 點靈力。", Color("#3CE8B8"), 3))
	list.append(_make(P_SHIELD_WAVE, "破盾・清屏衝擊波",
		"護體金光被打穿的瞬間釋放衝擊波：清除周圍敵彈並造成範圍傷害。",
		Color("#00F0FF"), 1))
	list.append(_make(P_HP_UP, "陽壽・延命",
		"陽壽上限 +1，並立即回復 1 點。", Color("#FF3B6B"), 3))
	list.append(_make(P_MOVE_SPEED, "疾行符",
		"移動速度 +12%。", Color("#8BF7D0"), 2))

	# --- Phase 8：賽博起卦（改寫樓層規則）— 全部唯一（max_stack = 1） ---
	list.append(_make(P_HEX_LI_FIRE, "離火劫・過載連爆",
		"[改寫規則] 戰鬥房過載電池桶 +2 且爆炸範圍擴大；所有妖魔死亡時引爆離火清彈傷敵。",
		Color("#FF5500"), 1))
	list.append(_make(P_HEX_TAIJI_REFLECT, "太極逆轉・以彼之道",
		"[改寫規則] 摺扇與電子符陣反彈的敵彈傷害 ×3 且提速；擦彈感應充能效率 +60%。",
		Color("#FFE600"), 1))
	list.append(_make(P_HEX_ARRAY_OVERCLOCK, "八卦超頻・極速佈陣",
		"[改寫規則] 飛釘耗靈減半（3 MP）、雷索／結界／收陣傷害 +45%，收陣時陣心追加天雷轟擊並殘留 1 枚免費起手釘。",
		Color("#00F0FF"), 1))
	list.append(_make(P_HEX_KARMA_WAGER, "功德抵押・逆天改命",
		"[改寫規則] 陽壽上限鎖定為 2（高危），換取全傷害 +60%、射速 +25%、銅錢掉落雙倍！",
		Color("#FF0055"), 1))
	list.append(_make(P_HEX_THUNDER_GRAZE, "九霄感應・擦彈天雷",
		"[改寫規則] 擦彈感應範圍 +30%，且每次擦彈有 40% 機率劈出追蹤閃電反擊妖魔。",
		Color("#B44BFF"), 1))
	return list

static func find_by_id(perk_id: String) -> PerkData:
	for perk: PerkData in build_all():
		if perk.id == perk_id:
			return perk
	return null

## 依目前疊層抽 3 張（已滿層的天賦不會出現；若可用天賦不足 3 種則允許重複）。
## Phase 8：抽出候選池後拆成「賽博卦象」與「普通天賦」兩池各自洗牌；
## 只要卦象池非空，第 1 張保證為卦象（最多 1 卦象 ＋ 2 普通，普通不足再由卦象補齊），
## 讓每次換層都有改寫樓層規則的戰術抉擇。
static func pick_three(stacks: Dictionary, rng: RandomNumberGenerator = null) -> Array[PerkData]:
	var all: Array[PerkData] = build_all()
	var hex_pool: Array[PerkData] = []
	var normal_pool: Array[PerkData] = []
	for perk: PerkData in all:
		if perk.is_maxed(int(stacks.get(perk.id, 0))):
			continue
		if is_hexagram(perk.id):
			hex_pool.append(perk)
		else:
			normal_pool.append(perk)

	_shuffle(hex_pool, rng)
	_shuffle(normal_pool, rng)

	var result: Array[PerkData] = []
	if not hex_pool.is_empty():
		result.append(hex_pool[0])
		for i: int in range(mini(2, normal_pool.size())):
			result.append(normal_pool[i])
		# 普通天賦不足時，由剩餘卦象補齊（仍以第 1 張為卦象）。
		var hex_index: int = 1
		while result.size() < 3 and hex_index < hex_pool.size():
			result.append(hex_pool[hex_index])
			hex_index += 1
		if result.size() >= 3:
			return result

	# 卦象池為空（或候選不足）→ 從完整候選池補齊，仍不足 3 種才允許重複。
	var pool: Array[PerkData] = []
	pool.append_array(hex_pool)
	pool.append_array(normal_pool)
	_shuffle(pool, rng)
	for perk: PerkData in pool:
		if result.size() >= 3:
			break
		if not result.has(perk):
			result.append(perk)

	if result.size() < 3:
		for perk: PerkData in all:
			if result.size() >= 3:
				break
			if not result.has(perk):
				result.append(perk)

	while result.size() < 3 and not all.is_empty():
		result.append(all[result.size() % all.size()])
	return result

## Phase 11：過關「煉器爐」前的起卦三選一——只從尚未持有的 `hex_*` 卦象抽最多 3 張；
## 5 卦全持有時回傳空陣列（由呼叫端直接進煉器爐）。
static func pick_three_hexagrams(stacks: Dictionary, rng: RandomNumberGenerator = null) -> Array[PerkData]:
	var pool: Array[PerkData] = []
	for perk: PerkData in build_all():
		if not is_hexagram(perk.id):
			continue
		if perk.is_maxed(int(stacks.get(perk.id, 0))):
			continue
		pool.append(perk)
	_shuffle(pool, rng)
	var result: Array[PerkData] = []
	for i: int in range(mini(3, pool.size())):
		result.append(pool[i])
	return result

## Fisher–Yates 洗牌（就地）。
static func _shuffle(list: Array[PerkData], rng: RandomNumberGenerator = null) -> void:
	for i: int in range(list.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i) if rng != null else randi_range(0, i)
		var tmp: PerkData = list[i]
		list[i] = list[j]
		list[j] = tmp

static func _make(perk_id: String, perk_name: String, description: String,
		accent: Color, max_stack: int) -> PerkData:
	var perk: PerkData = PerkData.new()
	perk.id = perk_id
	perk.perk_name = perk_name
	perk.description = description
	perk.accent = accent
	perk.max_stack = max_stack
	return perk
