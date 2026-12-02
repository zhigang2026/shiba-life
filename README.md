# 柴犬的一生 · Shiba Life

[English](README.en.md)

从收容所领回一只小柴犬，照顾它长大，陪它度过六个年龄阶段。每天有四个时段，你可以在家陪伴、出门散步、上班，或帮它学会新技能。事件会随年龄和选择变化，拍下的照片可以在回忆馆里重看。

这是基于 Godot 4.7.2 的可运行源码版，游戏界面为中文。发行包采用独立绘制的几何背景，柴犬立绘使用游戏内置的程序绘制，声音由 GDScript 合成。运行只需要 Godot。

## 运行游戏

在 [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/) 的项目管理器中导入本仓库的 `project.godot`，资源导入完成后按 **F5**。也可以在仓库根目录运行以下命令，将 `godot` 换成本机的 Godot 程序路径。

```sh
godot --headless --path . --import
godot --path .
```

开始游戏后，从标题画面进入领养流程。游戏进度通过 Godot 的 `user://` 写入 `ShibaLifeCommunity` 专用目录。

## 源码导览

| 路径 | 内容 |
| --- | --- |
| `scripts/core/` | 游戏状态、时间、事件、存档、合成音效和自检 |
| `scripts/data/` | 地点、物品、技能、剧情和成就 |
| `scripts/screens/` | 标题、领养、日常、终章和回忆馆 |
| `scripts/ui/`、`scripts/view/` | 小游戏、相册、场景与柴犬的程序绘制 |
| `assets/bg/` | 为源码版独立绘制的 15 张几何占位背景 |

## 自检

```sh
godot --headless --path . -- --selftest
```

自检用标准和紧凑两种节奏各模拟一生，覆盖六个成长阶段、分支事件、房间解锁和存档读取。结果写入 `selftest_report.txt`，失败时返回非零退出码。首次自检前请先导入资源。

## 许可

仓库内的游戏源码与占位背景按 [MIT 许可](LICENSE)发布。原版水彩、影片及历史素材的授权以其各自来源为准。游戏使用独立安装的 [Godot Engine](https://godotengine.org/license/)。
