#!/bin/bash
# ==============================================================================
# 脚本名称: myping.sh
# 脚本功能: 20个主流服务多线程 TCPing 延迟测试
# 参考文献: 测试项目参考自 NodeSeek 帖子 [我说我上ns咋那么卡呢](https://www.nodeseek.com/post-788939-3)
# ==============================================================================

# 1. 检查系统是否安装了 python3，如果没有则自动安装
if ! command -v python3 &> /dev/null; then
    echo "🔄 未检测到 Python3，正在尝试自动安装..."
    if [ -f /etc/debian_version ]; then
        sudo apt update && sudo apt install python3 -y
    elif [ -f /etc/redhat-release ]; then
        sudo yum install python3 -y
    else
        echo "❌ 未能识别的系统架构，请手动安装 python3 后再运行此脚本。"
        exit 1
    fi
fi

# 2. 调用 Python3 并将下方的 Python 代码喂给它执行
python3 - << 'EOF'
import asyncio
import time
import socket

TARGETS = [
    ("X", "x.com", 443),
    ("Apple", "apple.com", 443),
    ("Disney", "disneyplus.com", 443),
    ("Instagram", "instagram.com", 443),
    ("ChatGPT", "openai.com", 443),
    ("Google", "google.com", 443),
    ("Claude", "claude.ai", 443),
    ("Facebook", "facebook.com", 443),
    ("AWS", "aws.amazon.com", 443),
    ("YouTube", "youtube.com", 443),
    ("OneDrive", "onedrive.live.com", 443),
    ("Twitch", "twitch.tv", 443),
    ("Microsoft", "m365.cloud.microsoft", 443),
    ("Pornhub", "pornhub.com", 443),
    ("TikTok", "tiktok.com", 443),
    ("Steam", "steampowered.com", 443),
    ("Netflix", "fast.com", 443),
    ("GitHub", "github.com", 443),
    ("NodeSeek", "nodeseek.com", 443),
    ("Telegram", "91.108.56.168", 443)
]

async def tcping(name, host, port, count=4):
    success = 0
    total_time = 0.0
    ip_address = "Unknown"
    version = "IPv4"
    
    try:
        loop = asyncio.get_running_loop()
        addrs = await loop.getaddrinfo(host, port, family=socket.AF_INET)
        if addrs:
            ip_address = addrs[0][4][0]
    except Exception:
        pass

    for _ in range(count):
        start = time.perf_counter()
        try:
            reader, writer = await asyncio.open_connection(host, port)
            writer.close()
            await writer.wait_closed()
            total_time += (time.perf_counter() - start) * 1000
            success += 1
        except Exception:
            await asyncio.sleep(0.3)

    loss_rate = int((count - success) / count * 100)
    avg_delay = total_time / success if success > 0 else 0.0
    
    if name == "Telegram":
        version = "DC5"

    if loss_rate == 100:
        status = "✕ 失败"
    elif avg_delay < 45 and loss_rate == 0:
        status = "✓ 优秀"
    elif avg_delay < 150 and loss_rate == 0:
        status = "◆ 良好"
    else:
        status = "▲ 较差"

    return {
        "name": name, "host": host, "delay": f"{avg_delay:.1f}ms" if success > 0 else "0.0ms",
        "loss": f"{loss_rate}%", "status": status, "ip": ip_address, "version": version
    }

async def main():
    start_all = time.perf_counter()
    print("📊 开始并发测试目标延迟...")
    
    tasks = [tcping(name, host, port) for name, host, port in TARGETS]
    results = await asyncio.gather(*tasks)
    results.sort(key=lambda x: float(x['delay'].replace('ms', '')) if x['loss'] != '100%' else 9999)
    
    print(f"\n📊 测试完成！ 总时间: {time.perf_counter() - start_all:.0f}秒\n")
    print("📋 延迟测试结果表格:")
    print("═══════════════════════════════════════════════════════════════════════════════════════════════")
    print(f"{'排名':<4} {'服务':<15} {'域名':<30} {'延迟':<8} {'丢包率':<6} {'状态':<10} {'IPv4地址':<16} {'版本':<6}")
    print("═══════════════════════════════════════════════════════════════════════════════════════════════")
    
    for idx, r in enumerate(results, 1):
        print(f"{idx:>4} {r['name']:<15} {r['host']:<30} {r['delay']:>7} {r['loss']:>8} {r['status']:<10} {r['ip']:<16} {r['version']:<6}")
    print("═══════════════════════════════════════════════════════════════════════════════════════════════")

if __name__ == "__main__":
    asyncio.run(main())
EOF
