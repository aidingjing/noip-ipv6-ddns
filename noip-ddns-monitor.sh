#!/bin/bash

# No-IP IPv6 DDNS 监控脚本
# 每5分钟执行一次DDNS更新检查

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MAIN_SCRIPT="${SCRIPT_DIR}/noip-ipv6-ddns.sh"

# 检查主脚本是否存在
if [[ ! -f "$MAIN_SCRIPT" ]]; then
    echo "错误：主脚本不存在: $MAIN_SCRIPT"
    exit 1
fi

echo "No-IP IPv6 DDNS 监控服务已启动"
echo "每5分钟检查一次IPv6地址变化并更新No-IP DDNS"
echo "按 Ctrl+C 停止监控"

while true; do
    # 执行主脚本
    "$MAIN_SCRIPT"

    # 等待5分钟（300秒）
    sleep 300
done