import asyncio
import time
import socket

# 严格按照图片中的20个服务及其特征配置测试列表 (服务名, 域名/IP, 端口)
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
    ("Telegram", "91.108.56.168", 443)  # Telegram DC5 节点的 IP 地址
]

async def tcping(name, host, port, count=4):
    success = 0
    total_time = 0.0
    ip_address = "Unknown"
    version = "IPv4"
    
    # 1. 解析 IP 地址
    try:
        loop = asyncio.get_running_loop()
        addrs = await loop.getaddrinfo(host, port, family=socket.AF_INET)
        if addrs:
            ip_address = addrs[0][4][0]
    except Exception:
        pass

    # 2. 进行 TCP 握手测试
    for _ in range(count):
        start = time.perf_counter()
        try:
            reader, writer = await asyncio.open_connection(host, port)
            writer.close()
            await writer.wait_closed()
            
            elapsed = (time.perf_counter() - start) * 1000
            total_time += elapsed
            success += 1
        except Exception:
            await asyncio.sleep(0.3)

    # 3. 计算丢包率与平均延迟
    loss_rate = int((count - success) / count * 100)
    avg_delay = total_time / success if success > 0 else 0.0
    
    # 特殊标记 Telegram 版本的显示
    if name == "Telegram":
        version = "DC5"

    # 4. 判定状态状态图标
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
    print("📊 开始测试延迟...")
    
    # 并发执行测试
    tasks = [tcping(name, host, port) for name, host, port in TARGETS]
    results = await asyncio.gather(*tasks)
    
    # 按照延迟大小进行升序排序（失败或 100% 丢包的置底）
    results.sort(key=lambda x: float(x['delay'].replace('ms', '')) if x['loss'] != '100%' else 9999)
    
    # 完美还原图片输出格式
    print(f"\n📊 测试完成！ 总时间: {time.perf_counter() - start_all:.0f}秒\n")
    print("📋 延迟测试结果表格:")
    print("═══════════════════════════════════════════════════════════════════════════════════════════════")
    print(f"{'排名':<4} {'服务':<15} {'域名':<30} {'延迟':<8} {'丢包率':<6} {'状态':<10} {'IPv4地址':<16} {'版本':<6}")
    print("═══════════════════════════════════════════════════════════════════════════════════════════════")
    
    for idx, r in enumerate(results, 1):
        # 针对长域名和对齐做微调
        print(f"{idx:>4} {r['name']:<15} {r['host']:<30} {r['delay']:>7} {r['loss']:>8} {r['status']:<10} {r['ip']:<16} {r['version']:<6}")
    print("═══════════════════════════════════════════════════════════════════════════════════════════════")

if __name__ == "__main__":
    asyncio.run(main())
