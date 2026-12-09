# 《等以后》 Deng Yihou — *Wait Until Later*

> 一款关于错过与「等以后」的叙事游戏。每一次都有挽回的机会，每一次都错过了。
>
> *A narrative game about missed chances and the words "wait until later." Every time, there was a chance to make it right. Every time, it slipped away.*

![标题画面](docs/screenshots/title.png)

## 故事 / Story

单亲家庭长大的陈航，守着母亲的早点摊长大。母亲重病、青梅竹马嫁作他人、考上大学却找不到工作、好兄弟一场车祸成了植物人——人生的五件大事一件件发生，每一件当时都「还有机会」，每一件最后都只剩一句「等以后」。

这不是一个靠选择改命的游戏。属性、分支和努力只能让你**知道得更多、疼得更具体**，不能改写任何人的结局。

## 玩法 / Gameplay

- **双模式**：章节模式（六章主线：清晨 / 巷口 / 摩托 / 医院 / 夏天 / 以后）与回合制人生模式（30 回合、三个时期，从高三走到走上社会）
- **点按即走**：点击地点标签即可前往并互动，无虚拟摇杆；桌面端方向键同样可用
- **属性系统**：基础四维「察言 / 开口 / 奔波 / 积蓄」以软门槛解锁额外选项——达标只是多知道一点，从不锁死原路；另有魅力 / 智力 / 心智三维成长与体力上限养成
- **健康值**：体力不足时健康垫付，休息与吃饭恢复；健康只影响行动质地，与结局完全隔离
- **好感与生活**：13 名有名有姓的 NPC 各有好感五档与专属对话；可打工、购物、网购、养宠物（狸花猫 / 土狗），背包即记事本
- **六个结局**：三条伴侣线专属尾声 + 两个条件结局 + 一个二周目隐藏结局；五大事件在每个结局中都会发生，无人被救
- **原创配乐**：一条钢琴独奏主题 + 五个场景变体（清晨老街 / 学校 / 医院 / 深夜 / 结局）

![巷口的小黑板](docs/screenshots/blackboard.png)

![回乡](docs/screenshots/hometown.png)

## 运行 / How to Run

- 引擎：**Godot 4.7.2**。用 Godot 打开本仓库的 `project.godot` 即可运行、调试与导出。
- 操作：点按地点或标签移动并互动；`←` `→` / `A` `D` 移动，`E` 互动。
- 已提供 Android / Windows / Linux 导出预设（签名配置已留空，导出时填入你自己的密钥）。

## 开发状态 / Status

- 当前版本：**v1.3.8**（versionCode 13）
- 自动化回归：**4088 项断言全过 / 0 失败**（含对话、存档、经济守恒、六结局可达性）
- 平台：Android 已实机交付；Windows / Linux 已导出

开发历程与内部设计记录见 [docs/DEVELOPMENT_NOTES.md](docs/DEVELOPMENT_NOTES.md)。

## 作者 / Author

**Muyunxi** — 独立开发。设计、程序、文本、美术与配乐均由作者与 AI 协作完成。

## 许可证 / License

[MIT](LICENSE)
