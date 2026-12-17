# 容器部署模板

默认使用 [Xray 官方稳定版 v26.11.9](https://github.com/XTLS/Xray-core/releases/tag/v26.11.9)（2026-12-17 查询），下载官方 `Xray-linux-64.zip`，仅支持 `linux/amd64`。构建时读取同一 release 的 `Xray-linux-64.zip.dgst`，提取 SHA-256 并在解压前校验；摘要缺失、格式无效或校验失败都会终止构建。下载及校验只发生在构建阶段。

镜像、可执行文件和运行目录使用 `service-node`、`core`、`node` 等中性名称。配置保持 VLESS + WebSocket 单入站，监听 `0.0.0.0`，出站为 `freedom`。启动时通过 `jq` 将环境变量写入配置，路径中的 JSON 特殊字符会正确转义；生成的 `/usr/local/etc/node/config.json` 权限为 `600`。

| 环境变量 | 必填 | 默认值 | 说明 |
|---|---|---|---|
| `UUID` | 是 | 无 | 标准 UUID，例如由 `uuidgen` 生成；在部署平台设置，不要提交到仓库。 |
| `WSPATH` | 否 | `/api` | 以 `/` 开头的 WebSocket 路径，客户端必须保持一致。 |
| `PORT` | 否 | `8080` | 监听端口，取值 `1`–`65535`；优先采用平台注入的值。 |

未设置 UUID，或 UUID、路径、端口格式不合法时，容器会报错退出。WSPATH、PORT 设置为空时也使用默认值。

构建与本地运行（将 UUID 替换为自行生成的值）：

```sh
docker build --platform linux/amd64 -t service-node .
docker run --rm --platform linux/amd64 -p 8080:8080 \
  -e UUID='<你的 UUID>' -e WSPATH=/api -e PORT=8080 \
  service-node
```

需要更换版本时，可通过 `--build-arg CORE_VERSION=v版本号` 指定提供上述 zip 和 `.dgst` 附件的官方 release。修改 PORT 后，本地端口映射也需相应调整；`EXPOSE 8080` 仅为镜像元数据。

在 PaaS 中选择 Docker 部署，设置 UUID 和可选 WSPATH，并让平台注入 PORT。入口本身不启用 TLS，公网 HTTPS/WSS 由平台或反向代理终止，并需支持 WebSocket 转发。客户端使用 VLESS、同一 UUID 和路径，公网端口及 TLS 设置按平台域名配置。

| 文件 | 作用 |
|---|---|
| `Dockerfile` | 两阶段构建、官方 release 下载及 SHA-256 校验。 |
| `entrypoint.sh` | 校验环境变量、生成权限为 600 的配置并启动。 |
| `config.template.json` | VLESS + WebSocket 配置模板，环境占位符由入口脚本填充。 |
| `README.md` | 构建、环境变量和部署说明。 |
