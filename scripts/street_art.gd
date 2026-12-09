extends Node2D
## 第一幕「早点摊街口」前景补充绘制。
## 2026-12-01 背景升级后：天空/远景楼/地面/卷帘门墙面、修车摊摊体、巷口老槐树
## 已全部由整图背景 assets/sprites/scene/street_bg.png 覆盖（见 tscn 的 BgSprite），
## 本脚本原先的程序绘制背景已退役。
## 2026-12-01 第一章 v2 改造后：巷口小黑板 + 小板凳的程序绘制亦已退役——改用
## 生图素材 assets/sprites/props/blackboard.png（tscn 的 BlackboardSprite，巷口
## 中心 x=980、底边贴地面线 y=450；板面保持空白，板上内容是第二章的事）。
## 本脚本现无绘制内容，保留为空实现以便后续章节/场景补充前景绘制时复用挂点。
## 早点摊主体、母亲、老周由 tscn 里的 StallSprite / MotherSprite / LaozhouSprite 显示。
## 蓝搪瓷杯并入生图版摊子素材（台面正中）；杯子互动仍走早点摊互动点。

const GROUND_Y: float = 450.0


func _draw() -> void:
	pass
