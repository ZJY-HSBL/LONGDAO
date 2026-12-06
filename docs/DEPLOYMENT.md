# 首次生产部署（Ubuntu + Nginx）

游戏部署到现有 HTTPS 站点的 /longdao/ 子路径，不覆盖主站。先确认已有证书、DNS、Nginx 和站点配置。SSH 端口 22。服务器地址、私钥均不要提交到公开仓库。下面 HOST 替换为实际地址。

## 1. Ubuntu 管理员执行

```sh
sudo apt-get update
sudo apt-get install -y curl python3
sudo adduser --disabled-password --gecos '' longdao-deploy
sudo install -d -o longdao-deploy -g longdao-deploy -m 755 /var/www/longdao /var/www/longdao/releases
```

若账户已存在，跳过 adduser；先确认目录不属于其他业务。不要赋予部署账户 sudo。

## 2. 在可信本地终端生成部署专用密钥

```sh
ssh-keygen -t ed25519 -f ~/.ssh/longdao_deploy -N '' -C longdao-github-actions
ssh ubuntu@HOST 'sudo install -d -o longdao-deploy -g longdao-deploy -m 700 /home/longdao-deploy/.ssh'
cat ~/.ssh/longdao_deploy.pub | ssh ubuntu@HOST 'sudo tee -a /home/longdao-deploy/.ssh/authorized_keys >/dev/null && sudo chown longdao-deploy:longdao-deploy /home/longdao-deploy/.ssh/authorized_keys && sudo chmod 600 /home/longdao-deploy/.ssh/authorized_keys'
ssh -i ~/.ssh/longdao_deploy -o IdentitiesOnly=yes longdao-deploy@HOST 'test -w /var/www/longdao/releases && echo OK'
```

不要将密钥粘贴进聊天、日志或源码。登录管理员验证服务器的 SSH 主机公钥指纹：
```sh
sudo ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
```
在本地执行 `ssh-keyscan -t ed25519 HOST > ~/.ssh/longdao_known_hosts`，再执行 `ssh-keygen -lf ~/.ssh/longdao_known_hosts`，比对一致后才配置该文件。

## 3. Nginx

将以下 location 段加入**已有域名的 HTTPS server 块**，不要覆盖整份配置，不要新增冲突的 server。检查现有访问控制与安全配置是否允许公开游戏资源。

```nginx
location = /longdao { return 301 /longdao/; }
location ^~ /longdao/ {
    alias /var/www/longdao/current/;
    index index.html;
    autoindex off;
    add_header Cache-Control "no-cache" always;
}
```

```sh
sudo nginx -t && sudo systemctl reload nginx
```

首次部署前 current 不存在，游戏路径返回 404 属正常。确保已有 HTTPS 正常，安全组/防火墙允许 SSH 与 HTTPS；不要关闭防火墙或放宽整机权限。

## 4. GitHub 仓库 Settings > Secrets and variables > Actions

Repository secrets:
- LONGDAO_SSH_HOST：服务器地址
- LONGDAO_SSH_USER：longdao-deploy
- LONGDAO_SSH_KEY：专用私钥文件全文（不要用个人管理员密钥）
- LONGDAO_SSH_KNOWN_HOSTS：校验过的 known_hosts 文件全文

Repository variables:
- LONGDAO_PUBLIC_URL：实际 HTTPS 域名 + /longdao/（保留末尾斜线）
- LONGDAO_DEPLOY_ENABLED：true（所有前置条件完成之后才启用）

Actions > Test, release and deploy > Run workflow > main。未启用变量时只测试和发布，不访问服务器。

## 5. 核验与回滚

CI 将打包站点和固定版本 Three.js，创建 GitHub Release，部署相同提交的产物。服务端使用锁和独立版本目录，原子切换 current。通过公网 HTTPS 比对 version.json、index.html 和关键 JS 的响应字节；失败自动恢复先前链接。保留版本目录及旧 Releases。检查 Actions 中 deploy 作业与 /longdao/version.json；HTTP 验证不等于浏览器 WebGL 端到端验收。

如需手动回滚，管理员先确认目标版本目录已存在，再在无部署作业运行时以部署账户执行：
```sh
cd /var/www/longdao
test -s releases/v0.2.1/version.json && ln -s releases/v0.2.1 .rollback && mv -Tf .rollback current
```
实际回滚时替换为已验证的历史版本。不要将整个仓库或 node_modules 暴露到 Nginx 根目录。
