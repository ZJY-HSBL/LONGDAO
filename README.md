<p align="center"><img src="assets/logo.svg" width="96" alt="LONGDAO"></p>
<h1 align="center">LONGDAO · 龍纛</h1>
<p align="center">历史为基，天命由人。<br>Browser-native historical warfare sandbox · 960–1279</p>
<p align="center"><a href="https://github.com/ZJY-HSBL/LONGDAO/releases">Releases</a> · <a href="CHANGELOG.md">开发日志</a> · <a href="docs/ROADMAP.md">路线图</a></p>

## 当前版本：v0.1.0 — 陈桥天命（原型）

以两宋及同期政权为背景的独立历史沙盒项目。首版是二维 SVG 战略原型，不是已完成的三维战斗游戏。

- 960 年建隆开局：12 个政权/地方势力、20 座城镇、27 条道路。
- Dijkstra 路径规划、时间控制、行军、军粮消耗、募兵、差事及简单粮价变化。
- 本地存档、JSON 导入导出、移动端响应式布局。
- HTML / CSS / 原生 JavaScript；无后端、无第三方运行依赖。

## 本地运行

使用任意静态 HTTP 服务器打开仓库根目录（ES Modules 不支持直接双击 HTML 的所有浏览器）。例如使用 Node.js：

```sh
npx --yes serve .
```

也可使用 VS Code Live Server。测试：`npm test`（Node.js 22+，无须安装依赖）。

## 架构

`src/scenario.js` 历史开局数据 · `src/world.js` 纯逻辑状态与演算 · `src/main.js` UI 与地图 · `styles/game.css` 视觉系统 · `tests/` 自动化测试。

历史参考：[北宋统一战争](https://www.gjzc.cn/content/61b4521a4d0d1)。城镇坐标、道路、起始日、经济及军队数值均为玩法示意，不代表史实疆界、精确地理或真实物价；当前日期使用公历推演而非宋代历法。未加入即时战斗、动态领土、外交及家族系统。

## 版本管理

每个可测试版本更新 VERSION、CHANGELOG 和对应 release notes；GitHub Actions 在 main 的 VERSION 变更时先执行测试，再创建不可重复覆盖的同名 GitHub Release（当前为预发行版）。若自动发布未运行，请从 Releases 页面以该版本提交创建标签并发布。开发日志见 [CHANGELOG](CHANGELOG.md)。
