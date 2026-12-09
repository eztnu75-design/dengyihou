extends Node
## 剧情状态（骨架）—— autoload 名 StoryState
##
## 章节流程的「记忆」：分支选择、已触发的关键节拍、章节完成标记等都记在这里，
## 供场景导演脚本（如 street.gd）与对话文件读写，并随存档字典出入
## （SaveSystem.build_save_data 的 "flags" 字段，兑现了 save_system.gd 里
## TODO(save) 预留的 dialogue_flags）。
##
## 用法范式：
## - 场景/系统侧：StoryState.set_flag("ch1_branch", "A") / get_flag("ch1_done", false)
## - 对话侧：文件顶部加 `using StoryState` 后，条件与 mutation 里可直接读写，
##   如 [if StoryState.get_flag("ch1_branch") == "A" /]、do StoryState.set_flag(...)
##
## 开新周目（SaveSystem.start_new_game）时统一 reset_flags()：故事重开，标记不继承；
## 只有属性按设计定案决定是否继承（见 StatsSystem / SaveSystem）。

## 旗标写入且值发生变化时发出（FIX13）：回合制 round_hub 据此对主线
## 目标派生输入旗标做即时刷新兜底；其余监听者无。apply_dict 整表
## 恢复不逐个发（读档后由恢复方统一刷新）。
signal flag_changed(key: String, value: Variant)

var _flags: Dictionary = {}


func set_flag(key: String, value: Variant) -> void:
	var changed: bool = not _flags.has(key) or _flags[key] != value
	_flags[key] = value
	if changed:
		flag_changed.emit(key, value)


func get_flag(key: String, default_value: Variant = null) -> Variant:
	return _flags.get(key, default_value)


func has_flag(key: String) -> bool:
	return _flags.has(key)


func reset_flags() -> void:
	_flags.clear()


# --- 存档衔接：以普通字典进出，供 SaveSystem 组装/恢复存档数据 ---

func to_dict() -> Dictionary:
	return _flags.duplicate()


func apply_dict(data: Dictionary) -> void:
	_flags = data.duplicate()
