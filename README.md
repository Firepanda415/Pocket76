# Pocket76 · Pip-Boy Weight Breakdown

**2.0 · 2026-12-28** · Fallout 76 for Windows · Steam 1.7.28.16 · 13 languages

[Download 2.0 / 下载正式版](https://github.com/Firepanda415/Pocket76/releases/download/v2.0-2026-12-28/Pocket76-2.0-2026-12-28-FO76-1.7.28.16.zip) · [Nexus Mods](https://www.nexusmods.com/fallout76/mods/4703) · [简体中文](#简体中文) · [Build / 构建](#build)

## English

Open **Pip-Boy → ITEM** to see what's weighing you down. Two rows show estimated weights for weapons, armor, apparel, food and drink, aid, junk, ballistic ammo, energy ammo and other items. The panel follows your game language and updates without changing your selection.

![Pocket76 showing carry weight by category below the Pip-Boy inventory](screenshots/Pocket76-2.0-2026-12-28-en.jpg)

### First install · 2.0 · 2026-12-28

1. Close Fallout 76. Install [xScal](https://www.nexusmods.com/fallout76/mods/4183) **0.7.45 or newer** and the [Address Library](https://www.nexusmods.com/fallout76/mods/4298) for your game version.
2. Extract `Pocket76.ba2` into `Fallout76\Data`.
3. Open `Documents\My Games\Fallout 76\Fallout76Custom.ini` (Steam). Under `[Archive]`, add `Pocket76.ba2` once to `sResourceArchive2List`. Keep existing entries and separate them with commas.

If the list is missing, add `sResourceArchive2List=Pocket76.ba2` under `[Archive]`. Create the file or section only if needed.

### Upgrading from 1.0 or 1.1 · through 2026-12-27

Close the game, update xScal and replace the old `Pocket76.ba2`. Keep its existing INI entry. If a mod manager installed 1.x, remove that copy through the manager first. Remove any renamed Pocket76 copies and their INI entries. No need to delete individual SWF files.

### If the weights look wrong

**Weight** is the game's total. **Diff** appears when the estimate differs by at least 2 whole units. Wait a few seconds after loading, swapping perks or changing power armor. If the difference persists, **move some junk to a Stash Box or Scrapbox**, then reopen ITEM.

Category numbers drop decimals after summing, so the visible numbers may not add up to Weight. Pocket76 keeps up to seven days or 256 KiB of local weight logs.

### Compatibility

2.0 uses [xScal's HUD loader](https://dcma.pl/xscal/api/hud-mods.html). The archive contains only `interface/Pocket76.swfxl`. It needs no HUDModLoader, special load order or edits to `xscal.ini` or `hudmodloader.ini`.

1.x replaced `interface/NewPipboyMenu.swf` and `interface/NewPipboy_InvPage.swf`. Replacing the old archive removes both overrides and the shared-file conflict with Camp Swap Lock. Other HUD panels can still overlap on screen.

### Uninstall · 1.x and 2.0

Close the game. Remove `Pocket76.ba2` from the INI list and delete only `Fallout76\Data\Pocket76.ba2`, or uninstall it through your mod manager and check the list. Keep shared dependencies and other mods' files. If present, `Data\modsdata\pocket76weights.json` is an optional local log you can delete.

## 简体中文

**Pocket76 · 哔哔小子负重明细** · 2.0 · 2026-12-28 · Steam 1.7.28.16 · 支持 13 种语言

打开**哔哔小子 → 物品**，两行就能看出什么最占负重。面板按武器、护甲、穿着、食饮、药品、垃圾、实弹、能量弹药和其他物品显示估算重量，跟随游戏语言自动更新，不会切换选中的物品。

![哔哔小子负重明细，显示九类物品和当前负重](screenshots/Pocket76-2.0-2026-12-28-zh-CN.jpg)

### 首次安装 · 2.0 · 2026-12-28

1. 退出游戏。安装 [xScal](https://www.nexusmods.com/fallout76/mods/4183) **0.7.45 或更新版本**，以及与游戏版本匹配的 [Address Library](https://www.nexusmods.com/fallout76/mods/4298)。
2. 将 `Pocket76.ba2` 解压到 `Fallout76\Data`。
3. Steam 版打开 `文档\My Games\Fallout 76\Fallout76Custom.ini`，在 `[Archive]` 下的 `sResourceArchive2List` 末尾加上 `,Pocket76.ba2`。保留已有条目，用英文逗号分隔，只添加一次。

如果没有这一行，在 `[Archive]` 下写入 `sResourceArchive2List=Pocket76.ba2`。文件或分组不存在时再新建。

### 从 1.0 或 1.1 升级 · 2026-12-27 及以前

退出游戏，先更新 xScal，再用新版覆盖原来的 `Pocket76.ba2`，保留已有的 INI 条目。如果旧版由 Mod 管理器安装，先在管理器中移除旧版。若以前给 Pocket76 改过文件名，清掉旧副本和对应条目。无需单独删除 SWF 文件。

### 负重有偏差时

**实重**是游戏给出的总重。估算与实重的整数差达到 2 点时会显示**偏差**。刚进世界、换卡或穿脱动力甲后，先等几秒。如果仍有偏差，试将背包里的垃圾存入**储藏箱或分解箱**，再打开「物品」查看。

每类重量先求和再舍去小数，因此屏幕上的整数相加可能与实重不同。负重日志只保存在本机，最多保留 7 天，上限为 256 KiB。

### 兼容性

2.0 由 [xScal 直接加载](https://dcma.pl/xscal/api/hud-mods.html)，包内只有 `interface/Pocket76.swfxl`。无需 HUDModLoader，无需特殊排序，也不用修改 `xscal.ini` 或 `hudmodloader.ini`。

1.x 会替换 `interface/NewPipboyMenu.swf` 和 `interface/NewPipboy_InvPage.swf`。覆盖旧包后，这两项替换会一并移除，解决了与 Camp Swap Lock 的同名文件冲突。其他 HUD 面板仍可能在屏幕上重叠。

### 卸载 · 1.x 和 2.0 通用

退出游戏，从 INI 列表移除 `Pocket76.ba2`，只删除 `Fallout76\Data\Pocket76.ba2`。若用 Mod 管理器安装，在管理器里卸载后检查 INI 列表即可。保留共用前置和其他 Mod 的文件。如需清理本地日志，可删除 `Data\modsdata\pocket76weights.json`（如有）。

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

Open the Pip-Boy inventory and wait two seconds. Check `Fallout76\xscal.log` for `Pocket76 D`. The number after `#` groups entries for one visit. Repeat in the same session if needed.

打开哔哔小子的「物品」页，停留两秒。在 `Fallout76\xscal.log` 中搜索 `Pocket76 D`，按 `#` 后面的编号核对同一次打开的记录。可在同一局内重复测试。

| Field / 字段 | Meaning / 含义 |
| --- | --- |
| GAME | Game carry weight / 游戏报告的当前负重 |
| SUM | Sum of the nine categories / 九个分类合计 |
| HUD | Independent sum of HUD stacks before grouping / 不分类直接累加的物品重量 |
| DRAW | Panel update finished. Check the screenshot for actual visibility. / 已执行绘制，是否可见仍需对照截图 |
| FAILED | The affected step and available error code / 失败的步骤及可用的错误码 |

HUD shows the original item list total. SUM includes any verified adjustment. Search for `audit` to see the stack check, card rates and outcome. The diagnostic build omits account names, item labels and handles.

HUD 是游戏物品列表的原始合计，SUM 是核对后的分类合计。在日志里搜索 `audit` 可查看各类堆叠数量核对结果、卡牌减重后的剩余比例和核对结果。诊断版不记录账号名、物品名称或物品编号。
