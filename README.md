# AzurLua-JP-Pack (`v0.2.19` 日服 / 多服纯净便携适配版)

> [!WARNING]
> **重要免责声明 / IMPORTANT DISCLAIMER**
>
> **本项目仅用于学习、研究与技术交流，为非官方第三方开源项目。使用风险由使用者自行承担。**
>
> 风险包括但不限于：**账号警告、限制或封禁；游戏崩溃、卡顿或无法启动；进度、配置或文件损坏与丢失；模组冲突、游戏版本更新后失效，以及由此产生的其他损失。**
>
> 作者及维护者不保证项目的安全性、稳定性、兼容性或持续可用性；在适用法律允许的最大范围内，**不对上述后果及相关损失承担责任**。使用前请自行了解并遵守适用法律、游戏用户协议及平台规则，备份重要数据。
>
> **Educational and research purposes only. Unofficial project; use at your own risk. No warranty or liability to the fullest extent permitted by applicable law.** 完整条款见 [DISCLAIMER.md](DISCLAIMER.md)。

> [!NOTE]
> **上游归属与纯净原则**：本适配包基于 **horizon8964** 的开源项目 **AzurLua v0.2.19**（[MIT License](LICENSE)）打包并补充日服 / 多服双代理安装脚本。遵循上游原则，**本发布包不包含任何第三方 Lua Mod**，需要使用的模组请前往各模组独立仓库下载后在管理器中导入。

## 核心改动（相比原版）

- **双代理适配（`xinput1_3.dll` + `xinput1_4.dll`）**：针对日服客户端（`AzurPromiliaJP.exe`）实测优先加载 `xinput1_3.dll` 的情况，`install_jp.ps1` 自动同时部署双代理，通吃日服、国服及各版本 Win10 / Win11。
- **安装前环境自检**：自动解除 Windows 下载文件锁定（Zone.Identifier）、检测 QQ `FileRecv` 等异常目录与杀软误删 `AzurLuaHost.0.2.2.dll`、自动识别同级日服官方启动器（`AZUPRO_JP_Gamelauncher.exe`）。
- **一键安装与无痕卸载**：提供 `日服一键安装.bat` 与 `卸载注入文件.bat`，卸载时干净清理游戏目录下的 `xinput1_3.dll`、`xinput1_4.dll` 与 `azurlua-bootstrap.ini`。

## 下载与使用

前往本仓库 **Releases** 下载 `AzurLuaModLoader_v0.2.19_JP_Clean.zip`（建议核对 `SHA256SUMS.txt`）：

1. 将压缩包完整解压至普通英文目录（例如 `D:\AzurLuaModLoader`），**切勿**在压缩包内或 QQ 接收目录直接运行。
2. 彻底退出游戏，双击 **`日服一键安装.bat`**，选中游戏主程序 **`AzurPromiliaJP.exe`**（或国服 `AzurPromilia.exe`，同目录必须可见 `GameAssembly.dll`，切勿选成启动器）。
3. 提示安装成功后，通过官方启动器正常启动游戏进入大世界即可生效。
4. 双击 **`AzurLuaModManager.exe`** 点击 **导入 Lua 模组** 导入所需的 Mod ZIP 并勾选启用（游戏内默认按 `Insert` 呼出菜单）。

## 常用独立 Mod 链接

- **全图雷达与自动开箱（`world.radar.beta` + `ChestRunner`）**：[Infe1/AzurLua-WorldRadar](https://github.com/Infe1/AzurLua-WorldRadar)
- **特殊奇波距离提示（`kibo.hudrange`，作者 AhKiu69）**：[AhKiu69/azurpromilia-kibo-hud-range](https://github.com/AhKiu69/azurpromilia-kibo-hud-range)

## 致谢与许可

- 核心加载器与管理器版权归原作者 **horizon8964** 所有，遵循 [MIT License](LICENSE)。
- 第三方组件许可见 `licenses/Lua.txt` 与 `licenses/MinHook.txt`。

## 完整源码说明 / Source Code

本仓库已包含上游 **AzurLua v0.2.19**（原作者 **horizon8964**，MIT License，同步自镜像 [CarolBcsi/AzurLua](https://github.com/CarolBcsi/AzurLua) `4098b9e`）的完整构建源码，方便审计、二次开发或自行编译：

- `native/`：C++ 宿主核心（`AzurLuaHost`）与 Lua VM 桥接
- `proxy/`：XInput 代理 DLL（`xinput_proxy.cpp`）及导出表转发构建脚本
- `manager/`：C# Mod 管理器（`AzurLuaModManager`）与在线目录桥接
- `runtime/`：Lua 运行时引导脚本（`bootstrap.lua`）
- `launcher/`、`installer/`：启动器集成与原版安装脚本
- `vendor/`：内置第三方依赖源码（Lua / MinHook）
- `build.ps1` / `native-build.cmd`：本地 Visual C++ 构建脚本

本仓库在原版 v0.2.19 基础上额外维护了根目录下的日服/多区双代理一键安装与卸载脚本（`install_jp.ps1`、`日服一键安装.bat`、`卸载注入文件.bat`、`使用说明_日服.txt`），解决日服/外服客户端加载 `xinput1_3.dll` 与 `xinput1_4.dll` 的兼容问题。
