# OpenClaw GitHub 备份系统使用指南

## 概述

本备份系统为 OpenClaw 工作空间提供自动化的双备份解决方案，具有以下特点：

- **智能触发**：距离上次备份超过24小时 或 文件大小变化超过10KB
- **双重备份**：本地备份 + GitHub 远程备份
- **时间管理**：按星期创建7个文件夹，自动轮转
- **完整恢复**：支持从本地或 GitHub 恢复
- **版本控制**：GitHub 提供完整的版本历史

## 系统架构

```
本地备份结构:
~/.openclaw/backups/
├── weekly/                     # 按星期组织的备份
│   ├── Monday/                 # 星期一备份
│   │   ├── 2026-03-01/        # 具体日期备份
│   │   └── 2026-03-08/
│   ├── Tuesday/                # 星期二备份
│   └── ...                     # 其他星期
└── restore_backup_*/           # 恢复前的临时备份

GitHub 仓库结构:
https://github.com/你的用户名/你的仓库/
├── AGENTS.md                   # 代理配置文件
├── SOUL.md                     # 个性配置文件
├── USER.md                     # 用户信息文件
├── IDENTITY.md                 # 身份文件
├── TOOLS.md                    # 工具配置文件
├── HEARTBEAT.md                # 心跳配置文件
├── BOOTSTRAP.md                # 引导文件
├── .openclaw/config.yaml       # OpenClaw 主配置
└── memory/                     # 记忆文件目录
```

## 重要备份文件

系统会自动备份以下重要文件：

### 配置文件
- `AGENTS.md` - 代理配置文件
- `SOUL.md` - 个性配置文件
- `USER.md` - 用户信息文件
- `IDENTITY.md` - 身份文件
- `TOOLS.md` - 工具配置文件
- `HEARTBEAT.md` - 心跳配置文件
- `BOOTSTRAP.md` - 引导文件
- `.openclaw/config.yaml` - OpenClaw 主配置

### 记忆文件
- `memory/` - 所有记忆文件目录
- 所有 `.md` 格式的记忆文件

## 安装和设置

### 1. 准备工作

#### 1.1 创建 GitHub 仓库
1. 访问 https://github.com/new
2. 创建新仓库，例如：`openclaw-backup`
3. 选择私有仓库（推荐）
4. 不要初始化 README、.gitignore 或 license

#### 1.2 配置 SSH 密钥（推荐）
```bash
# 生成 SSH 密钥（如果还没有）
ssh-keygen -t ed25519 -C "your-email@example.com"

# 将公钥添加到 GitHub
cat ~/.ssh/id_ed25519.pub
# 复制输出，然后添加到 GitHub: Settings → SSH and GPG keys → New SSH key
```

#### 1.3 或者使用 HTTPS（需要令牌）
1. 访问 GitHub: Settings → Developer settings → Personal access tokens → Tokens (classic)
2. 生成新令牌，勾选 `repo` 权限
3. 保存令牌（只会显示一次）

### 2. 首次设置

```bash
# 1. 设置执行权限
chmod +x backup_system_github.sh restore_system_github.sh

# 2. 配置 GitHub 仓库地址
# 编辑 backup_system_github.sh 和 restore_system_github.sh
# 设置 GITHUB_REPO 变量：
#   SSH: git@github.com:你的用户名/你的仓库.git
#   HTTPS: https://github.com/你的用户名/你的仓库.git
#   如果需要令牌: https://令牌@github.com/你的用户名/你的仓库.git

# 3. 检查 Git 配置
./backup_system_github.sh --init-git

# 4. 执行首次备份
./backup_system_github.sh --force
```

### 3. 手动执行备份

```bash
# 执行备份（会自动检查是否需要备份）
./backup_system_github.sh

# 强制备份（忽略检查条件）
./backup_system_github.sh --force

# 查看备份状态
./backup_system_github.sh --status

# 从 GitHub 拉取更新
./backup_system_github.sh --pull
```

### 4. 设置定时任务

使用 crontab 设置自动备份：

```bash
# 编辑 crontab
crontab -e

# 添加以下行（每小时检查一次）
0 * * * * /home/wuxi/.openclaw/workspace/backup_system_github.sh

# 或者每天凌晨2点执行
0 2 * * * /home/wuxi/.openclaw/workspace/backup_system_github.sh
```

### 5. 使用 systemd 服务（Linux）

```bash
# 创建服务文件
sudo cat > /etc/systemd/system/openclaw-backup.service << EOF
[Unit]
Description=OpenClaw GitHub Backup Service
After=network.target

[Service]
Type=oneshot
User=$(whoami)
WorkingDirectory=/home/wuxi/.openclaw/workspace
ExecStart=/home/wuxi/.openclaw/workspace/backup_system_github.sh
Environment="PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

[Install]
WantedBy=multi-user.target
EOF

# 创建定时器
sudo cat > /etc/systemd/system/openclaw-backup.timer << EOF
[Unit]
Description=OpenClaw GitHub Backup Timer
Requires=openclaw-backup.service

[Timer]
OnCalendar=hourly
Persistent=true

[Install]
WantedBy=timers.target
EOF

# 启用并启动
sudo systemctl daemon-reload
sudo systemctl enable openclaw-backup.timer
sudo systemctl start openclaw-backup.timer
```

## 恢复操作

### 1. 交互式恢复

```bash
# 进入交互式恢复菜单
./restore_system_github.sh

# 或直接使用交互模式
./restore_system_github.sh --interactive
```

### 2. 快速恢复

```bash
# 快速恢复最新备份（优先使用本地备份）
./restore_system_github.sh --quick
```

### 3. 从 GitHub 恢复

```bash
# 从 GitHub 恢复当前工作空间
./restore_system_github.sh --github

# 从 GitHub 克隆全新副本
./restore_system_github.sh --clone
```

### 4. 查看备份列表

```bash
# 列出本地备份
./restore_system_github.sh --list-local
```

### 5. 从特定备份恢复

```bash
# 从本地备份恢复
./restore_system_github.sh --interactive
# 然后选择选项2，输入备份路径如 "Monday/2026-03-01"
```

## 恢复场景

### 场景1：文件意外删除

```bash
# 1. 检查可用备份
./restore_system_github.sh --list-local
./restore_system_github.sh --status

# 2. 快速恢复最新备份
./restore_system_github.sh --quick

# 3. 验证恢复的文件
ls -la AGENTS.md SOUL.md memory/
```

### 场景2：系统迁移或重装

```bash
# 在新系统上：
# 1. 安装 Git 和 OpenClaw
# 2. 配置 SSH 密钥或 HTTPS 令牌
# 3. 从 GitHub 克隆全新副本
./restore_system_github.sh --clone

# 4. 验证恢复
cat backup_state_github.json | python3 -m json.tool
```

### 场景3：配置错误回滚

```bash
# 1. 查看 GitHub 提交历史
cd /home/wuxi/.openclaw/workspace
git log --oneline

# 2. 回退到特定提交
git reset --hard COMMIT_HASH

# 3. 或者使用本地备份恢复
./restore_system_github.sh --interactive
# 选择对应的备份日期

# 4. 恢复前的备份会自动保存到：
# ~/.openclaw/backups/restore_backup_YYYYMMDD_HHMMSS/
```

### 场景4：多设备同步

```bash
# 在第二台设备上：
# 1. 确保已配置相同的 GitHub 仓库
# 2. 从 GitHub 拉取最新更改
./backup_system_github.sh --pull

# 3. 或者直接克隆
./restore_system_github.sh --clone
```

## 监控和维护

### 1. 查看备份状态

```bash
# 查看备份状态
./backup_system_github.sh --status

# 查看备份日志
tail -f backup_github.log

# 查看备份状态文件
cat backup_state_github.json | python3 -m json.tool 2>/dev/null || cat backup_state_github.json
```

### 2. 检查 GitHub 状态

```bash
# 检查 Git 仓库状态
cd /home/wuxi/.openclaw/workspace
git status
git log --oneline -5

# 检查远程连接
git remote -v
ssh -T git@github.com  # 测试 SSH 连接

# 查看 GitHub 仓库网页
# https://github.com/你的用户名/你的仓库/commits/master
```

### 3. 清理旧备份

系统会自动清理：
- 本地备份：保留最近7天

手动清理：
```bash
# 清理30天前的本地备份
find ~/.openclaw/backups/weekly -type d -name "202*" -mtime +30 -exec rm -rf {} \;

# 清理 Git 历史（高级，谨慎使用）
git gc --aggressive --prune=now
```

### 4. 验证备份完整性

```bash
# 检查最新备份的完整性
latest_backup=$(find ~/.openclaw/backups/weekly -type d -name "202*" | sort -r | head -1)
if [ -d "$latest_backup" ]; then
    echo "最新本地备份: $latest_backup"
    echo "文件数: $(find "$latest_backup" -type f | wc -l)"
    echo "大小: $(du -sh "$latest_backup" | cut -f1)"
    
    # 检查重要文件
    for file in AGENTS.md SOUL.md USER.md; do
        if [ -f "$latest_backup/$file" ]; then
            echo "✅ $file 存在"
        else
            echo "❌ $file 缺失"
        fi
    done
fi

# 检查 GitHub 备份
cd /home/wuxi/.openclaw/workspace
if [ -d ".git" ]; then
    echo "GitHub 仓库: $(git remote get-url origin)"
    echo "最后提交: $(git log -1 --format="%cd" --date=short)"
    echo "文件数: $(git ls-files | wc -l)"
fi
```

## 故障排除

### 问题1：GitHub 推送失败（SSH）

```bash
# 1. 测试 SSH 连接
ssh -T git@github.com

# 2. 检查 SSH 密钥
ls -la ~/.ssh/
cat ~/.ssh/id_ed25519.pub

# 3. 检查远程仓库配置
git remote -v

# 4. 切换到 HTTPS（如果需要）
git remote set-url origin https://github.com/你的用户名/你的仓库.git
```

### 问题2：GitHub 推送失败（HTTPS）

```bash
# 1. 检查网络连接
ping -c 3 github.com

# 2. 使用令牌认证
git remote set-url origin https://你的令牌@github.com/你的用户名/你的仓库.git

# 3. 缓存凭据
git config --global credential.helper store
```

### 问题3：Git 冲突

```bash
# 1. 查看冲突状态
git status

# 2. 解决冲突
# 编辑冲突文件，然后：
git add 冲突的文件
git commit -m "解决冲突"

# 3. 或者放弃本地更改
git reset --hard origin/master
```

### 问题4：存储空间不足

```bash
# 检查磁盘空间
df -h

# 清理本地备份
find ~/.openclaw/backups/weekly -type d -name "202*" -mtime +7 -delete

# 清理 Git 对象
git gc --aggressive
```

### 问题5：权限问题

```bash
# 设置脚本权限
chmod +x backup_system_github.sh restore_system_github.sh

# 设置目录权限
chmod 755 ~/.openclaw/backups/

# 修复 Git 权限
chmod 600 ~/.ssh/id_ed25519  # SSH 密钥
```

## 高级配置

### 1. 自定义备份文件

编辑 `backup_system_github.sh`，修改 `IMPORTANT_FILES` 数组：

```bash
IMPORTANT_FILES=(
    "AGENTS.md"
    "SOUL.md"
    "USER.md"
    "IDENTITY.md"
    "TOOLS.md"
    "HEARTBEAT.md"
    "BOOTSTRAP.md"
    ".openclaw/config.yaml"
    "memory/"
    "custom_config.json"      # 添加自定义文件
    "projects/"               # 添加自定义目录
    "*.yaml"                  # 添加所有 yaml 文件
)
```

### 2. 调整触发条件

```bash
# 修改时间条件（例如改为12小时）
if [ $TIME_DIFF -gt 43200 ]; then  # 12小时 = 43200秒

# 修改大小条件（例如改为5KB）
if [ ${SIZE_DIFF#-} -gt 5 ]; then  # 绝对值大于5KB
```

### 3. 添加备份通知

```bash
# 在 backup_system_github.sh 中添加通知功能
send_notification() {
    local message="$1"
    
    # 发送到 Slack/Telegram/Discord
    # curl -X POST -H 'Content-type: application/json' \
    #   --data "{\"text\":\"$message\"}" \
    #   YOUR_WEBHOOK_URL
    
    # 或者发送邮件
    # echo "$message" | mail -s "OpenClaw 备份通知" your-email@example.com
}

# 在备份完成后调用
send_notification "OpenClaw 备份完成: $TODAY"
```

### 4. 加密敏感文件（高级）

```bash
# 使用 git-crypt 或 transcrypt 加密敏感文件
# 安装 git-crypt
sudo apt-get install git-crypt

# 初始化加密
git-crypt init

# 创建 .gitattributes 指定加密文件
echo "config.yaml filter=git-crypt diff=git-crypt" >> .gitattributes
echo "secrets/** filter=git-crypt diff=git-crypt" >> .gitattributes
```

## 最佳实践

### 1. 安全实践
- 使用私有 GitHub 仓库
- 定期轮换访问令牌
- 使用 SSH 密钥而非密码
- 考虑加密敏感配置文件

### 2. 备份策略
- 本地备份用于快速恢复
- GitHub 备份用于版本控制和异地存储
- 定期测试恢复流程
- 监控备份成功状态

### 3. Git 管理
- 保持提交信息清晰
- 定期清理 Git 历史
- 使用分支管理重大更改
- 定期同步到远程仓库

### 4. 监控告警
- 监控备份日志中的错误
- 设置失败通知
- 定期检查存储空间
- 验证备份完整性

## 紧急恢复流程

### 完全丢失情况

1. **从 GitHub 恢复**（首选）：
   ```bash
   ./restore_system_github.sh --clone
   ```

2. **从本地备份恢复**（如果 GitHub 不可用）：
   ```bash
   ./restore_system_github.sh --quick
   ```

3. **手动恢复**（如果脚本不可用）：
   ```bash
   # 从最新备份手动复制
   latest=$(find ~/.openclaw/backups/weekly -type d -name "202*" | sort -r | head -1)
   cp -r "$latest/" ~/.openclaw/workspace/
   
   # 或者从 GitHub 手动克隆
   git clone https://github.com/你的用户名/你的仓库.git ~/.openclaw/workspace
   ```

### 联系支持

如果遇到无法解决的问题：

1. 检查 `backup_github.log` 获取详细错误信息
2. 查看 `backup_state_github.json` 了解最近备份状态
3. 检查 GitHub 仓库状态和提交历史
4. 查看系统日志：`grep CRON /var/log/syslog`
5. 联系系统管理员或查看 OpenClaw 文档

---

**最后更新**: $(date +%Y-%m-%d)
**备份系统版本**: 3.0 (GitHub 版本)
**适用系统**: 所有支持 Git 的系统
**OpenClaw 版本**: 所有版本
**GitHub 要求**: 私有仓库（推荐），SSH 或 HTTPS 访问