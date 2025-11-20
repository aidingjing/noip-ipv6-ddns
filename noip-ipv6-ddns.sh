#!/bin/bash

# No-IP IPv6 DDNS 更新脚本
# 功能：每5分钟检测公网IPv6地址并更新到No-IP DDNS服务

# 脚本配置
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SCRIPT_DIR}/noip-ddns.conf"
LOG_FILE="${SCRIPT_DIR}/noip-ddns.log"
IP_CACHE_FILE="${SCRIPT_DIR}/last_ipv6.txt"

# 加载配置文件
if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "错误：配置文件不存在: $CONFIG_FILE"
    echo "请创建配置文件并设置相关参数"
    exit 1
fi

source "$CONFIG_FILE"

# 验证必要参数
if [[ -z "$NOIP_USERNAME" || -z "$NOIP_PASSWORD" || -z "$NOIP_HOSTNAME" ]]; then
    echo "错误：配置文件中缺少必要参数"
    echo "请设置 NOIP_USERNAME, NOIP_PASSWORD, NOIP_HOSTNAME"
    exit 1
fi

# 日志函数
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# 获取公网IPv6地址
get_public_ipv6() {
    local ipv6=""

    # 方法1：优先本地接口检测，寻找/64的地址（更适合DDNS）
    # 优先选择/64的地址，而不是/128的主机地址
    ipv6=$(ip -6 addr show | grep -E 'inet6.*scope global' | grep '/64' | head -1 | awk '{print $2}' | cut -d'/' -f1)
    if [[ $? -eq 0 && -n "$ipv6" ]]; then
        # 检查是否为公网地址（不是链路本地或唯一本地地址）
        if [[ ! "$ipv6" =~ ^fe80: ]] && [[ ! "$ipv6" =~ ^fc00: ]] && [[ ! "$ipv6" =~ ^fd00: ]]; then
            echo "$ipv6"
            return 0
        fi
    fi

    # 方法2：通过外部服务获取公网IPv6地址
    ipv6=$(curl -s -6 "https://v6.ident.me" 2>/dev/null)
    if [[ $? -eq 0 && -n "$ipv6" && "$ipv6" =~ ^([0-9a-fA-F]{0,4}:){2,7}[0-9a-fA-F]{0,4}$ ]]; then
        echo "$ipv6"
        return 0
    fi

    # 方法3：备用外部服务
    ipv6=$(curl -s -6 "https://ifconfig.co/ip" 2>/dev/null)
    if [[ $? -eq 0 && -n "$ipv6" && "$ipv6" =~ ^([0-9a-fA-F]{0,4}:){2,7}[0-9a-fA-F]{0,4}$ ]]; then
        echo "$ipv6"
        return 0
    fi

    # 方法4：如果外部服务失败，回退到选择第一个本地公网地址
    ipv6=$(ip -6 addr show | grep -E 'inet6.*scope global' | head -1 | awk '{print $2}' | cut -d'/' -f1)
    if [[ $? -eq 0 && -n "$ipv6" ]]; then
        # 检查是否为公网地址（不是链路本地或唯一本地地址）
        if [[ ! "$ipv6" =~ ^fe80: ]] && [[ ! "$ipv6" =~ ^fc00: ]] && [[ ! "$ipv6" =~ ^fd00: ]]; then
            echo "$ipv6"
            return 0
        fi
    fi

    log "错误：无法获取公网IPv6地址"
    return 1
}

# 更新No-IP DDNS
update_noip_ddns() {
    local hostname="$1"
    local ipv6="$2"

    log "正在更新 $hostname 的IPv6地址为: $ipv6"

    # 使用No-IP API更新IPv6地址
    local response=$(curl -s -u "${NOIP_USERNAME}:${NOIP_PASSWORD}" \
        "https://dynupdate.no-ip.com/nic/update?hostname=${hostname}&myip=${ipv6}" 2>/dev/null)

    if [[ $? -eq 0 ]]; then
        case "$response" in
            "good ${hostname}"| "good "*)
                log "成功：$hostname 更新成功，新IP: $ipv6"
                return 0
                ;;
            "nochg ${hostname}"| "nochg "*)
                log "信息：$hostname IP地址未变更，无需更新"
                return 0
                ;;
            "nohost")
                log "错误：主机名 $hostname 在No-IP中不存在"
                return 1
                ;;
            "badauth")
                log "错误：No-IP认证失败，请检查用户名和密码"
                return 1
                ;;
            "badagent")
                log "错误：用户代理被禁止，请稍后重试"
                return 1
                ;;
            "donator")
                log "错误：此功能需要付费账户"
                return 1
                ;;
            "!abuse")
                log "错误：账户被标记为滥用，请联系No-IP支持"
                return 1
                ;;
            "911")
                log "错误：No-IP服务器暂时不可用，请稍后重试"
                return 1
                ;;
            *)
                log "错误：未知响应 - $response"
                return 1
                ;;
        esac
    else
        log "错误：无法连接到No-IP服务器"
        return 1
    fi
}

# 主函数
main() {
    log "=== No-IP IPv6 DDNS 更新检查开始 ==="

    # 获取当前公网IPv6地址
    current_ipv6=$(get_public_ipv6)
    if [[ $? -ne 0 ]]; then
        log "错误：无法获取公网IPv6地址，跳过本次更新"
        return 1
    fi

    log "获取到当前公网IPv6地址: $current_ipv6"

    # 读取上次缓存的IP地址
    last_ipv6=""
    if [[ -f "$IP_CACHE_FILE" ]]; then
        last_ipv6=$(cat "$IP_CACHE_FILE")
    fi

    # 检查IP是否发生变化
    if [[ "$current_ipv6" == "$last_ipv6" ]]; then
        log "IPv6地址未发生变化，跳过更新"
        return 0
    fi

    log "检测到IPv6地址变化: $last_ipv6 -> $current_ipv6"

    # 更新DDNS记录
    if update_noip_ddns "$NOIP_HOSTNAME" "$current_ipv6"; then
        # 更新成功，保存新IP到缓存文件
        echo "$current_ipv6" > "$IP_CACHE_FILE"
        log "IPv6地址更新完成并已缓存"
    else
        log "IPv6地址更新失败"
        return 1
    fi

    log "=== No-IP IPv6 DDNS 更新检查完成 ==="
    return 0
}

# 如果直接运行脚本（非source模式）
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi