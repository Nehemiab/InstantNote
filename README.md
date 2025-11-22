# InstantNote（HarmonyOS 便签/速记）

一个使用 ArkTS/ETS 开发的轻量级便签应用，聚焦“快速记录 + 简洁编辑”。支持文本块、图片块、撤销/重做、自动保存，以及跟随系统的浅/深色主题。应用包名：`com.example.instantnote`。

## 功能特性
- 快速新建：首页一键新建，标题必填，支持可选标签与预览文案。
- 列表浏览：按最后更新时间倒序展示标题、预览与标签。
- 长按删除：在列表卡片或编辑器内容块上长按可删除。
- 富文本块：支持“文本块 + 图片块”的分块编辑，块间插入与顺序管理更灵活。
- 图片来源：
  - 从系统相册选择图片（优先）。
  - 或插入内置演示资源（`background`/`foreground`/`startIcon`）。
- 撤销/重做：编辑器内提供撤销、重做栈（各保留最近若干步）。
- 自动保存：输入或结构变更后短延时自动保存到 AppStorage。
- 主题适配：跟随系统颜色模式，提供独立的浅/深色配色方案。

## 截图（/assets）
> 更多截图请查看仓库根目录下的 `assets` 文件夹。

浅色主题（部分）：

<p align="center">
  <img alt="Light 1" src="assets/B_1.png" width="30%" />
  <img alt="Light 2" src="assets/B_2.png" width="30%" />
  <img alt="Light 3" src="assets/B_3.png" width="30%" />
</p>
<p align="center">
  <img alt="Light 4" src="assets/B_4.png" width="30%" />
  <img alt="Light 5" src="assets/B_5.png" width="30%" />
  <img alt="Light 6" src="assets/B_6.png" width="30%" />
</p>

深色主题（部分）：

<p align="center">
  <img alt="Dark 1" src="assets/D_1.png" width="30%" />
  <img alt="Dark 2" src="assets/D_2.png" width="30%" />
  <img alt="Dark 3" src="assets/D_3.png" width="30%" />
</p>
<p align="center">
  <img alt="Dark 4" src="assets/D_4.png" width="30%" />
  <img alt="Dark 5" src="assets/D_5.png" width="30%" />
  <img alt="Dark 6" src="assets/D_6.png" width="30%" />
</p>

## 目录结构（节选）
- `entry/src/main/ets/pages/Index.ets`：首页列表与“新建便签”浮层；长按删除；进入编辑页。
- `entry/src/main/ets/pages/EditMemo.ets`：编辑器（文本/图片块插入、撤销/重做、自动保存、相册选择）。
- `entry/src/main/ets/common/MemoModel.ets`：数据模型、默认样例、块工具方法与预览生成。
- `entry/src/main/ets/entryability/EntryAbility.ets`：入口 Ability（Stage 模型）。
- `entry/src/main/ets/entrybackupability/EntryBackupAbility.ets`：备份扩展（已注册，示例打点）。
- `entry/src/main/resources/`：资源（多态颜色、媒体、字符串等）。
- `AppScope/app.json5`：应用级配置（`bundleName`、版本等）。
- `entry/src/main/module.json5`：模块配置（页面、Ability、扩展等）。
- `assets/`：项目截图与演示图片资源。

## 环境与依赖
- 开发工具：推荐使用 DevEco Studio（最新稳定版）。
- 平台与语言：HarmonyOS（ArkTS/ETS，Stage 模型）。
- 包管理与构建：`ohpm`、`hvigor`（项目内已包含 `hvigorfile.ts`）。

## 快速开始
1. 克隆本仓库：
   ```bash
   git clone <your-repo-url>
   ```
2. 安装依赖（根目录，必要时在 `entry/` 再执行一次）：
   ```bash
   ohpm install
   ```
3. 使用 DevEco Studio 打开项目：
   - 选择运行目标（模拟器或真机）。
   - 选择 `entry` 模块并点击运行。

> 说明：命令行构建方式会因本地环境而异，通常建议在 DevEco Studio 内进行调试与打包。

## 运行与调试
- 首次运行会通过 `ensureMemoStoreInitialized()` 向 AppStorage 写入示例数据，便于直接体验。
- 首页支持：
  - 长按卡片删除该条便签。
  - 点击卡片进入编辑页。
- 编辑页支持：
  - 工具栏“Back/Undo/Redo/+（插入文本）/Insert（插入图片）”。
  - 文本块失焦时会清理空块；长按块可删除。
  - 从系统相册选图失败时，会回退使用内置图片资源序列。
  - 自动保存会在短延时后触发；离开页面会先行刷新待保存内容。

## 数据存储与备份
- 当前 Demo 将数据保存在 `AppStorage`（运行期数据）。如果需要跨进程/跨重启持久化，建议后续接入 `Preferences` 或 `RDB`。
- 备份扩展（`EntryBackupAbility`）已在模块中注册，并提供示例打点；如需实际的云/本地备份，请在该扩展中补充具体读写逻辑并调整 `backup_config.json`。

## 测试
- 项目内已集成 Hypium/Hamock 依赖，并在 `entry/src/test/` 与 `entry/src/ohosTest/` 提供了示例测试用例。可在 DevEco Studio 的对应测试配置下运行。

## 路线图（建议）
- 本地持久化：接入 `Preferences` 或 `RDB`；提供导入/导出。
- 搜索与筛选：按标题/标签/内容搜索，支持标签过滤。
- 排序与置顶：支持置顶与多种排序策略。
- 多媒体增强：图片说明/裁剪；音频块（语音速记）。
- 同步与备份：完善备份扩展，对接云端存储。
- 国际化：中英双语资源与自动适配。

## 致谢
- HarmonyOS ArkTS/ETS 生态与工具链。
- DevEco Studio、ohpm、hvigor 提供的开发体验。

> 如需更多说明，请查看 `Overview.md` 与 `plan.md`，或在 Issue 中反馈需求。

