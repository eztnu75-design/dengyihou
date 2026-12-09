extends Node
## 存档系统 —— autoload 名 SaveSystem
##
## 落盘格式：JSON。选 JSON 的理由：存档数据结构本身就是嵌套字典
## （build_save_data / apply_save_data 出入），JSON 与之天然对应、无需逐字段映射；
## 且文本可读，调试时能直接打开存档文件核对内容（ConfigFile 是 INI 式分节，
## 嵌套字典要手工拆节，反而不顺手）。
##
## 落盘位置：user://saves/slot_{n}.json（n = 0..SLOT_COUNT-1）。
## user:// 的实际磁盘路径由 Godot 按项目名映射，本机为
## ~/.local/share/godot/app_userdata/等以后/saves/。
##
## 写入策略：原子化——先写 slot_{n}.json.tmp，写完关闭后再改名为正式文件；
## 改名前把上一份正式档轮换为 slot_{n}.json.bak（QA1 修复：原实现是
## 「先删正式档再改名」，删与改名之间被杀进程会丢整份存档且 .tmp 不被
## 读取，等于存档凭空消失；有了 .bak 后任何中断点都至少留一份完整档）。
## 读取策略：正式档缺失/解析失败时回退读 .bak；两者都不可用才算无存档。
## 文件缺失、JSON 解析失败、内容不是字典、或 stats/flags 字段类型被
## 改坏（QA1 修复：原实现只验顶层是字典，类型损坏的档会一路流进
## apply 引发运行时错误），一律安全失败（load_game 返回 false、
## has_save 返回 false），只打警告不崩进程。
##
## 存档数据结构（build_save_data / apply_save_data 出入的字典，落盘时另加
## version / slot / saved_at 三个元数据字段，apply 时忽略）：
## {
##   "stats":         { "察言": int, "开口": int, "奔波": int, "积蓄": int,
##                      "charm": int, "intellect": int, "mind": int },  # 见 StatsSystem；
##                      # 成长三维为 G1 additive 键，旧 v3 档缺键默认 0
##   "flags":         { ... },  # 剧情标记（分支/章节完成等），见 StoryState
##   "run_count":     int,   # 第几周目（1 = 一周目）
##   "new_game_plus": bool,  # 本周目是否为继承属性的二周目+
##   "current_chapter": int, # 章节入口（S2）：继续游戏时应进入的章节，1 = 第一章。
##                           # 章节完成时由导演脚本推进（第一章完 → 2，第二章完 → 3）；
##                           # 场景级状态（节拍/位置）仍不存档，「继续」是从该章开头重进街景。
##                           # R1 起保留为章节制共存字段，回合制不读。
##   "period":        int,   # 回合制时期（R1，v3 起）：1 高三 / 2 毕业暑假 / 3 大学与毕业后
##   "current_round": int,   # 回合制当前回合（R1，v3 起）：1..30，回合结束落盘时为下一回合
##   "stamina":       int,   # 回合制体力（R1，v3 起）：落盘口径为回合边界值（G2 起恒 stamina_max，上限 100 时与旧口径逐值相同）
##   "stamina_max":   int,   # 体力上限（G2，v3 additive）：缺键默认 100；train_count_p1..p3 为逐期训练次数（缺键 0）
##   "region":        String,# 回合制当前地区（R1，v3 起）：下一回合的起始地区
##   "round_flags":   { ... }, # 回合制回合内进度（R1，v3 起），见 RoundSystem
## }
##
## 旧档迁移：v1 存档没有 current_chapter 字段，apply / 窥档时按完成标记推导
## （ch5_done → 6，ch4_done → 5，ch3_done → 4，ch2_done → 3，ch1_done → 2，
## 否则 1），见 chapter_from_data()。
##
## Legacy 规则（R1，方案第七节写死）：版本 <3 的存档一律 legacy，不自动迁移：
## - 旧通关档（flags.game_completed）：标题画面可只读回看回响清单
##   （load_legacy_for_view 只应用 stats / flags / run_count，不应用回合与
##   章节状态），可经 begin_legacy_ngplus() 继承属性与周目开 NG+；
## - 旧未通关档：标题画面置灰「继续」并提示新开一周目；
## - legacy 档永不删除；save_game 拒绝覆盖 legacy 槽位（返回 false，
##   last_save_status = SAVE_LEGACY_SLOT，UI 据此在小结卡上呈现状态行）；
## - load_game / apply_save_data 拒绝应用 legacy 数据（状态保持不变）。
##
## 二周目衔接（设计定案 2026-12-01）：start_new_game(keep_stats = true) 继承当前
## StatsSystem 属性重开并累加 run_count；keep_stats = false 则属性归零、周目重置为 1。

signal save_completed(slot: int)
signal load_completed(slot: int)

const SLOT_COUNT: int = 3
const SAVE_DIR: String = "user://saves"
const SAVE_VERSION: int = 3

## save_game 的结果码（见 last_save_status）。
const SAVE_OK: int = 0
const SAVE_INVALID_SLOT: int = 1
const SAVE_LEGACY_SLOT: int = 2
const SAVE_IO_ERROR: int = 3

## 当前周目数（内存态，随存档字典出入）。
var run_count: int = 1
## 本周目是否为继承属性的二周目+（内存态，同上）。
var new_game_plus: bool = false
## 章节入口（内存态，随存档字典出入）：继续游戏时应进入的章节，1 = 第一章。
## 章节完成时由导演脚本经 set_current_chapter() 推进；开新周目时重置为 1。
var current_chapter: int = 1
## 最近一次 save_game 的结果码（SAVE_* 常量）。回合结束自动存档被 legacy
## 槽位拒绝时，回合导演读它在小结卡上呈现状态行（方案第七节）。
var last_save_status: int = SAVE_OK
## 属性分配确认后的去向（标题画面在进分配前设置）："chapter" = 章节制
## 第一章（旧流程与既有测试的默认）；"round" = 回合制街景（R1 新主入口）。
var next_after_allocate: String = "chapter"


## 推进章节入口（章节完成时由导演脚本调用，值小于 1 时按 1 计）。
func set_current_chapter(chapter: int) -> void:
	current_chapter = maxi(1, chapter)


## 从存档字典推导章节入口：有 current_chapter 字段用它；旧版存档（v1）
## 没有该字段时按章节完成标记推导（ch4_done → 5，ch3_done → 4，ch2_done → 3，
## ch1_done → 2，否则 1）。供 apply_save_data 与标题画面窥档路由共用，推导口径只此一处。
static func chapter_from_data(data: Dictionary) -> int:
	if data.has("current_chapter"):
		return maxi(1, int(data.get("current_chapter", 1)))
	var flags: Dictionary = data.get("flags", {})
	if bool(flags.get("ch5_done", false)):
		return 6
	if bool(flags.get("ch4_done", false)):
		return 5
	if bool(flags.get("ch3_done", false)):
		return 4
	if bool(flags.get("ch2_done", false)):
		return 3
	if bool(flags.get("ch1_done", false)):
		return 2
	return 1


## Legacy 判断（R1 写死）：无 version 字段或 version < SAVE_VERSION 一律 legacy。
static func is_legacy_data(data: Dictionary) -> bool:
	return int(data.get("version", 1)) < SAVE_VERSION


## 从存档字典读回合号：v3 档用 current_round 字段；legacy 档无回合概念，
## 返回 0（标题画面据此分流，不把 legacy 档当回合档恢复）。
static func round_from_data(data: Dictionary) -> int:
	if is_legacy_data(data):
		return 0
	return clampi(int(data.get("current_round", 1)), 1, 30)


## 开新周目并返回其初始存档数据。keep_stats = true 即二周目：继承属性、周目 +1。
func start_new_game(keep_stats: bool) -> Dictionary:
	if keep_stats:
		run_count += 1
		new_game_plus = true
		# 成长三维不进底子（成长设计稿 §0.5）：四维全额继承的同时，
		# 魅力/智力/心智恒归 0，每局重新长。
		StatsSystem.reset_growth_stats()
	else:
		run_count = 1
		new_game_plus = false
		StatsSystem.reset_stats()
	# 章节入口回到第一章（故事重开）；剧情标记不继承（只有属性按 keep_stats 决定是否继承）。
	current_chapter = 1
	StoryState.reset_flags()
	# 回合状态同步复位（R1）：时期一、回合 1、体力 100、老街。
	RoundSystem.reset_for_new_game()
	return build_save_data()


## 组装当前全局状态为存档字典（落盘与测试共用同一出口，避免结构两处维护）。
## 回合字段从 RoundSystem 取（R1）；章节流程不驱动 RoundSystem，其写出的档
## 回合字段为默认值——两种入口各自续档，勿混用（README 回合制框架节）。
func build_save_data() -> Dictionary:
	var data: Dictionary = {
		"stats": StatsSystem.to_dict(),
		"flags": StoryState.to_dict(),
		"run_count": run_count,
		"new_game_plus": new_game_plus,
		"current_chapter": current_chapter,
	}
	data.merge(RoundSystem.to_dict())
	return data


## 把存档字典写回各系统（读档恢复的统一入口）。
## 恢复范围：四维属性、剧情标记 flags、周目计数、章节入口 current_chapter、
## 回合状态（RoundSystem：时期/回合/体力/地区/回合内进度）。
## 场景级状态（节拍阶段/玩家位置）不在存档内：章节制「继续」从该章开头
## 重进街景；回合制「继续」回到回合开始（落盘口径即回合边界）。
## Legacy 数据（版本 <3）拒绝应用、状态保持不变（方案第七节）；
## 回看/继承走 load_legacy_for_view / begin_legacy_ngplus 专用入口。
func apply_save_data(data: Dictionary) -> void:
	if is_legacy_data(data):
		push_warning("SaveSystem.apply_save_data: legacy 存档不自动迁移，已忽略")
		return
	StatsSystem.apply_dict(data.get("stats", {}))
	StoryState.apply_dict(data.get("flags", {}))
	run_count = int(data.get("run_count", 1))
	new_game_plus = bool(data.get("new_game_plus", false))
	current_chapter = chapter_from_data(data)
	RoundSystem.apply_dict(data)


## Legacy 只读回看（方案第七节）：只应用 stats / flags / run_count /
## new_game_plus，供标题画面打开回响清单；不应用回合与章节状态。
## 非 legacy 数据返回 false（那种档走 load_game）。
func load_legacy_for_view(slot: int) -> bool:
	var data: Variant = _read_save_file(slot)
	if data == null or not is_legacy_data(data):
		return false
	StatsSystem.apply_dict(data.get("stats", {}))
	StoryState.apply_dict(data.get("flags", {}))
	run_count = int(data.get("run_count", 1))
	new_game_plus = bool(data.get("new_game_plus", false))
	return true


## Legacy 通关档继承开 NG+（方案第七节）：取旧档的属性与周目数，
## 按 start_new_game(keep_stats = true) 语义开新周目（旗标清空、回合复位）。
## 非 legacy 或未通关返回 false，不动任何状态。
func begin_legacy_ngplus(slot: int) -> bool:
	var data: Variant = _read_save_file(slot)
	if data == null or not is_legacy_data(data):
		return false
	var flags: Dictionary = data.get("flags", {})
	if not bool(flags.get("game_completed", false)):
		return false
	StatsSystem.apply_dict(data.get("stats", {}))
	run_count = int(data.get("run_count", 1))
	start_new_game(true)
	return true


# --- 落盘接口 ---

## 槽位文件是否有「存在且可解析」的存档。损坏文件按无存档处理，
## 与 load_game 的安全失败口径一致。
func has_save(slot: int) -> bool:
	return _read_save_file(slot) != null


## 把当前全局状态写入槽位（原子化：临时文件 + 改名）。成功返回 true。
## 目标槽位是 legacy 档时拒绝覆盖（方案第七节：旧档不删不覆盖），返回 false
## 且 last_save_status = SAVE_LEGACY_SLOT，原文件保持不动。
func save_game(slot: int) -> bool:
	if not _is_valid_slot(slot):
		push_warning("SaveSystem.save_game: 槽位 %d 超出范围 0..%d，已忽略" % [slot, SLOT_COUNT - 1])
		last_save_status = SAVE_INVALID_SLOT
		return false
	var existing: Variant = _read_save_file(slot)
	if existing != null and is_legacy_data(existing):
		push_warning("SaveSystem.save_game: 槽位 %d 是 legacy 存档，拒绝覆盖" % slot)
		last_save_status = SAVE_LEGACY_SLOT
		return false
	var err: int = DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	if err != OK:
		push_warning("SaveSystem.save_game: 无法创建存档目录 %s（错误 %d）" % [SAVE_DIR, err])
		last_save_status = SAVE_IO_ERROR
		return false
	var data: Dictionary = build_save_data()
	data["version"] = SAVE_VERSION
	data["slot"] = slot
	data["saved_at"] = int(Time.get_unix_time_from_system())
	var tmp_path: String = _slot_path(slot) + ".tmp"
	var file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_warning("SaveSystem.save_game: 无法打开临时文件 %s（错误 %d）" % [tmp_path, FileAccess.get_open_error()])
		last_save_status = SAVE_IO_ERROR
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	# 改名覆盖正式文件：DirAccess.rename 对已存在的目标在各平台行为不一。
	# 先把旧正式档轮换成 .bak（上一份完整档的保险），再改名 .tmp 为正式档：
	# 任一步被打断，正式档或 .bak 至少有一份完整档可读（QA1）。
	var dir: DirAccess = DirAccess.open(SAVE_DIR)
	if dir == null:
		push_warning("SaveSystem.save_game: 无法打开存档目录 %s" % SAVE_DIR)
		last_save_status = SAVE_IO_ERROR
		return false
	var final_name: String = _slot_file_name(slot)
	var bak_name: String = final_name + ".bak"
	if dir.file_exists(final_name):
		if dir.file_exists(bak_name):
			dir.remove(bak_name)
		dir.rename(final_name, bak_name)
	err = dir.rename(_slot_file_name(slot) + ".tmp", final_name)
	if err != OK:
		push_warning("SaveSystem.save_game: 临时文件改名失败（错误 %d）" % err)
		last_save_status = SAVE_IO_ERROR
		return false
	save_completed.emit(slot)
	last_save_status = SAVE_OK
	return true


## 回合制自动存档专用（QA1 修复）：回合档固定写槽位 0，但槽位 0 被
## legacy 档占用时 save_game(0) 会永远拒绝，整局回合进度无处落盘。
## autosave 改为：用第一个「空槽或非 legacy 槽」，返回实际写入的槽位；
## 三槽全是 legacy 时返回 -1（last_save_status = SAVE_LEGACY_SLOT）。
## 章节制导演仍走 save_game(0)，语义不变。
func save_game_autosave() -> int:
	for slot: int in SLOT_COUNT:
		var existing: Variant = _read_save_file(slot)
		if existing != null and is_legacy_data(existing):
			continue
		if save_game(slot):
			return slot
		return -1
	last_save_status = SAVE_LEGACY_SLOT
	return -1


## 读回槽位存档并 apply 到各系统。文件缺失/损坏时安全失败，返回 false。
## Legacy 档拒绝应用（方案第七节）：回看走 load_legacy_for_view，
## 继承走 begin_legacy_ngplus。
## 非 legacy 档还须带齐字典类型的 stats 与 flags（QA1）：字段缺失的
## 半截档按损坏处理，不让它流进 apply。
func load_game(slot: int) -> bool:
	var data: Variant = _read_save_file(slot)
	if data == null:
		push_warning("SaveSystem.load_game: 槽位 %d 无可用存档（缺失或损坏）" % slot)
		return false
	if is_legacy_data(data):
		push_warning("SaveSystem.load_game: 槽位 %d 是 legacy 存档，不自动迁移，已拒绝" % slot)
		return false
	if typeof(data.get("stats")) != TYPE_DICTIONARY or typeof(data.get("flags")) != TYPE_DICTIONARY:
		push_warning("SaveSystem.load_game: 槽位 %d 存档字段不完整（stats/flags 缺失或类型错误），按损坏处理" % slot)
		return false
	apply_save_data(data)
	load_completed.emit(slot)
	return true


## 只读窥档：返回槽位存档的解析字典（不 apply、不改任何系统状态）；
## 无档/损坏返回空字典。标题画面用它决定「开始/继续」进哪一章。
func read_save_data(slot: int) -> Dictionary:
	var data: Variant = _read_save_file(slot)
	if data == null:
		return {}
	return data


## 删除槽位存档：正式档、.bak 备份与 .tmp 残留一并清除（QA1：读取会
## 回退 .bak，只删正式档会让已删的档从 .bak「复活」）。正式档不存在
## 时返回 false（与原口径一致），但残留文件仍会被清掉。
func delete_save(slot: int) -> bool:
	if not _is_valid_slot(slot):
		push_warning("SaveSystem.delete_save: 槽位 %d 超出范围 0..%d，已忽略" % [slot, SLOT_COUNT - 1])
		return false
	var dir: DirAccess = DirAccess.open(SAVE_DIR)
	if dir == null:
		return false
	var final_name: String = _slot_file_name(slot)
	for extra: String in [final_name + ".bak", final_name + ".tmp"]:
		if dir.file_exists(extra):
			dir.remove(extra)
	if not dir.file_exists(final_name):
		return false
	return dir.remove(final_name) == OK


## 最近写入的可用存档槽位（按文件修改时间）；没有任何存档时返回 -1。
## 标题画面「继续」用它决定读哪个槽。
func latest_save_slot() -> int:
	var best_slot: int = -1
	var best_time: int = -1
	for slot: int in SLOT_COUNT:
		if has_save(slot):
			# 正式档缺失、靠 .bak 回退读到的槽位按 .bak 的修改时间计。
			var path: String = _slot_path(slot)
			if not FileAccess.file_exists(path):
				path += ".bak"
			var modified: int = int(FileAccess.get_modified_time(path))
			if modified > best_time:
				best_time = modified
				best_slot = slot
	return best_slot


# --- 内部 ---

func _is_valid_slot(slot: int) -> bool:
	return slot >= 0 and slot < SLOT_COUNT


func _slot_file_name(slot: int) -> String:
	return "slot_%d.json" % slot


func _slot_path(slot: int) -> String:
	return "%s/%s" % [SAVE_DIR, _slot_file_name(slot)]


## 读取并解析槽位文件：先读正式档，缺失/损坏时回退上一份完整档 .bak
## （QA1）；任何异常（越界/缺失/打不开/解析失败/不是字典/关键字段
## 类型损坏）都返回 null。
func _read_save_file(slot: int) -> Variant:
	if not _is_valid_slot(slot):
		return null
	var parsed: Variant = _parse_save_file(_slot_path(slot))
	if parsed != null:
		return parsed
	return _parse_save_file(_slot_path(slot) + ".bak")


## 解析单个存档文件并做结构校验：顶层必须是字典；stats / flags 若
## 存在必须是字典（被改成数组/字符串的档按损坏处理，QA1）。字段缺失
## 不在此拒绝（legacy 档与窥档要容忍），由 load_game 对非 legacy 档
## 做完整性要求。
func _parse_save_file(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	if parsed.has("stats") and typeof(parsed.get("stats")) != TYPE_DICTIONARY:
		return null
	if parsed.has("flags") and typeof(parsed.get("flags")) != TYPE_DICTIONARY:
		return null
	return parsed
