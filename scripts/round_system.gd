extends Node
## 回合系统 —— autoload 名 RoundSystem（R1 回合制核心框架，2026-12-01）
##
## 底本：《等以后-回合制改造方案-2026-12-01.md》。回合制的时间骨架：
## 30 回合、三时期（1–16 高三 / 17–22 毕业暑假 / 23–30 大学与毕业后），
## 每回合体力 100，移动与自由行动共同消耗；触发事件演出不占体力（约束 B）；
## 自由行动不产出数值草案 v2 账本之外的属性/积蓄（约束 A，产出在事件与
## 一次性行动里，由对话 mutation 与各系统自己结算，本系统只管体力与回合）。
##
## 本系统只持有「回合状态机」的数据与规则：时期/当前回合/体力/当前地区、
## 地区表与移动扣费表、触发调度表（数据结构，事件本体由场景导演实现）、
## 回合开始/结束的状态推进。演出与 UI 在 round_hub.gd。
##
## 存档：随 SaveSystem v3 字典出入（period / current_round / stamina /
## region / round_flags）。恢复口径（方案第七节）：继续 = 回到回合开始，
## 体力在落盘时即为回合边界值（每回合结束落盘一次，落盘发生在推进后，
## 故 stamina 恒为 stamina_max——G2 前恒 100，成长设计稿 §0.4），
## region 为下一回合的起始地区。

signal stamina_changed
signal round_changed
signal region_changed
signal health_changed
## 好感实际增减信号（G5）：只由 add_favor 在值真的变化时发出；
## 呈现层（round_hub）据此挂浮字，结算本体不经此信号。
signal favor_delta(npc_id: String, delta: int, new_value: int)
## 垫付发生信号（呈现层闪烁用）：参数为本次垫付额。
signal health_padded(amount: int)
## 健康实际增减信号（G1 浮字通道专用）：只在健康真的变化时发出
## （垫付/额外消耗/恢复三源），读档与复位走直接赋值不经此信号。
signal health_delta(delta: int)

const MAX_STAMINA: int = 100
## 体力上限成长（G2，成长设计稿 §3）：stamina_max 开局 = MAX_STAMINA，
## 靠训练行动往上练，钳制 [100, 260]，另有时期阶段盖（§3.2：一期
## 140 / 二期 180 / 三期 260）——盖即闸，跨期自动解锁下一盖。每回
## 合体力回满至 stamina_max；落盘口径随之由「恒 100」改「恒
## stamina_max」（§0.4，stamina_max=100 时新旧逐值相同）。
const STAMINA_MAX_CAP: int = 260
const TRAIN_PERIOD_CAPS: Dictionary = {1: 140, 2: 180, 3: 260}
## 训练额外健康消耗（§0.2/§3.2）：搬货 −2、器械 −3，进
## round_hub._action_health_cost 白名单、在 do_action 唯一结算点
## 兑现；跑圈/劈柴为 0。器械行动本体归 G3（健身房点位），本步
## 只落常量与白名单映射（落点接口注记）。
const HEALTH_COST_TRAIN_CARRY: int = 2
const HEALTH_COST_TRAIN_GYM: int = 3
## 健康值（FIX4b，设计 §2）：跨回合留存、只靠休息类来源恢复；体力是
## 回合内资源（每回合回满），两者分工不同。健康只许呈现、不许判定——
## 任何 dialogue condition/mutation 与结局结算都不读不写健康（§2.7）。
const MAX_HEALTH: int = 100
## 垫付口径（§2.2）：体力不足时差额 1:1 由健康自动垫付，单次上限 40，
## 健康 >20 才可用；垫付部分照常计入已耗体力（stamina 照扣至 0）。
const PAD_MAX: int = 40
const PAD_HEALTH_FLOOR: int = 20
## 额外健康消耗（§2.3，原体力价之外、行动成功后结算）：陪护一晚 −6、
## 暑假打工 −3、帮邻摊卸货 −2；时期三兼职 −4 只落接口常量（E5 经济
## 闭环引用，本步不挂行动）。
const HEALTH_COST_WARD_CARE: int = 6
const HEALTH_COST_SUMMER_JOB: int = 3
const HEALTH_COST_NEIGHBOR_HELP: int = 2
const HEALTH_COST_PART_TIME_JOB: int = 4
## rest 类行动恢复（§2.4）：结束回合结算内、落盘前 +12；健康 ≤20 时
## 恢复量 ×1.5 取整。睡一觉 +18 / 热饭 +8 的落点在「家」场景（FIX4c
## 已挂接：round_hub do_action 的 health_restore 结算点，与本常量同走
## restore_health 统一口径，不另起一套）。
const REST_HEALTH_RESTORE: int = 12
## 睡一觉（FIX4c，§3.1 床点位）：行动内即时恢复 +18、每回合 1 次。
const SLEEP_HEALTH_RESTORE: int = 18
## 吃顿热饭（FIX4c，§3.1 饭桌点位）：母亲在家版 +8 / 独自版 +5，
## 行动内即时恢复、每回合 1 次（两版共用一次）。
const MEAL_HEALTH_RESTORE: int = 8
const MEAL_ALONE_HEALTH_RESTORE: int = 5
const LOW_HEALTH_RESTORE_MULT: float = 1.5
const TOTAL_ROUNDS: int = 30

## 时期边界（方案第一节）：回合 → 时期。
const PERIOD_RANGES: Array = [[1, 16], [17, 22], [23, 30]]
const PERIOD_NAMES: Dictionary = {1: "高三", 2: "毕业暑假", 3: "大学与毕业后"}
const DEFAULT_REGION: Dictionary = {1: "laojie", 2: "laojie", 3: "city"}

## 地区表（方案第四节）。字段：
##   name 地区名 / mode 呈现方式（street = 街景场景内落点；simple = 简景占位）
##   landing_x street 模式下落点横坐标 / flavor simple 模式的氛围一行
##   locked 是否锁定（锁定时地图按钮置灰并显示 lock_note）
const REGION_TABLE: Dictionary = {
	1: {
		"laojie": {"name": "老街", "mode": "street", "landing_x": 200.0},
		"xiang": {"name": "巷口片区", "mode": "street", "landing_x": 900.0},
		"school": {"name": "学校", "mode": "school", "landing_x": 200, "flavor": "教室在二楼，黑板擦得发亮；操场边上有一排梧桐，叶子正密。"},
		"county": {"name": "县城", "mode": "county", "landing_x": 200, "flavor": "县城的街面宽些，车也多。车站在北头，隔着马路能看见站房——这时候，还只是路过看看。"},
	},
	2: {
		"laojie": {"name": "老街", "mode": "street", "landing_x": 200.0},
		"xiang": {"name": "巷口片区", "mode": "street", "landing_x": 900.0},
		"school": {"name": "学校", "mode": "school", "landing_x": 200, "locked": true, "lock_note": "放假了", "flavor": "学校关着门。"},
		"county": {"name": "县城", "mode": "county", "landing_x": 200, "flavor": "县城比老街热闹。车站、医院、打工的店，都在这一片。"},
	},
	3: {
		"city": {"name": "城里", "mode": "city", "landing_x": 200, "flavor": "出租屋在六楼，没电梯。窗外是另一片楼，和一条永远在修的路。"},
		"laojia": {"name": "老家（远途）", "mode": "street", "landing_x": 200.0},
	},
}

## 跨地区移动扣费（方案第四节总账）：键为无序地区对 "a|b"（a<b 字典序）。
## 地区内移动 0；时期三城里地区内移动 10 的口径针对地区内地点，
## 本框架的地区粒度下同地区移动恒为 0，该口径留待地点层细化时处理。
const MOVE_COSTS: Dictionary = {
	"laojie|xiang": 10,
	"laojie|school": 20,
	"school|xiang": 20,
	"county|laojie": 30,
	"county|xiang": 30,
	"county|school": 30,
	"city|laojia": 60,
}

## 触发调度表（方案第二节）：回合 → 触发描述。R1 落回合 1 的序幕；
## R2 接入回合 4 的二章事件链（地区到达型，窗口 4–5：窗口内到达即触发，
## 整窗口没开始则回合 5 开始时强制触发——方案第四/六节顺延规则）。
## R3 接入回合 8 的三章事件链（地区到达型，窗口 8–9，顺延规则同前）、
## 回合 9 的进货回款结算、回合 12 的四章医院链（回合开始型）与回合 16
## 的高考过场（回合开始型）。
## R4 接入时期二、三（回合 17–30）：回合 17 录取（回合开始型）、买手机
## （行动累计型：打工计数达标后的下回合开始触发，回合 19 保底——累计型
## 不占表位，判定在 round_hub._maybe_buy_phone）、回合 21 对撞（时刻型：
## 到达 → 时刻（已耗体力 ≥70 判车已开）→ 质地，判定在 round_hub 的
## _arrive_collision_end）、回合 22 黑板留字（地区到达型，回合结束未达
## 时拦截补播，不设永久错过）与行李（回合结束型拦截）、回合 23 开场
## （回合开始型）、回合 24/25 城里到达型、回合 26–28 老家到达型、
## 回合 29 手机回望（系统回合，无表位）、回合 30 终局（回合结束型，
## 结算挂点，结算本体在 R5）。
## type: round_start（回合开始型）/ region_arrive（地区到达型，带 window）/
##       moment（时刻型，仅对撞回合）/ round_end（回合结束型）。
const TRIGGER_TABLE: Dictionary = {
	1: {"type": "round_start", "id": "prologue_ch1"},
	4: {"type": "region_arrive", "id": "ch2_chain", "window": [4, 5]},
	8: {"type": "region_arrive", "id": "ch3_chain", "window": [8, 9]},
	9: {"type": "round_start", "id": "stock_settlement"},
	12: {"type": "round_start", "id": "ch4_chain"},
	16: {"type": "round_start", "id": "gaokao_transition"},
	17: {"type": "round_start", "id": "ch5_admit"},
	21: {"type": "moment", "id": "ch5_collision"},
	22: {"type": "region_arrive", "id": "ch5_blackboard", "window": [22, 22]},
	23: {"type": "round_start", "id": "ch6_open"},
	24: {"type": "region_arrive", "id": "ch6_job", "window": [24, 30]},
	25: {"type": "region_arrive", "id": "ch6_dinner", "window": [25, 30]},
	26: {"type": "region_arrive", "id": "ch6_zhou_board", "window": [26, 30]},
	27: {"type": "region_arrive", "id": "ch6_visit", "window": [27, 30]},
	28: {"type": "region_arrive", "id": "ch6_room", "window": [28, 30]},
	30: {"type": "round_end", "id": "ch6_finish_hook"},
}

## 回合开始地图速览的提示（只给方向不给答案，方案第四节）。
## 回合 4 起记事本明面化（方案第五节）：速览提示直接点名记事本，
## HUD 按钮同步显示「记得的 x/16」（round_hub._refresh_hud）。
const ROUND_HINTS: Dictionary = {
	1: "序幕过后，这一回合剩下的时间，归你安排。",
	2: "巷口的黑板，可以去看看。日子还长，慢慢来。",
	3: "日子照常过。摊要支，书要念，巷口那边也还是热闹。",
	4: "放学时分，巷口那边最热闹；家里也等着人搭把手。记事本就摆在明面上——记得的事，翻开就能看。",
	5: "上回合没顾上的事，这回合还来得及。再拖，巷口的课就散了，家里的包子也凉了。",
	6: "日子照常过。摊要支，书要念，巷口的黑板又写满了。",
	7: "快期中了，学校那边的脸色都紧了些。家里、巷口，照旧。",
	8: "今晚修车摊那边，怕是要热闹到很晚。摩托声一起，巷口的黑板也换了新题。",
	9: "新的一周。进货的钱若是回来了，摊上的账也就松快些；没了结的那一夜，也不能再拖了。",
	10: "日子照常过。学校、家里、巷口，各有各的忙。",
	11: "快期末了，复习的纸堆得比人高。摊上和巷口，照旧有人等。",
	12: "傍晚家里来了电话。这一回合，先把人送到县城医院去——地图上的县城，从今天起不一样了。",
	13: "医院那边的日子，是按顿吃药、按点查房算的。得空就去陪陪她。",
	14: "复习和医院，两头都是正事。哪头都不能总缺席。",
	15: "考前最后一周了。字要写完，医院也要去。",
	16: "就是今天了。摊子照常支着——考场那边的事不用你跑，到了时候自有结果。",
	17: "通知书这几天就到。这个暑假，先把手机的事办了——打工的店在县城那边，攒够两回工钱就差不多了。",
	18: "暑假还长。工要打，活要干，日子也得照常过。",
	19: "开学前，手机得买了。还没办的，这回合别再拖——去县城把工打了，店里就给办。",
	20: "日子晃得快。她那边的消息，好像慢下来了——有空打开手机看看。",
	21: "就是今天上午。她要走，母亲要复查——一上午就这么长，先去哪一头，你定。先在别处耽搁，两头都会迟到。修车摊那边，老周好像也要关门了。",
	22: "走之前，去巷口再看一眼。行李，也该收拾了。",
	23: "几年过去了。这一回合，先把这几年的事，在心里过一遍。",
	24: "毕业了。城里的工作不好找，招聘会那边，可以去看看。",
	25: "同学约了饭局，在城里。去坐坐吧。",
	26: "回一趟老家吧。路远，一趟就是大半个回合——老周和巷口，都在那头。",
	27: "医院那头，也该去看看他了。回老家的时候，去一趟吧。",
	28: "老屋的抽屉，还没翻完。有些账，是时候对一对了。",
	29: "没什么大事的一回合。手机里这几年的聊天，翻出来看看吧。",
	30: "最后一个回合了。想去的地方，再去看看；想说的话——看你。",
}

var period: int = 1
var current_round: int = 1
var stamina: int = MAX_STAMINA
## 体力上限（G2）：回合预算 = 本值；训练结算点唯一写入口
## train_settle（钳制/截断在此收敛）。settle/结局零读取（§0.1）。
var stamina_max: int = MAX_STAMINA
## 逐期训练次数（G2）：只记账供断言与呈现，不作第二道闸（闸只有
## 阶段盖一道，§3.2）。键为时期号（int），落盘展开为
## train_count_p1/p2/p3 三个 additive 键。
var train_counts: Dictionary = {1: 0, 2: 0, 3: 0}
var health: int = MAX_HEALTH
## 本回合累计垫付额（小结数字行用；begin_round 清零，不入存档——
## 小结文本在推进前已算完，属呈现量）。
var round_pad_total: int = 0
## 最近一次支付的垫付额（0 = 未垫付；呈现/断言用）。
var last_pad: int = 0
var region: String = "laojie"
## 回合内进度（窗口事件状态等），随存档出入；每回合开始时由导演按需清理。
var round_flags: Dictionary = {}
## 养成物品登记（N1，养成设计稿 §3.2）：item_id → count 的轻量背包
## 数据层，只装养成物品（零食/养成书籍/礼物/宠物用品）；剧情三件、
## ch4_item、网购两单各走既有旗标/状态机，不进此字典。v3 additive
## 键，旧档缺键默认空。
var items: Dictionary = {}
## 零花钱发放账（N1，养成设计稿 §2.1/§6.2）：回合号（字符串键，
## 与 JSON 落盘口径一致）→ 实发额，发放幂等把守 + 断言对账用。
## v3 additive 键，旧档缺键默认空。
var allowance_given: Dictionary = {}
## 宠物（N3，养成设计稿 §1.3/§3.5）：宠物系统只有两件事实——
## pet（""/"cat"/"dog"，二选一、单局一只）与 pet_food_bought
## （粮一包的喂食文本升级开关）。不设成长阶段、不设任何宠物
## 数值；宠物不死、不病、不走失，settle/结局/回响零读取本节
## 任何键（断言双锁）。v3 additive 键，旧档缺键默认 ""/false。
var pet: String = ""
var pet_food_bought: bool = false
## 好感度（G5，成长设计稿 §8）：13 人独立账本 npc_id → int，钳制
## [0, 20]、五档（初见/熟脸/投契/交心/知交）。纳入名单写死于
## FAVOR_PEOPLE——主线五人/同学/房东/父亲不进（§8.1 排除理由：
## 主线关系由剧情写死、房东宽限只读 rent_deduct_count、父亲禁区）。
## 好感只许呈现与质地解锁：任何判定（settle/触发/对撞/对冲/宽限/
## 门槛）零读取本字典（§8.5 双锁：静态对账 + 极值隔离断言）；
## 不衰减（end_round 零触碰）、不产任何数值。v3 additive 键，
## 旧档缺键/缺人默认 0；NG+ 清零（§6.3 汇总口径）。
var favor: Dictionary = {}

const FAVOR_MAX: int = 20
## 好感名单（G5 §8.1）：11 名专属 NPC + 老周 + 苏阳。键为内部 id
## （NPC 与 round_hub.NPC_DEFS 同名；zhou/suyang 为支线人物 id）。
const FAVOR_PEOPLE: Dictionary = {
	"tofu": "孙桂芳", "wu": "吴秀珍", "qin": "秦有根", "jiang": "蒋文娟",
	"zheng": "郑秀英", "feng": "冯兰", "guo": "郭晓梅", "ma": "马长顺",
	"zhu": "朱玉珍", "yang": "杨丽华", "shen": "沈建平",
	"zhou": "老周", "suyang": "苏阳",
}
## 五档阈值与称谓（§8.2）：L0 初见 0–2 / L1 熟脸 3–6 / L2 投契
## 7–11 / L3 交心 12–16 / L4 知交 17–20。
const FAVOR_LEVEL_MIN: Array[int] = [0, 3, 7, 12, 17]
const FAVOR_LEVEL_NAMES: Array[String] = ["初见", "熟脸", "投契", "交心", "知交"]


static func period_for_round(round_no: int) -> int:
	for i in PERIOD_RANGES.size():
		var range_pair: Array = PERIOD_RANGES[i]
		if round_no >= int(range_pair[0]) and round_no <= int(range_pair[1]):
			return i + 1
	return 3


## 开新周目/新游戏时复位（SaveSystem.start_new_game 调用）。
func reset_for_new_game() -> void:
	period = 1
	current_round = 1
	# 体力成长随新周目归零（G2 §0.5：stamina_max 不进 NG+ 底子，
	# 恒回 100；训练计数清零）。
	stamina_max = MAX_STAMINA
	train_counts = {1: 0, 2: 0, 3: 0}
	stamina = MAX_STAMINA
	health = MAX_HEALTH
	round_pad_total = 0
	last_pad = 0
	region = String(DEFAULT_REGION[1])
	round_flags = {}
	# 养成登记随新周目统一清空（养成设计稿 §6.2）：零花钱在 NG+
	# 时期一照常发放（它是日常、不是底子），靠本字典清空后重记。
	items = {}
	allowance_given = {}
	# 宠物随新周目清空（养成设计稿 §6.2）：新一局重新二选一。
	pet = ""
	pet_food_bought = false
	# 好感随新周目清零（成长设计稿 §6.3）：关系每局重新攒。
	favor = {}
	stamina_changed.emit()
	health_changed.emit()
	round_changed.emit()
	region_changed.emit()


## 进入某回合（推进或恢复共用）：定回合与时期、体力回满。
## 恢复口径即回合开始，故体力恒回满（方案第七节）。
func begin_round(round_no: int) -> void:
	current_round = clampi(round_no, 1, TOTAL_ROUNDS)
	period = period_for_round(current_round)
	# 回满口径（G2 §0.4）：回满至当前上限 stamina_max（=100 时与
	# 旧口径逐值相同）。
	stamina = stamina_max
	round_pad_total = 0
	last_pad = 0
	round_flags = {}
	round_changed.emit()
	stamina_changed.emit()


## 推进到下一回合（回合结束结算的最后一步由导演调用）。
func advance_round() -> void:
	begin_round(current_round + 1)


# --- 地区与移动 ---

func region_def(region_id: String) -> Dictionary:
	var table: Dictionary = REGION_TABLE.get(period, {})
	if table.has(region_id):
		var def: Dictionary = Dictionary(table[region_id]).duplicate()
		# 医院升权（R3，方案第四节）：时期一回合 12 起，县城地区以医院为
		# 核心呈现——地图名、氛围与场景模式一并切换（移动扣费不变，仍走
		# county 的 30 体力口径）；回合 12 前县城只是简景闲逛。
		if region_id == "county" and period == 1 and current_round >= 12:
			def["name"] = "县城 · 医院"
			def["mode"] = "hospital"
			def["flavor"] = "县医院的走廊，灯一夜不熄。护士站、长椅、病房，都在这一层。"
		return def
	# 跨时期查表兜底（数据完整性用，正常流程不会走到）。
	for p in REGION_TABLE.keys():
		var t: Dictionary = REGION_TABLE[p]
		if t.has(region_id):
			return t[region_id]
	return {}


func region_locked(region_id: String) -> bool:
	var def: Dictionary = region_def(region_id)
	return bool(def.get("locked", false))


func regions_for_period() -> Dictionary:
	return REGION_TABLE.get(period, {})


## 两地区间移动扣费；同地区 0；无直达条目返回 -1（不可达）。
func move_cost(from_region: String, to_region: String) -> int:
	if from_region == to_region:
		return 0
	return int(MOVE_COSTS.get(_pair_key(from_region, to_region), -1))


func _pair_key(a: String, b: String) -> String:
	return (a + "|" + b) if a < b else (b + "|" + a)


## 本次支付需要的垫付额：0 = 体力自足；>0 = 健康垫付额；-1 = 真拦
## （差额 >40 / 健康 ≤20 / 健康不足以覆盖，任一成立拒绝且状态不变）。
## travel_to 与 spend 共用此判定——垫付只有一个支付入口（§2.2）。
## 触发事件不经 spend/travel_to 扣费，永不走垫付、永不被健康拦截。
func pad_for(cost: int) -> int:
	if cost < 0:
		return -1
	if stamina >= cost:
		return 0
	var shortfall: int = cost - stamina
	if health <= PAD_HEALTH_FLOOR:
		return -1
	if shortfall > PAD_MAX:
		return -1
	if health < shortfall:
		return -1
	return shortfall


## 可支付判定（含垫付）：行动菜单置灰、地图键禁用与画布状态共用此
## 口径，与 pad_for 同步移动。
func can_afford(cost: int) -> bool:
	return pad_for(cost) >= 0


## 扣体力（统一支付入口，行动/移动共用）：体力不足的差额 1:1 由健康
## 垫付，体力照常扣至 0——垫付部分照常计入「已耗体力」（回合 21 对撞
## 的「已耗 ≥70」判定一寸不移）。真拦时返回 false 且体力/健康/累计
## 垫付一概不变。
func spend(cost: int) -> bool:
	var pad: int = pad_for(cost)
	if pad < 0:
		return false
	last_pad = pad
	if cost > 0:
		stamina -= cost - pad
		if pad > 0:
			health -= pad
			round_pad_total += pad
			health_changed.emit()
			health_padded.emit(pad)
			health_delta.emit(-pad)
		stamina_changed.emit()
	return true


## 额外健康消耗（§2.3）：行动已由 spend 放行后结算，不走垫付、不被
## 健康拦截；扣至 0 为止，健康不为负。
func apply_health_cost(amount: int) -> void:
	if amount <= 0:
		return
	var before: int = health
	health = maxi(0, health - amount)
	if health != before:
		health_changed.emit()
		health_delta.emit(health - before)


## 健康恢复（§2.4）：健康 ≤20 时恢复量 ×1.5 取整，截断至上限；
## 返回实际恢复量。
func restore_health(amount: int) -> int:
	if amount <= 0:
		return 0
	var gain: int = amount
	if health <= PAD_HEALTH_FLOOR:
		gain = int(round(float(amount) * LOW_HEALTH_RESTORE_MULT))
	var before: int = health
	health = mini(MAX_HEALTH, health + gain)
	if health != before:
		health_changed.emit()
		health_delta.emit(health - before)
	return health - before


## 当前时期的训练阶段盖（G2 §3.2）：stamina_max 在本期能练到的上限。
func train_cap() -> int:
	return int(TRAIN_PERIOD_CAPS.get(period, STAMINA_MAX_CAP))


## 训练结算点（G2 §3.2，stamina_max 唯一写入口）：增量按阶段盖与
## 总盖双重截断（最后一次允许部分生效，如 258+6 → 260 实 +2）；
## 逐期训练次数 +1（只记账）。返回实际生效增量（呈现浮字用）。
func train_settle(increment: int) -> int:
	var before: int = stamina_max
	stamina_max = mini(mini(before + increment, train_cap()), STAMINA_MAX_CAP)
	train_counts[period] = int(train_counts.get(period, 0)) + 1
	return stamina_max - before


## 本期训练次数（呈现/断言用）。
func train_count(period_no: int) -> int:
	return int(train_counts.get(period_no, 0))


## 回合 21 对撞晚到阈值（G2 §3.4，本稿唯一被体力改写的既有公式）：
## 语义由「已耗 70 点」改「已耗上限的七成」，取整到 10——100 上限
## 时 = 70 与旧口径逐值相同；260 时 = 180。定版表：100→70 /
## 120→80 / 140→100 / 160→110 / 180→130 / 200→140 / 220→150 /
## 240→170 / 260→180（G2 断言逐值锁）。
func collision_late_threshold() -> int:
	return int(round(0.7 * float(stamina_max) / 10.0)) * 10


## 健康三档（§2.6）：51–100 常态 / 21–50 乏（仅呈现）/ 0–20 撑不住
## （垫付关闭 + 重活锁定）。
func health_band() -> String:
	if health > 50:
		return "normal"
	if health > PAD_HEALTH_FLOOR:
		return "tired"
	return "critical"


func is_health_critical() -> bool:
	return health <= PAD_HEALTH_FLOOR


## 前往地区：校验锁定/可达/体力 → 扣费 → 切换当前地区。成功返回所付体力，
## 失败返回 -1 且状态不变。触发事件不走这里（约束 B：触发不占体力）。
func travel_to(region_id: String) -> int:
	if region_id == region:
		return 0
	if region_locked(region_id):
		return -1
	var cost: int = move_cost(region, region_id)
	if cost < 0 or not spend(cost):
		return -1
	region = region_id
	region_changed.emit()
	return cost


# --- 触发与提示 ---

## 某回合的触发描述（无触发返回空字典）。
func trigger_for_round(round_no: int) -> Dictionary:
	return TRIGGER_TABLE.get(round_no, {})


## 回合速览提示文案。
func round_hint(round_no: int) -> String:
	return String(ROUND_HINTS.get(round_no, "日子照常过。"))


# --- 养成物品登记（N1）：背包数据层唯一出入口 ---

func item_count(item_id: String) -> int:
	return int(items.get(item_id, 0))


func add_item(item_id: String, count: int = 1) -> void:
	items[item_id] = item_count(item_id) + count


## 消耗一件：无存货返回 false 且状态不变。
func consume_item(item_id: String) -> bool:
	var have: int = item_count(item_id)
	if have <= 0:
		return false
	items[item_id] = have - 1
	return true


## 背包面是否已解锁呈现：买过任何一件养成物品即成立（键一旦写入
## 不删除，计数归零也算「买过」——呈现口径见记事本背包面）。
func has_any_item() -> bool:
	return not items.is_empty()


# --- 宠物（N3）：只有两件事实，名字写死（母亲起的，不做命名 UI） ---

func has_pet() -> bool:
	return pet == "cat" or pet == "dog"


## 宠物的名字（养成设计稿 §3.5）：猫叫「小狸」、狗叫「阿黄」——
## 名字在时期一文本里由母亲随口叫出来（pet_feed_*_1 段）。
func pet_name() -> String:
	match pet:
		"cat":
			return "小狸"
		"dog":
			return "阿黄"
	return ""


# --- 好感度（G5）：逐人账唯一出入口 ---

func favor_of(npc_id: String) -> int:
	return clampi(int(favor.get(npc_id, 0)), 0, FAVOR_MAX)


## 好感入账：钳制 [0, 20]，返回实际增量（钳制吃掉的部分不算）。
## 增益的幂等把守在调用方（round_hub._gain_favor 的来源旗标），
## 本函数只管账本与信号。
func add_favor(npc_id: String, delta: int) -> int:
	if not FAVOR_PEOPLE.has(npc_id) or delta == 0:
		return 0
	var before: int = favor_of(npc_id)
	var after: int = clampi(before + delta, 0, FAVOR_MAX)
	if after == before:
		return 0
	favor[npc_id] = after
	favor_delta.emit(npc_id, after - before, after)
	return after - before


## 好感等级 0–4（§8.2 阈值表）。
func favor_level(npc_id: String) -> int:
	var v: int = favor_of(npc_id)
	var lv: int = 0
	for i in FAVOR_LEVEL_MIN.size():
		if v >= FAVOR_LEVEL_MIN[i]:
			lv = i
	return lv


func favor_level_name(npc_id: String) -> String:
	return FAVOR_LEVEL_NAMES[favor_level(npc_id)]


## 人物显示名（呈现层共用）。
func favor_person_name(npc_id: String) -> String:
	return String(FAVOR_PEOPLE.get(npc_id, npc_id))


## 五格条格数（§9.2-3 定版，FIN 绘制版沿用）：恒 5 格。
const FAVOR_BAR_CELLS: int = 5


## 五格条满格数（FIN 收官小修，2026-12-03）：旧 ▓/░ 字符格改绘制
## 格子（scripts/favor_bar.gd，人物页与攀谈菜单头两处同口径），账本
## 侧只出口径数值——满格数 = 档位等级数（L0 0 格、L4 4 格），五格
## 恒五不为苏阳改分母（他的供给上限 8、L2 见顶，格子到不了四格是
## 如实呈现，不是缺陷）。favor_bar_text 字符口径至此退役。
func favor_bar_filled(npc_id: String) -> int:
	return favor_level(npc_id)


# --- 存档衔接 ---

func to_dict() -> Dictionary:
	return {
		"period": period,
		"current_round": current_round,
		"stamina": stamina,
		"health": health,
		"region": region,
		"round_flags": round_flags.duplicate(),
		"items": items.duplicate(),
		"allowance_given": allowance_given.duplicate(),
		# 好感（G5）：v3 additive 键，旧档缺键默认空（逐人 0）。
		"favor": favor.duplicate(),
		# 宠物（N3）：v3 additive 键，旧档缺键默认 "" / false。
		"pet": pet,
		"pet_food_bought": pet_food_bought,
		# 体力成长（G2）：v3 additive 键，旧档缺键默认 100 / 0。
		"stamina_max": stamina_max,
		"train_count_p1": train_count(1),
		"train_count_p2": train_count(2),
		"train_count_p3": train_count(3),
	}


## 存档字典字段容错（REV-M1）：字段值类型损坏（非 Dictionary）时
## 按空字典读。原先直接 Dictionary(...) 转换，坏类型会报转换错误
## 并中断 apply_dict，转换点之后的字段（宠物/好感/物品）被静默丢
## 弃而 load_game 仍返回成功（半应用坏档，探针实证）。合法档行为
## 逐值不变；坏字段降级为空，与缺键默认同口径。
static func _dict_field(data: Dictionary, key: String) -> Dictionary:
	var v: Variant = data.get(key, {})
	return Dictionary(v).duplicate() if v is Dictionary else {}


func apply_dict(data: Dictionary) -> void:
	current_round = clampi(int(data.get("current_round", 1)), 1, TOTAL_ROUNDS)
	period = int(data.get("period", period_for_round(current_round)))
	region = String(data.get("region", DEFAULT_REGION.get(period, "laojie")))
	# 体力成长（G2）：先读上限（缺键默认 100 = 没练过，旧档行为
	# 不变），体力钳制随上限走。
	stamina_max = clampi(int(data.get("stamina_max", MAX_STAMINA)),
		MAX_STAMINA, STAMINA_MAX_CAP)
	train_counts = {
		1: maxi(0, int(data.get("train_count_p1", 0))),
		2: maxi(0, int(data.get("train_count_p2", 0))),
		3: maxi(0, int(data.get("train_count_p3", 0))),
	}
	stamina = clampi(int(data.get("stamina", MAX_STAMINA)), 0, stamina_max)
	# 健康缺键默认满值：本步之前的 v3 旧档读入即满健康（§2.7 存档口径）。
	health = clampi(int(data.get("health", MAX_HEALTH)), 0, MAX_HEALTH)
	round_flags = _dict_field(data, "round_flags")
	# 养成登记（N1）：v3 additive 键，旧档缺键默认空字典，结算不变。
	items = _dict_field(data, "items")
	allowance_given = _dict_field(data, "allowance_given")
	# 宠物（N3）：v3 additive 键，旧档缺键默认无宠物/未买粮，结算不变；
	# 非法值按无宠物读（防坏档把呈现带偏）。
	var pet_in: String = String(data.get("pet", ""))
	pet = pet_in if pet_in in ["cat", "dog"] else ""
	pet_food_bought = bool(data.get("pet_food_bought", false))
	# 好感（G5）：v3 additive 键，旧档缺键默认空字典（逐人 0、
	# 结算不变）；名单外键与越界值读入时收敛（防坏档带偏呈现）。
	favor = {}
	var favor_in: Dictionary = _dict_field(data, "favor")
	for npc_id: String in favor_in.keys():
		if FAVOR_PEOPLE.has(npc_id):
			favor[npc_id] = clampi(int(favor_in[npc_id]), 0, FAVOR_MAX)
	round_changed.emit()
	stamina_changed.emit()
	health_changed.emit()
	region_changed.emit()
