extends Node
## 属性系统（骨架）—— autoload 名 StatsSystem
##
## 设计定案（2026-12-01，见游戏设计空间文档「属性系统」）：
## - 四维属性：察言 / 开口 / 奔波 / 积蓄；G1 起另有成长三维
##   （魅力 charm / 智力 intellect / 心智 mind）独立账本，见下方常量注。
## - 成长为混合制：开局一笔可自由分配点数（见 scenes/stat_allocate.tscn），
##   游戏中靠选择与行为增加（add_stat）。
## - 解锁为软门槛：属性达标只是在对话里「多给一个选项」，不达标不锁原路径；
##   对话侧用 Dialogue Manager 条件回应实现（见 dialogue/chapter1.dialogue），
##   不达标时该选项根本不出现。对话文件顶部 `using StatsSystem` 后，
##   可直接用四维中文名写条件，如 [if 察言 >= 3]（下方同名只读属性即为此暴露）。
## - 二周目继承属性重开：衔接在 SaveSystem.start_new_game(keep_stats)。
## - 护栏：属性只影响支线与选项，不改主线结局（结局逻辑不在本骨架范围内）。
##
## TODO(数值): ALLOCATION_POOL / STAT_MAX 均为占位数值，待数值细化时再定，
##             开局池与各章增量、继承比例都还没拍板，不要当成定案。

signal stats_changed
## 单维实际增减信号（G1 浮字通道专用）：只由 add_stat 在值真的
## 变化时发出；分配/读档/重置走各自路径，不经此信号伪造增量。
signal stat_delta(stat_id: String, delta: int, new_value: int)

## 开局分配四维（底子账本）：分配池与 NG+ 继承只认这四维。
const STAT_IDS: Array[String] = ["察言", "开口", "奔波", "积蓄"]
## 成长三维（G1 独立账本）：键名用英文（设计稿 §6.3 定版），钳制
## 同为 [0,10]，但不进分配池、NG+ 不继承、结局结算与回响池不读。
const GROWTH_STAT_IDS: Array[String] = ["charm", "intellect", "mind"]
const GROWTH_STAT_NAMES: Dictionary = {
	"charm": "魅力", "intellect": "智力", "mind": "心智",
}
const ALL_STAT_IDS: Array[String] = [
	"察言", "开口", "奔波", "积蓄", "charm", "intellect", "mind",
]
const ALLOCATION_POOL: int = 10 # TODO(数值): 开局可分配点数，占位待调
const STAT_MAX: int = 10 # TODO(数值): 单维上限，占位待调
const STAT_MIN: int = 0

var _stats: Dictionary = {}


func _init() -> void:
	for id: String in ALL_STAT_IDS:
		_stats[id] = 0


# --- 对话表达式暴露：Dialogue Manager 条件里直接用中文维名（只读，写入走接口） ---

var 察言: int:
	get:
		return get_stat("察言")

var 开口: int:
	get:
		return get_stat("开口")

var 奔波: int:
	get:
		return get_stat("奔波")

var 积蓄: int:
	get:
		return get_stat("积蓄")

var charm: int:
	get:
		return get_stat("charm")

var intellect: int:
	get:
		return get_stat("intellect")

var mind: int:
	get:
		return get_stat("mind")


# --- 基础接口 ---

func get_stat(stat_id: String) -> int:
	return int(_stats.get(stat_id, 0))


func set_stat(stat_id: String, value: int) -> void:
	if not _stats.has(stat_id):
		push_warning("StatsSystem.set_stat: 未知属性 \"%s\"，已忽略" % stat_id)
		return
	var clamped: int = clampi(value, STAT_MIN, STAT_MAX)
	if int(_stats[stat_id]) != clamped:
		_stats[stat_id] = clamped
		stats_changed.emit()


func add_stat(stat_id: String, delta: int) -> int:
	var before: int = get_stat(stat_id)
	set_stat(stat_id, before + delta)
	var actual: int = get_stat(stat_id) - before
	if actual != 0:
		stat_delta.emit(stat_id, actual, get_stat(stat_id))
	return get_stat(stat_id)


## 显示名（呈现层共用）：四维键名即显示名，成长三维走映射表。
func display_name(stat_id: String) -> String:
	return String(GROWTH_STAT_NAMES.get(stat_id, stat_id))


## 门槛邻近小点（G4，成长设计稿 §9.2-5）：某维当前值的档位后缀——
## ≥3 一个搪瓷蓝点（呈现层以文本点呈现）、≥5 两个，<3 无。只读数值
## 与阈值常量（3/5），不读任何对话条件与门槛落点表；不显示「还差
## N 点」、不预告落点。顶栏属性条与暂停属性面共用此一处口径。
func gate_dot_suffix(stat_id: String) -> String:
	var v: int = get_stat(stat_id)
	if v >= 5:
		return "··"
	if v >= 3:
		return "·"
	return ""


func reset_stats() -> void:
	var changed: bool = false
	for id: String in ALL_STAT_IDS:
		if int(_stats[id]) != 0:
			_stats[id] = 0
			changed = true
	if changed:
		stats_changed.emit()


## 只清成长三维（NG+ 口径，设计稿 §0.5）：四维底子原样保留，
## 魅力/智力/心智恒归 0——后天心性每局重新长。
func reset_growth_stats() -> void:
	var changed: bool = false
	for id: String in GROWTH_STAT_IDS:
		if int(_stats[id]) != 0:
			_stats[id] = 0
			changed = true
	if changed:
		stats_changed.emit()


func total_allocated() -> int:
	var total: int = 0
	for id: String in STAT_IDS:
		total += int(_stats[id])
	return total


# --- 存档衔接：以普通字典进出，供 SaveSystem 组装/恢复存档数据 ---

func to_dict() -> Dictionary:
	return _stats.duplicate()


func apply_dict(data: Dictionary) -> void:
	# 成长三维为 v3 additive 键：旧档无此三键时缺键默认 0（没练过，
	# 语义安全），既有四维与结算口径逐值不变。
	for id: String in ALL_STAT_IDS:
		_stats[id] = clampi(int(data.get(id, 0)), STAT_MIN, STAT_MAX)
	stats_changed.emit()
