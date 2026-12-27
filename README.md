# Pocket76 - Pip-Boy Weight Breakdown

See what’s weighing you down. Pocket76 shows estimated weights for nine categories in two rows below the Pip-Boy item list, leaving the item preview clear.

**Fallout 76 for Windows · Steam 1.7.28.16 · Pocket76 1.1**

[Download on Nexus Mods / 在 Nexus Mods 下载](https://www.nexusmods.com/fallout76/mods/4703) · [简体中文](#简体中文) · [Build from source / 从源码构建](#build)

## What's new in 1.1

Pocket76 now checks for power armor parts stored on a chassis and uses your equipped perks to improve weight estimates. If the totals disagree, it checks the inventory in batches without selecting items or changing the preview.

To update from 1.0, close the game and replace `Pocket76.ba2`. Keep your existing INI entry.

## Reading the panel

Open the inventory tab in your Pip-Boy to refresh the estimates. The panel follows the game language and lists weapons, armor, apparel, food and drink, aid, junk, other ammo, energy ammo, and miscellaneous items. Weights display as whole numbers.

**Weight** shows your current carry weight as reported by the game. If the estimated total differs by 2 or more whole units, **Diff** shows the signed difference instead. For example, `Diff +3` means the estimate is 3 units higher. Pocket76 adds up the weights before dropping decimals, so the displayed categories may not add up to the total.

Right after loading into a world, give the game a few seconds and reopen the inventory. Armor and backpack reductions are inferred from item weights, so some estimates can still be off. For persistent differences, the local diagnostic log keeps up to seven days or 256 KiB of records without item or character names.

## Installation

1. Close Fallout 76. Install [xScal](https://www.nexusmods.com/fallout76/mods/4183) and the [Address Library](https://www.nexusmods.com/fallout76/mods/4298) for your game version.
2. Copy `Pocket76.ba2` into `Fallout76\Data`.
3. In `Documents\My Games\Fallout 76\Fallout76Custom.ini`, add `Pocket76.ba2` to the comma-separated `sResourceArchive2List` under `[Archive]`. Keep existing entries. If you use `HUDModLoader.ba2`, put Pocket76 immediately before it.

Pocket76 replaces `NewPipboyMenu.swf` and `NewPipboy_InvPage.swf`. Other mods that replace either file may conflict.

## 简体中文

**Pocket76 - 哔哔小子负重明细**

打开哔哔小子，一眼看出什么最占负重。Pocket76 在物品列表下方用两行显示武器、食物、弹药等九类物品的估算重量，不遮挡物品模型。

适用于 Windows Steam 版《辐射 76》1.7.28.16。

### 1.1 更新

现在会核对装在骨架上的动力甲部件，并结合已装备的减重卡估算负重。合计有偏差时，自动分批核对物品，不切换选中物品或预览模型。

从 1.0 更新时，退出游戏后替换 `Pocket76.ba2` 即可，原有 INI 设置保持不变。

### 查看负重

进入哔哔小子的「物品」页时，面板会刷新一次，文字跟随游戏语言。九类物品分别是武器、护甲、穿着、食物和饮料、药品、垃圾、其他弹药、能量弹药和其他物品。

「实重」显示游戏给出的当前负重。估算总重与实重的整数差达到 2 点时，最后一格会改为显示「偏差」。例如，`偏差 +3` 表示估算值比实重高 3 点。面板先加总再舍去小数，因此各类显示的整数相加可能与总重不同。

刚进入世界时，建议等几秒再重开物品页。护甲和背包的减重效果由物品重量推算，部分情况下仍会有偏差。本地排错日志最多保留 7 天、上限为 256 KiB，不记录物品名和角色名。

### 安装

1. 退出游戏，安装 [xScal](https://www.nexusmods.com/fallout76/mods/4183) 和与游戏版本匹配的 [Address Library](https://www.nexusmods.com/fallout76/mods/4298)。
2. 将 `Pocket76.ba2` 放入 `Fallout76\Data`。
3. 打开 `Documents\My Games\Fallout 76\Fallout76Custom.ini`，在 `[Archive]` 下的 `sResourceArchive2List` 中加入 `Pocket76.ba2`。保留已有条目，用英文逗号分隔。如果使用 `HUDModLoader.ba2`，将 `Pocket76.ba2` 紧挨着放在它前面。

Pocket76 会替换 `NewPipboyMenu.swf` 和 `NewPipboy_InvPage.swf`。其他替换相同文件的 Mod 可能会冲突。

<a id="build"></a>

## Build from source / 从源码构建

The build uses files from a local Fallout 76 installation. Run the following commands in PowerShell from the repository root with Python 3.11 and Haxe 4.3.7 on your PATH. Adjust the game path if needed.

构建时需要读取本机的《辐射 76》文件。将 Python 3.11 和 Haxe 4.3.7 加入 PATH，在仓库根目录打开 PowerShell，按实际安装位置调整游戏路径后运行以下命令。

```powershell
$env:FALLOUT76_DIR = 'C:\Program Files (x86)\Steam\steamapps\common\Fallout76'
$env:HAXE_EXE = (Get-Command haxe.exe).Source
.\build.ps1 -Python (Get-Command python.exe).Source
```

The script checks the game menu files, runs the tests, and writes the BA2 and ZIP to `dist\`.

脚本会检查游戏菜单文件、运行测试，并将 BA2 和 ZIP 写入 `dist\`。
