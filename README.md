# BattleLens 手法透镜

《魔兽世界：无限》简体中文客户端的战斗手法插件。根据角色当前装备、战斗天赋、职业、种族和已学技能，提示输出、治疗和坦克手法。支持 Steam Deck、通用手柄和 PC 键鼠。

**[下载插件 ZIP](https://github.com/Majere2016/BattleLens/releases/download/v0.1.0-beta.1/BattleLens-0.1.0-beta.1.zip)**　·　[下载离线预览](https://github.com/Majere2016/BattleLens/releases/download/v0.1.0-beta.1/BattleLens.html)　·　[版本与校验文件](https://github.com/Majere2016/BattleLens/releases/tag/v0.1.0-beta.1)　·　[完整说明](BattleLens/README.md)

![离线模拟示例，展示神圣牧师在 Steam Deck 布局下的条件卡](docs/preview.png)

*离线预览使用模拟角色和按键，可切换 11 个角色示例、单体/群体/应急及三种设备布局。游戏中显示实际技能图标。*

## 安装

1. 退出游戏，下载上方插件 ZIP，解压到 `World of Warcraft/_forever_/Interface/AddOns/`。
2. 确认文件层级是 `AddOns/BattleLens/BattleLens.toc`。如下载了 GitHub 的源码压缩包，只复制其中的 `BattleLens` 子目录。
3. 在角色选择界面启用插件。输入 `/blens` 显示或隐藏，输入 `/blens info` 检查识别结果。

无需其他插件。适用版本为 1.60.1，接口号 16001。

## 战斗中怎么用

| 职责 | 提示内容 |
| --- | --- |
| 输出 | 九职业的起手、持续伤害、资源和单体/群体选择 |
| 治疗 | 牧师、德鲁伊、圣骑士和萨满祭司的急救、群疗、续航 |
| 坦克 | 战士、熊德、防骑的接怪、仇恨和减伤。萨满可手选小队临时坦克 |

可读数据充足时，首行显示即时建议。客户端限制读取血量、光环或冷却时，会显示按当前角色生成的**条件卡**。请按使用时机选招，整场战斗都可能处于这个模式。插件只提供提示，选人和施法由玩家完成。

- Steam Deck 可用 `/blens deck`，手柄用 `/blens pad`，键鼠用 `/blens pc`。
- 在按键设置中搜索「手法透镜」，可将翻页和应急绑定到方便触发的按键。Steam Input 模拟键盘时按游戏识别的键盘键显示。
- `/blens compact` 切换两行和四行，`/blens rescue` 打开应急手法，再次使用返回原场景。

## 开发和验证

需要 Python 3 和 Lua 5.1。在仓库根目录执行以下命令，脚本会从 ZIP 解压插件后运行模拟测试。

```sh
python3 BattleLens-dev/package.py lua5.1
```

生成离线预览另需 Python 包 `lupa`。安装后运行 `python3 BattleLens-dev/preview.py`。

当前为测试版。已通过 Lua 5.1 模拟测试和离线预览布局检查，尚未在真实游戏客户端、Steam Deck 或实体手柄上验证。
