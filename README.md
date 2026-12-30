# Pocket76 · Pip-Boy Weight Breakdown (All Languages)

**2.0.3 · 2026-12-29** · Fallout 76 for Windows · Steam 1.7.28.16 · 13 languages / 13 种语言

**[Download 2.0.3 / 下载正式版](https://github.com/Firepanda415/Pocket76/releases/download/v2.0.3-2026-12-29/Pocket76-2.0.3-2026-12-29-FO76-1.7.28.16.zip)** · [Nexus Mods](https://www.nexusmods.com/fallout76/mods/4703) · [Release 2.0.3](https://github.com/Firepanda415/Pocket76/releases/tag/v2.0.3-2026-12-29) · [简体中文](#简体中文) · [Build / 构建](#build)

**Dependencies / 前置** · [xScal 0.7.45+](https://www.nexusmods.com/fallout76/mods/4183) · [Address Library](https://www.nexusmods.com/fallout76/mods/4298)

## English

See what's weighing you down. Open **any Pip-Boy tab** for a two-row breakdown of weapons, armor, apparel, food and drink, aid, junk, ballistic ammo, energy ammo and other items. The panel follows your game language and stays visible as you switch tabs.

![Pocket76 showing nine weight categories and 258 total weight on the Weapons tab](screenshots/Pocket76-2.0-2026-12-28-en.png)

### If you see Diff

**Weight** is your actual carry weight. **Diff** appears when the estimate is off by 2 or more whole units. Give the game a few seconds after loading or changing perks or gear. If it persists, **move junk into a Stash Box or Scrapbox** and reopen the Pip-Boy.

### Installation - First install · 2.0 · 2026-12-28

1. Install [xScal 0.7.45 or newer](https://www.nexusmods.com/fallout76/mods/4183) and the [Address Library](https://www.nexusmods.com/fallout76/mods/4298) for your game version.
2. Extract `Pocket76.ba2` to `Fallout76\Data`.
3. In `Documents\My Games\Fallout 76\Fallout76Custom.ini` (Steam), append `,Pocket76.ba2` to `sResourceArchive2List` under `[Archive]`. Keep the other entries. If the file or section is missing, create it. For an empty list, use this without a leading comma.

```ini
[Archive]
sResourceArchive2List=Pocket76.ba2
```

### Updating from 2.0.x

Close the game and replace `Fallout76\Data\Pocket76.ba2`. Keep the existing INI entry. If you use a mod manager, update through that manager.

### Installation - Updating from 1.0 or 1.1 · through 2026-12-27

Update xScal and replace the old BA2. Keep one INI entry. Remove renamed copies and their entries. If a mod manager installed the old version, uninstall it there first.

### Compatibility (2.0 and later)

This mod does not modify or replace any original game files or dependency files. Version 2.0 contains only `interface/Pocket76.swfxl`. No HUDModLoader, special load order or edits to `xscal.ini` or `hudmodloader.ini` are required.

### Compatibility (1.x)

1.x replaced `interface/NewPipboyMenu.swf` and `interface/NewPipboy_InvPage.swf`. Replacing the old BA2 with version 2.0 removes both overrides and resolves the file conflict with Camp Swap Lock.

### Uninstall (1.x and 2.0)

Remove `Pocket76.ba2` from the INI list and delete `Fallout76\Data\Pocket76.ba2`. For a managed install, uninstall through your manager and check the INI. Leave shared dependencies and SWF files alone. You may also delete `Data\modsdata\pocket76weights.json` if present.

## 简体中文

打开**哔哔小子的任意页面**，两行看清什么最占负重。面板按武器、护甲、穿着、食饮、药品、垃圾、实弹、能量弹药和其他物品显示估算重量。文字跟随游戏语言，切换页面时面板保持显示。

![哔哔小子装甲页下方的九类物品负重和实重 258](screenshots/Pocket76-2.0-2026-12-28-zh-CN.png)

### 出现偏差时

「实重」是游戏给出的当前负重。整数差达到 2 点时会显示「偏差」。刚进世界、换卡或穿脱装备后先等几秒。若仍有偏差，试将背包里的垃圾存入**储藏箱或分解箱**，再打开哔哔小子查看。

### 安装步骤 - 首次安装 · 2.0（2026-12-28 和之后的文件）

1. 安装 [xScal 0.7.45 或更新版本](https://www.nexusmods.com/fallout76/mods/4183)和与游戏版本匹配的 [Address Library](https://www.nexusmods.com/fallout76/mods/4298)。
2. 将 `Pocket76.ba2` 解压到 `Fallout76\Data`。
3. Steam 版打开 `文档\My Games\Fallout 76\Fallout76Custom.ini`，在 `[Archive]` 下的 `sResourceArchive2List` 末尾追加 `,Pocket76.ba2`。使用英文逗号，保留其他条目。文件或分组不存在时再新建。首次添加 Mod 时按下面两行填写，不加前导逗号。

```ini
[Archive]
sResourceArchive2List=Pocket76.ba2
```

### 从 2.0.x 升级

退出游戏，覆盖 `Fallout76\Data\Pocket76.ba2`，保留原来的 INI 条目。若使用 Mod 管理器安装，请通过同一管理器更新。

### 安装步骤 - 从 1.0 或 1.1 升级（2026-12-27 及以前的文件）

退出游戏，先更新 xScal，再覆盖旧版 BA2。INI 中保留一条 `Pocket76.ba2` 即可。若以前改过文件名，清掉旧副本和对应条目。若旧版由 Mod 管理器安装，先通过管理器卸载旧版。

### 兼容性（2.0 及以上）

本 Mod 在 2.0 及以上版本不修改或替换任何游戏原版文件及前置 Mod 的文件。2.0 包内只有 `interface/Pocket76.swfxl`。无需 HUDModLoader 或特殊排序，不用修改 `xscal.ini` 和 `hudmodloader.ini`。

### 兼容性（1.x）

1.x 替换了 `interface/NewPipboyMenu.swf` 和 `interface/NewPipboy_InvPage.swf`。用 2.0 版 BA2 覆盖旧文件，即可移除这两处替换，解决与 Camp Swap Lock 的同名文件冲突。

### 卸载（1.x 和 2.0 通用）

从 INI 列表移除 `Pocket76.ba2`，删除 `Fallout76\Data\Pocket76.ba2`。若用 Mod 管理器安装，通过管理器卸载后检查 INI 即可。保留共用前置，无需单独删除 SWF 文件。如需清理本地日志，可删除 `Data\modsdata\pocket76weights.json`（如有）。

<a id="build"></a>

## Build from source / 从源码构建

The build uses files from a local Fallout 76 installation. Run the following commands in PowerShell from the repository root with Python 3.11 and Haxe 4.3.7 on your PATH. Adjust the game path if needed.

构建时需要读取本机的《辐射 76》文件。将 Python 3.11 和 Haxe 4.3.7 加入 PATH，在仓库根目录打开 PowerShell，按实际安装位置调整游戏路径后运行以下命令。

```powershell
$env:FALLOUT76_DIR = 'C:\Program Files (x86)\Steam\steamapps\common\Fallout76'
$env:HAXE_EXE = (Get-Command haxe.exe).Source
.\build.ps1 -Python (Get-Command python.exe).Source
```

The script runs the tests, verifies the single HUD asset and writes the BA2 and ZIP to `dist\`.

脚本会运行测试，确认包内只有独立 HUD 文件，并将 BA2 和 ZIP 写入 `dist\`。

For a weight mismatch, [check ammo and explosives first](docs/weight-troubleshooting.md). The guide covers the card and armor rules, anonymous logs and offline tests.

负重出现偏差时，[优先排查弹药和爆炸物](docs/weight-troubleshooting.md)。先核对卡牌和护甲的生效范围，再检查其余分类。

### Developer builds / 开发版开关

Run `.\build.ps1 -Dev` and press **1** for debug, **2** for release, or **Esc** to cancel. For a non-interactive build use `.\build.ps1 -D` for debug or `.\build.ps1` for release. The switch controls compilation only. No game key is bound. Change `$debugLabel` in `build.ps1` to update the debug banner, log prefix and ZIP name together.

运行 `.\build.ps1 -Dev`，按 **1** 构建 debug 包，按 **2** 构建普通包，按 **Esc** 取消。也可直接运行 `.\build.ps1 -D` 构建 debug 包，或运行 `.\build.ps1` 构建普通包。开关只在构建时生效，不占用游戏按键。更新 debug 编号时只需修改 `build.ps1` 中的 `$debugLabel`，顶部数据条、日志前缀和 ZIP 文件名会一起更新。

### Diagnostic build / 诊断版

To build the development package separately, use the same environment as above. Close the game before deploying. The installer enables only the test archive and keeps the release file on disk.

使用上面的构建环境单独编译诊断版。部署前退出游戏。脚本只启用测试包，保留正式版文件。

```powershell
.\build.ps1 -Diagnostics -Python (Get-Command python.exe).Source
.\deploy.ps1 -TestPackage
```

Open any Pip-Boy tab and wait two seconds. Check `Fallout76\xscal.log` for `Pocket76 D`. The number after `#` groups entries for one visit. Close and reopen the Pip-Boy to check the next visit.

打开哔哔小子的任意页面，停留两秒。在 `Fallout76\xscal.log` 中搜索 `Pocket76 D`，按 `#` 后面的编号核对同一次打开的记录。关闭哔哔小子再重新打开，核对下一次的记录。

| Field / 字段 | Meaning / 含义 |
| --- | --- |
| GAME | Game carry weight / 游戏报告的当前负重 |
| SUM | Sum of the nine categories / 九个分类合计 |
| HUD | Independent sum of HUD stacks before grouping / 不分类直接累加的物品重量 |
| DRAW | Panel update finished. Check the screenshot for actual visibility. / 已执行绘制，是否可见仍需对照截图 |
| FAILED | The affected step and available error code / 失败的步骤及可用的错误码 |

HUD shows the original item list total. SUM includes any verified adjustment. Search for `audit` to see the stack check, card rates and outcome. The diagnostic build omits account names, item labels and handles.

HUD 是游戏物品列表的原始合计，SUM 是核对后的分类合计。在日志里搜索 `audit` 可查看各类堆叠数量核对结果、卡牌减重后的剩余比例和核对结果。诊断版不记录账号名、物品名称或物品编号。
