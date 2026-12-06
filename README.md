<p align="center"><img src="assets/logo.svg" width="96" alt="LONGDAO"></p>
<h1 align="center">LONGDAO · 龍纛</h1>
<p align="center">宋代社会背景下的开放世界战争角色扮演沙盒<br>Browser-native medieval Chinese action RPG sandbox</p>
<p align="center"><a href="https://github.com/ZJY-HSBL/LONGDAO/releases">Releases</a> · <a href="CHANGELOG.md">开发日志</a> · <a href="docs/ROADMAP.md">路线图</a></p>

## v0.2.0 — 青溪初行

LONGDAO 以骑马与砍杀式角色扮演、军队成长和即时战斗为目标。宋代提供社会、美术、装备与文化背景，而非强制复现 960–1279 年历史或以国家治理为核心。

当前入口为三维架空小镇青溪镇：可操控低多边形角色、第三人称镜头、步行/奔跑、碰撞滑动、接近交互点、触屏方向键。旧版战略地图独立保留于 campaign.html。场景为原创程序化几何原型，非严格历史复原；交互目前只显示说明，不包含实际交易、招募、骑乘或战斗。

## 运行

```sh
npx --yes serve .
```

打开服务器根地址。默认从 jsDelivr 加载固定版本 Three.js 0.160.1，须支持 WebGL 且可联网。若要离线运行，先安装依赖，再启动静态服务器，访问 `/?local=1`：

```sh
npm install
npx --yes serve .
```

WASD/方向键移动、Shift 奔跑、拖动场景调整视角、E 交互，触屏使用屏幕按钮。纯 HTML/CSS/JS，无需后端。Node.js 22+ 运行 `npm test`（纯逻辑测试无需安装依赖）。

## 架构

- `src/explore/`：三维探索控制器、场景几何、虚构城镇数据、渲染和输入。
- `src/world.js` / `src/scenario.js` / `src/main.js`：保留的战略原型逻辑。
- `tests/`：移动、碰撞、交互及既有战略逻辑测试。
- `docs/releases/`：版本说明。每次更新 VERSION、CHANGELOG、Release Notes；Actions 测试成功后自动发布预发行版。

旧版战略图的年代、道路、坐标及经济数值仍为玩法示意，不作为新版叙事设定。三维场景与旧版存档目前不互通。
