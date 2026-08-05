# LocalSend Keepalive

一个 Magisk 模块,让 [LocalSend](https://github.com/localsend/localsend) 在 Android 后台常驻监听,自动接收局域网内其他设备发送的文件,并提供 Web 控制面板远程管理。

## 功能

- **后台保活**:每 60s 探测 LocalSend 监听端口(53317),进程被系统回收后自动拉起 MainActivity,端口恢复监听
- **自动接收**:配合 LocalSend 自带的 "Quick Save from Favorites"(仅收藏设备自动接收),实现无人值守收件
- **系统级豁免**:开机自动写入 Doze 白名单、授予 `RUN_IN_BACKGROUND` / `RUN_ANY_IN_BACKGROUND` AppOps,对抗 Android 后台限制
- **Web 控制面板**:浏览器访问 `http://<设备IP>:58080`,实时查看状态、启停心跳守护进程、配置定时启停窗口、查看日志
- **随机令牌鉴权**:Web 面板使用 48 位随机 hex 令牌(`X-KA-Token` 头校验),避免局域网内任意访问
- **Magisk 操作按钮**:模块列表点击即可自动打开带令牌的管理面板
- **调试友好**:`diagnose.sh` 一键诊断,boot 日志记录所有关键事件

## 兼容性

- 已测试:Pixel 3 / Android 11 / Magisk 30.7
- 需要:Root(Magisk)+ LocalSend app 已安装
- Web 服务器使用 Magisk 内置 busybox `httpd`,若不可用自动回退纯 shell 实现

## 安装

1. 从 [Releases](https://github.com/Timor88/localsend-alive/releases) 下载 `localsend_keepalive.zip`
2. Magisk → 模块 → 从本地安装 → 选择 zip → 重启
3. 重启后**手动打开一次 LocalSend**(让 app 完成初始化)
4. LocalSend 设置中开启 **Quick Save from Favorites**,并把信任设备加入 Favorites(局域网新设备首次仍需手动确认,这是安全特性)

## Web 控制面板

```sh
# 获取访问令牌(开机自动生成,保存在设备上)
adb shell "su -c cat /data/adb/localsend_keepalive/web.token"

# 浏览器打开(与手机同局域网,替换 token 部分)
http://<设备IP>:58080/#<token>
```

也可以直接在 Magisk 模块列表点击 **LocalSend Keepalive** 的操作按钮,自动打开面板。

面板功能:

| 区块 | 说明 |
|---|---|
| Status | 端口 53317 / 心跳守护进程 / LocalSend app / Doze 白名单 / AppOps / Web 服务,5s 自动刷新 |
| Controls | Start / Stop 心跳守护进程 |
| Schedule | 启用定时窗口(如 08:00–23:00),窗口外不尝试拉起 LocalSend,省电 |
| Log | 最近 50 条运行日志 |

## 定时启停

在面板 Schedule 区块配置 `开始时间`/`结束时间` 并保存,写入 `/data/adb/localsend_keepalive/schedule.conf`。支持跨午夜窗口(如 `22:00`–`06:00`)。窗口外守护进程暂停拉起 LocalSend;LocalSend 自身保持运行不主动杀掉。

## 诊断与手动操作

```sh
# 一键诊断(busybox/httpd/端口/权限/日志/token)
adb shell "su -c sh /data/adb/modules/localsend_keepalive/diagnose.sh"

# 查看运行日志
adb shell "su -c tail -f /data/adb/localsend_keepalive/localsend_keepalive.log"

# 手动重启 Web 服务器
adb shell "su -c sh /data/adb/modules/localsend_keepalive/start-web.sh"

# CLI 状态概览(含 token)
adb shell "su -c sh /data/adb/modules/localsend_keepalive/status.sh"
```

## 目录结构

```
localsend_keepalive/
├── module.prop          # 模块元数据
├── service.sh           # 开机:Doze/AppOps 豁免 + 启心跳 + 启 Web
├── heartbeat.sh         # 60s 端口探测 + 定时窗口检查 + PID/trap
├── start-web.sh         # busybox httpd :58080 启动器(失败回退纯 shell)
├── httpd_fallback.sh    # 纯 shell HTTP 服务器(FIFO + nc)
├── action.sh            # Magisk 操作按钮:自动打开面板
├── lib.sh               # 共享常量/日志/端口检测/busybox 探测
├── cgi-lib.sh           # CGI 工具(令牌鉴权/JSON/表单解析)
├── status.sh            # CLI 状态概览
├── diagnose.sh          # 一键诊断
├── customize.sh         # 安装时修复脚本执行权限
└── web/
    ├── index.html       # 面板前端(令牌登录 + 仪表盘)
    └── cgi-bin/         # status / action / schedule / log
```

## 数据文件

- `/data/adb/localsend_keepalive/` — 运行数据(日志、令牌、PID、定时配置),卸载模块时保留
- `/data/adb/localsend_keepalive/web.token` — Web 面板访问令牌(0600)
- `/data/adb/localsend_keepalive/localsend_keepalive.log` — 运行日志

## 安全说明

- Web 面板监听 `0.0.0.0:58080`,**必须使用令牌访问**;令牌保存在设备上(0600 权限),仅限 root 读取
- 自动接收仅对 Favorites 设备生效,请勿在公共网络开启全量自动接收

## 从源码构建

```sh
git clone https://github.com/Timor88/localsend-alive.git
cd localsend-alive/localsend_keepalive
zip -r ../localsend_keepalive.zip ./*
```

## 致谢

Web 面板实现方式参考 [Exile008/nas-photos-mount](https://github.com/Exile008/nas-photos-mount)(busybox httpd + CGI + 令牌鉴权)。
