# No-IP IPv6 DDNS 自动更新脚本

这是一个用于自动更新No-IP DDNS服务的Bash脚本，专门针对IPv6地址进行优化。脚本每5分钟检测一次公网IPv6地址变化，并在检测到变化时自动更新No-IP DNS记录。

## 功能特性

- ✅ **自动检测公网IPv6地址** - 支持多种检测方式
- ✅ **智能更新机制** - 仅在地址变化时才发送更新请求
- ✅ **完整错误处理** - 详细的日志记录和错误响应处理
- ✅ **Systemd服务支持** - 可配置为系统服务自启动
- ✅ **配置文件分离** - 认证信息与脚本分离，更安全
- ✅ **日志系统** - 完整的操作日志记录

## 文件说明

| 文件名 | 说明 |
|--------|------|
| `noip-ipv6-ddns.sh` | 主脚本文件，负责IPv6地址检测和DDNS更新 |
| `noip-ddns-monitor.sh` | 监控脚本，每5分钟执行一次主脚本 |
| `noip-ddns.conf` | 配置文件（需要手动创建） |
| `noip-ddns.conf.example` | 配置文件模板 |
| `noip-ddns.service` | Systemd服务配置文件 |
| `README.md` | 本说明文档 |

## 安装和配置

### 1. 下载脚本

```bash
# 确保所有脚本文件都在同一目录中
ls -la *.sh *.conf*
```

### 2. 配置认证信息

复制配置文件模板并编辑：

```bash
cp noip-ddns.conf.example noip-ddns.conf
nano noip-ddns.conf  # 或使用你喜欢的编辑器
```

编辑 `noip-ddns.conf` 文件，填入你的No-IP信息：

```bash
# No-IP 认证信息
NOIP_USERNAME="your_noip_username"     # 替换为你的No-IP用户名
NOIP_PASSWORD="your_noip_password"     # 替换为你的No-IP密码或DDNS密钥
NOIP_HOSTNAME="your_domain.ddns.net"   # 替换为你的No-IP域名
```

### 3. 测试脚本

手动测试脚本是否正常工作：

```bash
# 直接执行主脚本（一次性检查）
./noip-ipv6-ddns.sh

# 或者查看日志输出
tail -f noip-ddns.log
```

### 4. 设置为系统服务（推荐）

```bash
# 复制服务文件到系统目录
sudo cp noip-ddns.service /etc/systemd/system/

# 重新加载systemd配置
sudo systemctl daemon-reload

# 启用并启动服务
sudo systemctl enable noip-ddns
sudo systemctl start noip-ddns

# 查看服务状态
sudo systemctl status noip-ddns

# 查看服务日志
sudo journalctl -u noip-ddns -f
```

### 5. 手动运行监控模式

如果不想使用系统服务，也可以直接运行监控脚本：

```bash
# 前台运行（可以看到实时输出）
./noip-ddns-monitor.sh

# 后台运行
nohup ./noip-ddns-monitor.sh > /dev/null 2>&1 &
```

## 使用方法

### 一次性更新检查

```bash
./noip-ipv6-ddns.sh
```

### 持续监控模式

```bash
./noip-ddns-monitor.sh
```

### 查看日志

```bash
# 查看脚本日志
tail -f noip-ddns.log

# 查看系统服务日志（如果使用systemd）
sudo journalctl -u noip-ddns -f
```

## IPv6地址检测方法

脚本使用以下方法按优先级检测公网IPv6地址：

1. **外部服务检测** - `https://v6.ident.me`
2. **备用外部服务** - `https://ifconfig.co/ip`
3. **本地接口检测** - 直接从网络接口获取

## No-IP API响应说明

脚本会处理以下No-IP API响应：

- `good hostname` - 更新成功
- `nochg hostname` - IP地址未变更
- `nohost` - 主机名不存在
- `badauth` - 认证失败
- `badagent` - 用户代理被禁止
- `donator` - 需要付费账户
- `!abuse` - 账户被标记为滥用
- `911` - 服务器暂时不可用

## 故障排除

### 1. 无法获取IPv6地址

```bash
# 检查IPv6网络连接
curl -6 https://v6.ident.me

# 检查本地IPv6地址
ip -6 addr show
```

### 2. 认证失败

- 检查No-IP用户名和密码是否正确
- 确认域名已在No-IP中注册
- 检查DDNS服务是否激活

### 3. 服务无法启动

```bash
# 检查脚本权限
chmod +x *.sh

# 检查配置文件
ls -la noip-ddns.conf

# 查看详细错误信息
sudo journalctl -u noip-ddns -n 50
```

### 4. 更新频率过高

No-IP对更新频率有一定限制。脚本使用智能检测机制，只在地址变化时才发送更新请求，避免触发频率限制。

## 安全注意事项

1. **保护配置文件** - `noip-ddns.conf` 包含敏感信息，确保文件权限适当
2. **使用HTTPS** - 所有API请求都使用HTTPS加密传输
3. **定期检查日志** - 监控异常活动

## 配置选项

在 `noip-ddns.conf` 中可以配置以下选项：

```bash
# 必需配置
NOIP_USERNAME="username"      # No-IP用户名
NOIP_PASSWORD="password"      # No-IP密码或DDNS密钥
NOIP_HOSTNAME="domain.ddns.net"  # 要更新的域名

# 可选配置
LOG_LEVEL="INFO"              # 日志级别
TIMEOUT=30                    # 网络超时（秒）
RETRY_COUNT=3                 # 重试次数
```

## 卸载

如果需要卸载服务：

```bash
# 停止并禁用系统服务
sudo systemctl stop noip-ddns
sudo systemctl disable noip-ddns
sudo rm /etc/systemd/system/noip-ddns.service
sudo systemctl daemon-reload

# 删除脚本文件（可选）
rm -f *.sh *.conf* *.service *.log
```

## 许可证

本脚本基于MIT许可证发布，可自由使用和修改。

## 支持

如有问题或建议，请：

1. 检查日志文件中的错误信息
2. 确认网络连接和IPv6配置
3. 验证No-IP账户设置
4. 查看No-IP官方文档：https://www.noip.com/support/