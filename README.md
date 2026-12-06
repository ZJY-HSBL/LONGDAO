<p align="center"><img src="assets/logo.svg" width="96" alt="LONGDAO"></p>
<h1 align="center">LONGDAO · 龍纛</h1>
<p align="center">宋代社会背景下的开放世界战争角色扮演沙盒<br>Historical warfare & open-world action RPG · 1127</p>
<p align="center"><a href="https://github.com/ZJY-HSBL/LONGDAO/releases">Releases</a> · <a href="CHANGELOG.md">开发日志</a> · <a href="docs/ROADMAP.md">路线图</a></p>

## 新开发方向：1127 · 建炎元年

不再限定 HTML/CSS/JavaScript。优先评估正式游戏引擎、骨骼动画、真实比例角色和可合法再分发的三维素材；原生客户端为品质优先目标，浏览器试玩及现有部署继续保留。最低长期系统目标为《钢铁之躯2：新大陆》，长期品质参考《骑马与砍杀2》。详见 [产品与技术基线](docs/GAME_DESIGN.md)。新建独立 Godot 原生战役预览；尚无新引擎即时战斗。

## 已发布旧原型：v0.3.0 — 青溪之围

LONGDAO 以骑马与砍杀式角色扮演、军队成长和即时战斗为目标。宋代提供社会、美术、装备与文化背景，而非强制复现 960–1279 年历史或以国家治理为核心。

默认入口为可重复游玩的青溪渡口战斗原型：第三人称近战、马匹上下马、敌我 AI、跟随/坚守/冲锋、胜负结算、招募与兵刃升级及本地进度。旧三维小镇保留在 village.html，战略原型保留于 campaign.html。美术为原创程序化风格化几何，非严格历史复原。

## 运行

```sh
npm install
npm run build
npx --yes serve dist
```

打开静态服务器地址。构建会将固定版本 Three.js 0.160.1 复制进 dist/vendor，游戏运行时不再依赖 CDN。也可直接解压 Release 的 longdao-site.tar.gz 并使用任意静态 HTTP 服务器。

WASD/方向键移动、Shift 加速、鼠标左键/F 挥刀、右键/Q 格挡、E 上下马、1/2/3 指挥；右键拖动视角，触屏使用屏幕按键及拖动视角。纯 HTML/CSS/JS，无需后端。Node.js 22+ 运行 `npm test`（纯逻辑测试无需安装依赖）。

## 架构

- `src/explore/`：三维探索控制器、场景几何、虚构城镇数据、渲染和输入。
- `src/world.js` / `src/scenario.js` / `src/main.js`：保留的战略原型逻辑。
- `tests/`：移动、碰撞、交互及既有战略逻辑测试。
- `docs/releases/`：版本说明。每次更新 VERSION、CHANGELOG、Release Notes；Actions 测试成功后自动发布预发行版。

旧版战略图的年代、道路、坐标及经济数值仍为玩法示意，不作为新版叙事设定。三维场景与旧版存档目前不互通。

## 生产部署

采用独立子域名 HTTPS 根路径，详见 [部署手册](docs/DEPLOYMENT.md)。CI 自动发布构建产物；只有配置专用 SSH 凭证、固定主机公钥并启用 LONGDAO_DEPLOY_ENABLED 后，才会部署到 Ubuntu/Nginx 并校验公开版本。未配置前部署作业跳过，不表示网站已经上线。

在线试玩：https://longdao.haishengbulang.cn/ 。战斗为有限场景原型，不是无缝开放世界。

## v0.4.0 · 1127 原生战役预览

Godot 4.4.1 / GDScript 工程位于 `native/`。打开 project.godot，或下载 [Release](https://github.com/ZJY-HSBL/LONGDAO/releases/tag/v0.4.0) 的 Windows/Linux 构建（仅在 CI 成功发布后可用）。支持城镇行军、粮食交易、招募、委托、遭遇自动结算及独立存档。仍是二维战役测试，不是新三维游戏。详见 [DEV-0001](docs/devlog/DEV-0001.md)。
