<p align="center"><img src="assets/logo.svg" width="96" alt="LONGDAO"></p>
<h1 align="center">LONGDAO · 龍纛</h1>
<p align="center">宋代社会背景下的开放世界战争角色扮演沙盒<br>Browser-native medieval Chinese action RPG sandbox</p>
<p align="center"><a href="https://github.com/ZJY-HSBL/LONGDAO/releases">Releases</a> · <a href="CHANGELOG.md">开发日志</a> · <a href="docs/ROADMAP.md">路线图</a></p>

## v0.2.2 — 独立游戏站点

LONGDAO 以骑马与砍杀式角色扮演、军队成长和即时战斗为目标。宋代提供社会、美术、装备与文化背景，而非强制复现 960–1279 年历史或以国家治理为核心。

当前入口为三维架空小镇青溪镇：可操控低多边形角色、第三人称镜头、步行/奔跑、碰撞滑动、接近交互点、触屏方向键。旧版战略地图独立保留于 campaign.html。场景为原创程序化几何原型，非严格历史复原；交互目前只显示说明，不包含实际交易、招募、骑乘或战斗。

## 运行

```sh
npm install
npm run build
npx --yes serve dist
```

打开静态服务器地址。构建会将固定版本 Three.js 0.160.1 复制进 dist/vendor，游戏运行时不再依赖 CDN。也可直接解压 Release 的 longdao-site.tar.gz 并使用任意静态 HTTP 服务器。

WASD/方向键移动、Shift 奔跑、拖动场景调整视角、E 交互，触屏使用屏幕按钮。纯 HTML/CSS/JS，无需后端。Node.js 22+ 运行 `npm test`（纯逻辑测试无需安装依赖）。

## 架构

- `src/explore/`：三维探索控制器、场景几何、虚构城镇数据、渲染和输入。
- `src/world.js` / `src/scenario.js` / `src/main.js`：保留的战略原型逻辑。
- `tests/`：移动、碰撞、交互及既有战略逻辑测试。
- `docs/releases/`：版本说明。每次更新 VERSION、CHANGELOG、Release Notes；Actions 测试成功后自动发布预发行版。

旧版战略图的年代、道路、坐标及经济数值仍为玩法示意，不作为新版叙事设定。三维场景与旧版存档目前不互通。

## 生产部署

采用独立子域名 HTTPS 根路径，详见 [部署手册](docs/DEPLOYMENT.md)。CI 自动发布构建产物；只有配置专用 SSH 凭证、固定主机公钥并启用 LONGDAO_DEPLOY_ENABLED 后，才会部署到 Ubuntu/Nginx 并校验公开版本。未配置前部署作业跳过，不表示网站已经上线。
