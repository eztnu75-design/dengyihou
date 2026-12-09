extends Node
## 音频导演 —— autoload 名 AudioDirector（P8「音效接入」，2026-12-01）。
##
## 依据：files/《等以后-音效设计方案-2026-12-01.md》第六节。总线分层
## Master → BGM / Ambience / SFX（default_bus_layout.tres）；P5 的
## GameUI.volume 只驱动 Master，本类不碰总音量（语义不变、旧设置档兼容）。
##
## MUS1c（2026-12-04 配乐接入）：BGM 改轨道制——主题 A 钢琴版为本体，
## 五个场景变体（老街清晨/学校/医院/夜晚/结局）由同一主题派生（谱与
## 映射见 files/等以后-配乐候选说明-2026-12-04.md MUS1b 节）。P8 的
## 程序化占位 BGM（bgm_theme_p1/p3）退役：文件与 STREAMS 条目保留作
## 回退路径，但无任何轨道再指向它们（MUS 组断言落锁）。
##
## 持有：BGM 交叉淡化双播放器、环境主床交叉淡化双播放器、叠层双播放器
## （远景人声/油锅/风垫）、SFX 池 6、打字声专用播放器 1。切换一律
## 2–3s 交叉淡化，禁止硬切（标题首次进入 1s 淡入）。
##
## 静默点（设计总口径 3，写死在本类与挂点注释里，防后人顺手加音）：
## ① 手机「已读」回执出现之后不配任何声音——挂点在 phone_ui/phone_skin，
##    回执段落落下时显式不调 play_sfx；
## ② 回响清单页全静默：enter_silence() 把 BGM 与环境床淡出至停，
##    清单页不播任何音效；
## ③ 刹车片节拍不配专属音效（不煽情、不做事故声）——三章链的摩托点火
##    只挂在 meet 节拍开场（兄弟显摆），刹车片选项段内无任何 SFX 调用。
##
## 调用日志（sfx_log / state_log）：只记名字与请求，供 P8 断言以
## 「日志为空/无新增」验证静默点与防泄漏；不记时间戳、不落盘。

## 资源路径表（文件名与设计清单一一对应）。
const STREAMS: Dictionary = {
	# P8 占位 BGM（MUS1c 退役，保留文件与条目作回退，无轨道指向）。
	"bgm_theme_p1": "res://assets/audio/bgm_theme_p1.ogg",
	"bgm_theme_p3": "res://assets/audio/bgm_theme_p3.ogg",
	# MUS1c 正式配乐：主题 A + 五变体（源 files/music-trials 与
	# files/music-scenes，入库改名 bgm_ 前缀）。
	"bgm_theme_a": "res://assets/audio/bgm_theme_a.ogg",
	"bgm_street_morning": "res://assets/audio/bgm_street_morning.ogg",
	"bgm_school": "res://assets/audio/bgm_school.ogg",
	"bgm_hospital": "res://assets/audio/bgm_hospital.ogg",
	"bgm_night": "res://assets/audio/bgm_night.ogg",
	"bgm_ending": "res://assets/audio/bgm_ending.ogg",
	"amb_morning": "res://assets/audio/amb_morning.ogg",
	"amb_market": "res://assets/audio/amb_market.ogg",
	"amb_sizzle": "res://assets/audio/amb_sizzle.ogg",
	"amb_wind": "res://assets/audio/amb_wind.ogg",
	"amb_street_quiet": "res://assets/audio/amb_street_quiet.ogg",
	"amb_schoolyard": "res://assets/audio/amb_schoolyard.ogg",
	"amb_hospital": "res://assets/audio/amb_hospital.ogg",
	"amb_station": "res://assets/audio/amb_station.ogg",
	"amb_clock_room": "res://assets/audio/amb_clock_room.ogg",
	"amb_motorcycle_idle": "res://assets/audio/amb_motorcycle_idle.ogg",
	"sfx_ui_click": "res://assets/audio/sfx_ui_click.ogg",
	"sfx_ui_page": "res://assets/audio/sfx_ui_page.ogg",
	"sfx_save_chime": "res://assets/audio/sfx_save_chime.ogg",
	"sfx_footsteps_soft": "res://assets/audio/sfx_footsteps_soft.ogg",
	"sfx_msg_ding": "res://assets/audio/sfx_msg_ding.ogg",
	"sfx_typing": "res://assets/audio/sfx_typing.ogg",
	"sfx_msg_send": "res://assets/audio/sfx_msg_send.ogg",
	"sfx_phone_ring": "res://assets/audio/sfx_phone_ring.ogg",
	"sfx_shop_order": "res://assets/audio/sfx_shop_order.ogg",
	"sfx_shop_arrive": "res://assets/audio/sfx_shop_arrive.ogg",
	"sfx_train_whistle": "res://assets/audio/sfx_train_whistle.ogg",
	"sfx_school_bell": "res://assets/audio/sfx_school_bell.ogg",
	"sfx_bicycle_bell": "res://assets/audio/sfx_bicycle_bell.ogg",
	"sfx_motorcycle_start": "res://assets/audio/sfx_motorcycle_start.ogg",
}

## 循环资源（床与 BGM）：导入时 .import 已设 loop_mode=1，本类加载后
## 再断言式校正一遍（双保险，防导入参数被编辑器覆盖）。
const LOOP_STREAMS: Array[String] = [
	"bgm_theme_a", "bgm_street_morning", "bgm_school", "bgm_hospital",
	"bgm_night",
	"amb_morning", "amb_market", "amb_sizzle", "amb_wind", "amb_street_quiet",
	"amb_schoolyard", "amb_hospital", "amb_station", "amb_clock_room",
	"amb_motorcycle_idle",
]

## BGM 轨道 → 资源键（MUS1c）。"" 不是轨道键：set_bgm_track("") 表示
## 淡出停。结局版 bgm_ending 不经轨道切换，只走 play_ending() 单次播放。
const BGM_TRACK_STREAMS: Dictionary = {
	"theme": "bgm_theme_a",
	"street": "bgm_street_morning",
	"school": "bgm_school",
	"hospital": "bgm_hospital",
	"night": "bgm_night",
}

## BGM 相对增益（可调常量）：常规轨道 0dB；结局版「极轻入」增益与
## 淡入时长（MUS1b 衔接口径：先静默、后极轻入）。
const BGM_GAIN_DB: float = 0.0
const ENDING_GAIN_DB: float = -12.0
const ENDING_FADE_IN_SECONDS: float = 5.0

## 场景 × 时期 → 环境床映射（设计第三节定版）。键 "place/period"，
## 值 {bed, bed_db, ov_a, ov_a_db, ov_b, ov_b_db}；bed 为 "" 表示
## 「有意静默」（锁定/不可进的组合也显式在表，防新增地区漏配）。
## place 键：street 老街 / alley 巷口 / school 学校 / county 县城简景 /
## hospital 医院 / station 车站 / room 老屋 / city 城里 /
## street_night 章节制三章夜街 / title 标题。
const AMBIENCE_MAP: Dictionary = {
	"street/1": {"bed": "amb_morning", "bed_db": 0.0, "ov_a": "amb_market", "ov_a_db": -3.0, "ov_b": "amb_sizzle", "ov_b_db": -5.0},
	"street/2": {"bed": "amb_market", "bed_db": -2.0, "ov_a": "amb_morning", "ov_a_db": -9.0, "ov_b": "amb_sizzle", "ov_b_db": -7.0},
	# 时期三老街「抽层」：人声层与油锅层抽走，只剩稀疏街面 + 轻风垫。
	"street/3": {"bed": "amb_street_quiet", "bed_db": 0.0, "ov_a": "amb_wind", "ov_a_db": -7.0, "ov_b": "", "ov_b_db": 0.0},
	"alley/1": {"bed": "amb_wind", "bed_db": 0.0, "ov_a": "amb_market", "ov_a_db": -11.0, "ov_b": "", "ov_b_db": 0.0},
	"alley/2": {"bed": "amb_wind", "bed_db": 0.0, "ov_a": "amb_market", "ov_a_db": -11.0, "ov_b": "", "ov_b_db": 0.0},
	"alley/3": {"bed": "amb_wind", "bed_db": 0.0, "ov_a": "amb_street_quiet", "ov_a_db": -8.0, "ov_b": "", "ov_b_db": 0.0},
	"school/1": {"bed": "amb_schoolyard", "bed_db": 0.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	"school/2": {"bed": "", "bed_db": 0.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	"school/3": {"bed": "", "bed_db": 0.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	"county/1": {"bed": "amb_street_quiet", "bed_db": -2.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	"county/2": {"bed": "amb_street_quiet", "bed_db": -2.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	"county/3": {"bed": "", "bed_db": 0.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	"hospital/1": {"bed": "amb_hospital", "bed_db": 0.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	"hospital/2": {"bed": "amb_hospital", "bed_db": 0.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	# 时期三探视再降 2dB（设计第三节医院行注）。
	"hospital/3": {"bed": "amb_hospital", "bed_db": -2.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	"station/1": {"bed": "", "bed_db": 0.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	"station/2": {"bed": "amb_station", "bed_db": 0.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	"station/3": {"bed": "", "bed_db": 0.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	"room/1": {"bed": "", "bed_db": 0.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	"room/2": {"bed": "", "bed_db": 0.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	"room/3": {"bed": "amb_clock_room", "bed_db": 0.0, "ov_a": "amb_wind", "ov_a_db": -10.0, "ov_b": "", "ov_b_db": 0.0},
	"city/1": {"bed": "", "bed_db": 0.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	"city/2": {"bed": "", "bed_db": 0.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	# 城里无专属床：稀疏街面低增益代（设计第七节缺项 1，接受代用）。
	"city/3": {"bed": "amb_street_quiet", "bed_db": -6.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	# 章节制三章夜街：老街行、夜里口径——稀疏街面、无市声油锅。
	"street_night/1": {"bed": "amb_street_quiet", "bed_db": -2.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	"street_night/2": {"bed": "amb_street_quiet", "bed_db": -2.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	"street_night/3": {"bed": "amb_street_quiet", "bed_db": -2.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	"title/1": {"bed": "", "bed_db": 0.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	"title/2": {"bed": "", "bed_db": 0.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
	"title/3": {"bed": "", "bed_db": 0.0, "ov_a": "", "ov_a_db": 0.0, "ov_b": "", "ov_b_db": 0.0},
}

const PLACES: Array[String] = [
	"street", "alley", "school", "county", "hospital",
	"station", "room", "city", "street_night", "title",
]

const FADE_SECONDS: float = 2.5
const SILENT_DB: float = -60.0

var _streams: Dictionary = {} # name -> AudioStreamOggVorbis（已加载）
var _bgm_players: Array[AudioStreamPlayer] = []
var _bgm_front: int = 0
var _amb_players: Array[AudioStreamPlayer] = []
var _amb_front: int = 0
var _ov_a: AudioStreamPlayer
var _ov_b: AudioStreamPlayer
## 叠层当前请求流名（同步记账）：_fade_single 的实际赋流被淡出
## tween 延迟约 1.25s，状态转储/断言以请求口径为准，听感随后收敛。
var _ov_a_name: String = ""
var _ov_b_name: String = ""
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_next: int = 0
var _typing_player: AudioStreamPlayer
## 淡化登记：{tween, owner}——换流时只杀该播放器自己的旧淡化，
## 避免两条淡化同时写同一播放器音量（快速轮切防泄漏口径）。
var _tweens: Array[Dictionary] = []

## 当前请求状态（去重与静默恢复用）。
var current_bgm_track: String = "" # 当前轨道键（"" = 停）；_bgm_requested 区分未请求
var _bgm_requested: bool = false
var current_place: String = ""
var current_period: int = 0
var silenced: bool = false
var _want_bgm_track: String = ""
var _want_place: String = ""
var _want_period: int = 0

## 结局版单次播放（MUS1c）：专用播放器（BGM 总线、不循环）；ending_active
## 为真期间常规换曲/静默都会先取消它（_cancel_ending），防尾声串场。
var _ending_player: AudioStreamPlayer
var ending_active: bool = false
var _ending_token: int = 0

## 调用日志（断言用）：sfx_log 只记 play_sfx 的名字序列；
## state_log 记 bgm/amb/silence 请求序列。
var sfx_log: Array[String] = []
var state_log: Array[String] = []

## 老街车铃点缀计时（设计第五节：45–90s 随机、增益 −6dB）。
var _bell_timer: float = -1.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for i in 2:
		_bgm_players.append(_make_player("BGM"))
		_amb_players.append(_make_player("Ambience"))
	_ov_a = _make_player("Ambience")
	_ov_b = _make_player("Ambience")
	for i in 6:
		_sfx_pool.append(_make_player("SFX"))
	_typing_player = _make_player("SFX")
	_ending_player = _make_player("BGM")
	_typing_player.volume_db = -6.0
	# 存档提示音：与 P5「已保存」提示同一触发点（save_completed 单一信号，
	# 手动 + 自动同源，设计第四节）。
	SaveSystem.save_completed.connect(func(_slot: int) -> void: play_sfx("save_chime"))
	# UI 点击（设计第四节，全局按钮统一挂）：新入树按钮自动接线 +
	# 启动后一帧扫一遍既有按钮（PauseLayer 等先于本 autoload 就绪的）。
	get_tree().node_added.connect(_on_node_added)
	_sweep_buttons.call_deferred()


func _process(delta: float) -> void:
	# 老街在场时的远处车铃点缀：只在街景、未静默时计时。
	if current_place == "street" and not silenced:
		if _bell_timer < 0.0:
			_bell_timer = _rng.randf_range(45.0, 90.0)
		_bell_timer -= delta
		if _bell_timer <= 0.0:
			play_sfx("bicycle_bell", -6.0)
			_bell_timer = _rng.randf_range(45.0, 90.0)
	else:
		_bell_timer = -1.0


func _make_player(bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	player.volume_db = SILENT_DB
	add_child(player)
	return player


func _stream(name: String) -> AudioStreamOggVorbis:
	if _streams.has(name):
		return _streams[name]
	var stream: AudioStreamOggVorbis = load(String(STREAMS[name])) as AudioStreamOggVorbis
	# 循环口径双保险：床/BGM 强制 loop，单次音效强制不 loop。
	if stream != null:
		stream.loop = name in LOOP_STREAMS
	_streams[name] = stream
	return stream


func stream_of(name: String) -> AudioStreamOggVorbis:
	return _stream(name)


# --- BGM（MUS1c 轨道制） ---

## 场景 → 轨道解析（回合制口径，MUS1b 映射表落定）：
## 学校点位在场 → school；医院 → hospital；老屋（room + laojia 地区，
## 时期三夜）→ night；其余日间街景族（老街/巷口/县城/车站/城里/家里）
## 时期一 → street（轻量版），时期二三 → theme（完整版）。
static func bgm_track_for(place: String, period: int, region: String = "") -> String:
	match place:
		"school":
			return "school"
		"hospital":
			return "hospital"
		"room":
			if region == "laojia":
				return "night"
			return "street" if period == 1 else "theme"
		_:
			return "street" if period == 1 else "theme"


## 回合制挂点：按呈现地点/时期/地区换轨（同值在 set_bgm_track 内 no-op）。
func set_bgm_for_scene(place: String, period: int, region: String = "") -> void:
	set_bgm_track(bgm_track_for(place, period, region))


## 换轨：track 为 BGM_TRACK_STREAMS 的键，"" = 淡出停。同值重复请求
## no-op；静默后同值请求强制重走淡化（同 P8 恢复口径）。常规换曲会
## 先取消结局版单次播放（若在播/待播）。
func set_bgm_track(track: String) -> void:
	_want_bgm_track = track
	_cancel_ending()
	if silenced:
		silenced = false
		_bgm_requested = false
	if _bgm_requested and track == current_bgm_track:
		return
	_bgm_requested = true
	current_bgm_track = track
	state_log.append("bgm:" + (track if track != "" else "stop"))
	_bgm_front = 1 - _bgm_front
	_fade_to(_bgm_players, _bgm_front, String(BGM_TRACK_STREAMS.get(track, "")), BGM_GAIN_DB)


## 结局版（MUS1b 衔接口径）：先静默——BGM 与环境床全部淡出（与
## enter_silence 同一淡出实现）；FADE_SECONDS 后极轻淡入 bgm_ending，
## 单次播放不循环。重复调用 no-op。播完自然静默（尾声后无底乐）。
func play_ending() -> void:
	if ending_active:
		return
	ending_active = true
	_fade_all_out()
	state_log.append("ending")
	_ending_token += 1
	var token: int = _ending_token
	var tw := create_tween()
	tw.tween_interval(FADE_SECONDS)
	tw.tween_callback(func() -> void: _start_ending(token))


func _start_ending(token: int) -> void:
	if token != _ending_token or not ending_active:
		return
	_ending_player.stream = _stream("bgm_ending")
	_ending_player.volume_db = SILENT_DB
	_ending_player.play()
	var tw := create_tween()
	_register_tween(tw, _ending_player)
	tw.tween_property(_ending_player, "volume_db", ENDING_GAIN_DB, ENDING_FADE_IN_SECONDS)


## 取消结局版：待播令牌失效 + 在播淡出停（换曲/静默共用）。
func _cancel_ending() -> void:
	_ending_token += 1
	ending_active = false
	if _ending_player == null:
		return
	_kill_tweens_of(_ending_player)
	if _ending_player.playing:
		var tw := create_tween()
		_register_tween(tw, _ending_player)
		tw.tween_property(_ending_player, "volume_db", SILENT_DB, 1.0)
		tw.tween_callback(_ending_player.stop)


## 结局版是否在播（断言用）。
func ending_playing() -> bool:
	return _ending_player != null and _ending_player.playing


# --- 环境床 ---

static func ambience_key(place: String, period: int) -> String:
	return "%s/%d" % [place, period]


## 查表（断言全覆盖用）：组合不在表内返回空字典。
static func ambience_entry(place: String, period: int) -> Dictionary:
	return Dictionary(AMBIENCE_MAP.get(ambience_key(place, period), {}))


## 切环境床：内部查映射表交叉淡化；同 place+period 重复请求 no-op。
func set_ambience(place: String, period: int) -> void:
	_want_place = place
	_want_period = period
	if silenced:
		# 同 set_bgm_track：静默后强制重走淡化恢复。
		silenced = false
		current_place = ""
	if place == current_place and period == current_period:
		return
	current_place = place
	current_period = period
	state_log.append("amb:%s/%d" % [place, period])
	var entry: Dictionary = ambience_entry(place, period)
	_ov_a_name = String(entry.get("ov_a", ""))
	_ov_b_name = String(entry.get("ov_b", ""))
	_amb_front = 1 - _amb_front
	_fade_to(_amb_players, _amb_front, String(entry.get("bed", "")), float(entry.get("bed_db", 0.0)))
	_fade_single(_ov_a, String(entry.get("ov_a", "")), float(entry.get("ov_a_db", 0.0)))
	_fade_single(_ov_b, String(entry.get("ov_b", "")), float(entry.get("ov_b_db", 0.0)))


## 回标题：BGM 回主题完整版、环境床淡出（标题无声床）。
func to_title() -> void:
	set_bgm_track("theme")
	set_ambience("title", 1)


## 静默（回响清单页）：BGM 与环境床全部淡出至停（含结局版单次播放，
## 清单页全静默口径不变）；新的 set_* 请求自动解除。
func enter_silence() -> void:
	if silenced and not ending_active:
		return
	_cancel_ending()
	_fade_all_out()


## 全淡出实现（enter_silence 与 play_ending 的「先静默」共用）：
## 置静默标记、BGM/床/叠层全部淡出至停、打字声停。
func _fade_all_out() -> void:
	silenced = true
	state_log.append("silence")
	_ov_a_name = ""
	_ov_b_name = ""
	_bgm_front = 1 - _bgm_front
	_fade_to(_bgm_players, _bgm_front, "", 0.0)
	_amb_front = 1 - _amb_front
	_fade_to(_amb_players, _amb_front, "", 0.0)
	_fade_single(_ov_a, "", 0.0)
	_fade_single(_ov_b, "", 0.0)
	set_typing_active(false)


## 解除静默并恢复进入前的请求（清单页回标题走 to_title，不经此处；
## 保留给同场景内开关清单类面板的场合）。
func exit_silence() -> void:
	if not silenced:
		return
	silenced = false
	var track: String = _want_bgm_track
	var place: String = _want_place
	var period: int = _want_period
	_bgm_requested = false
	current_place = ""
	set_bgm_track(track)
	if place != "":
		set_ambience(place, period)


# --- SFX ---

## 单次音效（池轮换）。静默期间一律不播（清单页口径的最后一道闸）。
## 名字口径：调用点用短名（msg_ding / ui_click / …），资源键为完整
## 文件名（sfx_msg_ding / …），本函数负责补 sfx_ 前缀解析；
## sfx_log 记调用点短名（断言口径）。
func play_sfx(sfx_name: String, gain_db: float = 0.0) -> void:
	if silenced:
		return
	var key: String = sfx_name
	if not STREAMS.has(key):
		key = "sfx_" + sfx_name
	if not STREAMS.has(key):
		push_warning("AudioDirector: 未知音效 %s" % sfx_name)
		return
	sfx_log.append(sfx_name)
	var player: AudioStreamPlayer = _sfx_pool[_sfx_next]
	_sfx_next = (_sfx_next + 1) % _sfx_pool.size()
	player.stream = _stream(key)
	player.volume_db = gain_db
	player.stop()
	player.play()


## 打字声（手机打字-删除演出全程）：专用播放器循环着播，停时淡出。
## sfx_typing 本体 1.1s 为随机间隔 tap 序列，资源 loop 已强制关，
## 这里靠 finished 信号续播实现「演多久响多久」。
func set_typing_active(active: bool) -> void:
	if active:
		if silenced:
			return
		if _typing_player.playing:
			return
		sfx_log.append("typing_start")
		_typing_player.stream = _stream("sfx_typing")
		_typing_player.volume_db = -6.0
		_typing_player.play()
		if not _typing_player.finished.is_connected(_on_typing_finished):
			_typing_player.finished.connect(_on_typing_finished)
	else:
		if _typing_player.playing:
			sfx_log.append("typing_stop")
		_typing_player.stop()
		if _typing_player.finished.is_connected(_on_typing_finished):
			_typing_player.finished.disconnect(_on_typing_finished)


func _on_typing_finished() -> void:
	# 演出未停就续播下一轮 tap 序列。
	_typing_player.play()


## 当前打字声是否在响（断言用）。
func typing_active() -> bool:
	return _typing_player.playing


# --- 淡化工具 ---

## 双播放器交叉淡化：front（新前台）播新流（空名 = 淡出停），旧前台淡出后停。
## front 每次调用必翻转，故被杀掉淡出的旧前台总会在下一次调用成为
## 新前台被重新赋流，不会留下孤儿播放器。
func _fade_to(players: Array[AudioStreamPlayer], front: int, stream_name: String, gain_db: float) -> void:
	var back: AudioStreamPlayer = players[1 - front]
	var fore: AudioStreamPlayer = players[front]
	_kill_tweens_of(back)
	_kill_tweens_of(fore)
	if back.playing:
		var tw_out := create_tween()
		_register_tween(tw_out, back)
		tw_out.tween_property(back, "volume_db", SILENT_DB, FADE_SECONDS)
		tw_out.tween_callback(back.stop)
	if stream_name == "":
		fore.stop()
		fore.stream = null
		return
	fore.stream = _stream(stream_name)
	fore.volume_db = SILENT_DB
	fore.play()
	var tw_in := create_tween()
	_register_tween(tw_in, fore)
	tw_in.tween_property(fore, "volume_db", gain_db, FADE_SECONDS)


## 单播放器换流淡化（叠层用）：先淡出、换流、再淡入。
func _fade_single(player: AudioStreamPlayer, stream_name: String, gain_db: float) -> void:
	_kill_tweens_of(player)
	var current_name: String = ""
	if player.stream != null:
		current_name = String(player.stream.resource_path).get_file().get_basename()
	if current_name == stream_name and player.playing:
		# 同流只调增益（叠层在时期切换时常见）。
		if not is_equal_approx(player.volume_db, gain_db):
			var tw := create_tween()
			_register_tween(tw, player)
			tw.tween_property(player, "volume_db", gain_db, FADE_SECONDS)
		return
	if stream_name == "" and not player.playing:
		# 无声可淡、又无新流：直接清掉残流，不建空 tween（防引擎报错）。
		player.stream = null
		return
	var tween := create_tween()
	_register_tween(tween, player)
	if player.playing:
		tween.tween_property(player, "volume_db", SILENT_DB, FADE_SECONDS * 0.5)
		tween.tween_callback(player.stop)
	if stream_name == "":
		return
	tween.tween_callback(func() -> void:
		player.stream = _stream(stream_name)
		player.volume_db = SILENT_DB
		player.play())
	tween.tween_property(player, "volume_db", gain_db, FADE_SECONDS * 0.5)


func _register_tween(tween: Tween, owner: AudioStreamPlayer) -> void:
	_tweens.append({"tween": tween, "owner": owner})
	# REV-L2：自然播完的 tween 原先永不注销，注册表随每次淡化单调
	# 膨胀（条目虽小、长局无界）。播完即自摘；被 kill 的走
	# _kill_tweens_of 的重建路径，两条路都保证条目不滞留。
	tween.finished.connect(func() -> void:
		for i: int in range(_tweens.size() - 1, -1, -1):
			if (_tweens[i] as Dictionary).get("tween") == tween:
				_tweens.remove_at(i))


func _kill_tweens_of(player: AudioStreamPlayer) -> void:
	# 淡化被杀时播放器停在中间音量，新淡化从当前值接续，不产生跳变。
	var kept: Array[Dictionary] = []
	for entry: Dictionary in _tweens:
		var tween: Tween = entry["tween"]
		if entry["owner"] == player:
			if tween != null and tween.is_valid():
				tween.kill()
		else:
			kept.append(entry)
	_tweens = kept


# --- UI 点击全局接线 ---

func _on_node_added(node: Node) -> void:
	if node is Button:
		_wire_button(node as Button)


func _sweep_buttons() -> void:
	for node: Node in get_tree().root.find_children("*", "Button", true, false):
		_wire_button(node as Button)


func _wire_button(btn: Button) -> void:
	if btn.pressed.is_connected(_on_any_button_pressed):
		return
	btn.pressed.connect(_on_any_button_pressed)


func _on_any_button_pressed() -> void:
	play_sfx("ui_click", -10.0)


# --- 状态转储（调试截图/断言共用） ---

func _player_stream_name(player: AudioStreamPlayer) -> String:
	if player == null or player.stream == null:
		return ""
	return String(player.stream.resource_path).get_file().get_basename()


func debug_state() -> Dictionary:
	return {
		"bgm_track": current_bgm_track,
		"bgm_stream": _player_stream_name(_bgm_players[_bgm_front]),
		"ending": ending_active,
		"ending_stream": _player_stream_name(_ending_player) if ending_playing() else "",
		"place": current_place,
		"period": current_period,
		"bed": _player_stream_name(_amb_players[_amb_front]),
		"ov_a": _ov_a_name,
		"ov_b": _ov_b_name,
		"silenced": silenced,
		"typing": typing_active(),
	}


func debug_state_text() -> String:
	var s: Dictionary = debug_state()
	return "BGM %s（轨 %s）| 床 %s | 叠 %s/%s | %s/%d%s%s" % [
		String(s["bgm_stream"]), String(s["bgm_track"]),
		String(s["bed"]), String(s["ov_a"]), String(s["ov_b"]),
		String(s["place"]), int(s["period"]),
		" | 静默" if bool(s["silenced"]) else "",
		" | 结局版" if bool(s["ending"]) else "",
	]


## 断言辅助：清空调用日志。
func clear_logs() -> void:
	sfx_log.clear()
	state_log.clear()
