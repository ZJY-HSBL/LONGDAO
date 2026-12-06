# 构建与运行

## 原生 Godot

固定 Godot 4.4.1 stable，打开 `native/project.godot`，运行主场景。Windows/Linux 导出需要对应官方模板；详见 [原生工程说明](../native/README.md)。自动构建见 `.github/workflows/release.yml`。

## 网页原型

```sh
npm install
npm test
npm run build
npx --yes serve dist
```

Three.js 运行时由构建产物自托管。网页战斗、旧城镇探索和战略地图独立保留，存档与原生客户端不互通。操作：WASD、Shift 加速、F/左键攻击、Q/右键格挡、E 上下马、1/2/3 指挥、右键拖动视角。

## 部署

参见 [部署手册](DEPLOYMENT.md)。CI 发布与实际部署结果分别验证。

## 历史技术记录

[CHANGELOG](../CHANGELOG.md) · [开发日志](devlog/)
