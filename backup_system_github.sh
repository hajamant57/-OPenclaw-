#!/bin/bash

# OpenClaw GitHub 备份系统
# 触发条件：距离上一次备份超过24小时 或 文件大小变化超过10K
# 备份方式：本地备份 + 远程备份到 GitHub
# 文件存储：从周一到周日创建7个文件夹

set -e

# 配置
WORKSPACE_DIR="/home/wuxi/.openclaw/workspace"
BACKUP_ROOT="/home/wuxi/.openclaw/backups"
LOG_FILE="$WORKSPACE_DIR/backup_github.log"
STATE_FILE="$WORKSPACE_DIR/backup_state_github.json"
GITHUB_REPO="git@github.com:hajamant57/-OPenclaw-.git"  # 请在此设置您的 GitHub 仓库地址，例如：git@github.com:username/repo.git

# 重要文件列表（配置文件和记忆文件）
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
)

# 星期映射
WEEKDAYS=("Monday" "Tuesday" "Wednesday" "Thursday" "Friday" "Saturday" "Sunday")
WEEKDAY_INDEX=$(date +%u)  # 1=Monday, 7=Sunday
WEEKDAY_NAME=${WEEKDAYS[$((WEEKDAY_INDEX-1))]}
TODAY=$(date +%Y-%m-%d)
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

# 颜色输出
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 检查 Git 配置
check_git_config() {
    print_info "检查 Git 配置..."
    
    # 检查是否已设置 GitHub 仓库
    if [ -z "$GITHUB_REPO" ]; then
        print_warning "未设置 GitHub 仓库地址"
        print_info "请在脚本中设置 GITHUB_REPO 变量"
        return 1
    fi
    
    # 检查 Git 是否安装
    if ! command -v git &> /dev/null; then
        print_error "Git 未安装"
        return 1
    fi
    
    # 检查 SSH 密钥（如果是 SSH 地址）
    if [[ "$GITHUB_REPO" == git@* ]]; then
        if [ ! -f ~/.ssh/id_rsa ] && [ ! -f ~/.ssh/id_ed25519 ]; then
            print_warning "未找到 SSH 密钥"
            print_info "请确保已设置 GitHub SSH 密钥"
        fi
    fi
    
    return 0
}

# 创建备份目录结构
create_backup_structure() {
    print_info "创建备份目录结构..."
    
    # 创建星期目录
    for day in "${WEEKDAYS[@]}"; do
        mkdir -p "$BACKUP_ROOT/weekly/$day"
    done
    
    # 创建今天的备份目录
    TODAY_BACKUP_DIR="$BACKUP_ROOT/weekly/$WEEKDAY_NAME/$TODAY"
    mkdir -p "$TODAY_BACKUP_DIR"
    
    echo "备份目录: $TODAY_BACKUP_DIR" >> "$LOG_FILE"
}

# 检查是否需要备份
should_backup() {
    if [ ! -f "$STATE_FILE" ]; then
        echo "首次备份" >> "$LOG_FILE"
        return 0
    fi
    
    # 读取上次备份状态
    LAST_BACKUP_TIME=$(jq -r '.last_backup_time // 0' "$STATE_FILE" 2>/dev/null || echo "0")
    LAST_TOTAL_SIZE=$(jq -r '.last_total_size // 0' "$STATE_FILE" 2>/dev/null || echo "0")
    
    # 计算当前时间戳
    CURRENT_TIME=$(date +%s)
    
    # 检查时间条件（24小时）
    TIME_DIFF=$((CURRENT_TIME - LAST_BACKUP_TIME))
    if [ $TIME_DIFF -gt 86400 ]; then
        echo "距离上次备份已超过24小时" >> "$LOG_FILE"
        return 0
    fi
    
    # 计算当前文件总大小
    CURRENT_TOTAL_SIZE=0
    for item in "${IMPORTANT_FILES[@]}"; do
        if [ -e "$WORKSPACE_DIR/$item" ]; then
            if [ -d "$WORKSPACE_DIR/$item" ]; then
                size=$(du -sk "$WORKSPACE_DIR/$item" | cut -f1)
            else
                size=$(stat -c%s "$WORKSPACE_DIR/$item" 2>/dev/null || echo "0")
                size=$((size / 1024))  # 转换为KB
            fi
            CURRENT_TOTAL_SIZE=$((CURRENT_TOTAL_SIZE + size))
        fi
    done
    
    # 检查大小变化条件（10KB）
    SIZE_DIFF=$((CURRENT_TOTAL_SIZE - LAST_TOTAL_SIZE))
    if [ ${SIZE_DIFF#-} -gt 10 ]; then  # 绝对值大于10KB
        echo "文件大小变化超过10KB (变化: ${SIZE_DIFF}KB)" >> "$LOG_FILE"
        return 0
    fi
    
    echo "无需备份" >> "$LOG_FILE"
    return 1
}

# 执行本地备份
perform_local_backup() {
    print_info "执行本地备份..." >> "$LOG_FILE"
    
    TODAY_BACKUP_DIR="$BACKUP_ROOT/weekly/$WEEKDAY_NAME/$TODAY"
    
    # 备份重要文件
    for item in "${IMPORTANT_FILES[@]}"; do
        src="$WORKSPACE_DIR/$item"
        if [ -e "$src" ]; then
            echo "备份: $item" >> "$LOG_FILE"
            
            if [ -d "$src" ]; then
                # 备份目录
                dst_dir="$TODAY_BACKUP_DIR/$(dirname "$item")"
                mkdir -p "$dst_dir"
                cp -r "$src" "$TODAY_BACKUP_DIR/$item" 2>/dev/null || true
            else
                # 备份文件
                dst_dir="$TODAY_BACKUP_DIR/$(dirname "$item")"
                mkdir -p "$dst_dir"
                cp "$src" "$TODAY_BACKUP_DIR/$item" 2>/dev/null || true
            fi
        fi
    done
    
    # 创建备份清单
    print_info "创建备份清单..." >> "$LOG_FILE"
    cat > "$TODAY_BACKUP_DIR/backup_manifest.txt" << EOF
OpenClaw GitHub 备份清单
备份时间: $(date)
备份日期: $TODAY
星期: $WEEKDAY_NAME
备份类型: 本地 + GitHub
备份文件数: $(find "$TODAY_BACKUP_DIR" -type f | wc -l)

包含的重要文件:
$(for item in "${IMPORTANT_FILES[@]}"; do echo "- $item"; done)

本地备份大小: $(du -sh "$TODAY_BACKUP_DIR" | cut -f1)
GitHub 仓库: ${GITHUB_REPO:-未配置}

触发条件:
- 距离上次备份超过24小时
- 文件大小变化超过10KB
EOF
    
    print_success "本地备份完成: $TODAY_BACKUP_DIR" >> "$LOG_FILE"
}

# 推送到 GitHub
push_to_github() {
    print_info "推送到 GitHub..." >> "$LOG_FILE"
    
    if [ -z "$GITHUB_REPO" ]; then
        print_warning "未设置 GitHub 仓库地址，跳过远程备份" >> "$LOG_FILE"
        return 0
    fi
    
    cd "$WORKSPACE_DIR"
    
    # 检查是否已初始化 Git
    if [ ! -d ".git" ]; then
        print_info "初始化 Git 仓库..." >> "$LOG_FILE"
        git init
        git remote add origin "$GITHUB_REPO"
    fi
    
    # 检查远程仓库配置
    CURRENT_REMOTE=$(git remote get-url origin 2>/dev/null || echo "")
    if [ "$CURRENT_REMOTE" != "$GITHUB_REPO" ]; then
        print_info "更新远程仓库地址..." >> "$LOG_FILE"
        git remote remove origin 2>/dev/null || true
        git remote add origin "$GITHUB_REPO"
    fi
    
    # 配置 Git
    git config user.name "OpenClaw Backup"
    git config user.email "backup@openclaw.local"
    
    # 添加重要文件
    print_info "添加文件到 Git..." >> "$LOG_FILE"
    for item in "${IMPORTANT_FILES[@]}"; do
        if [ -e "$item" ]; then
            git add "$item" 2>/dev/null || true
        fi
    done
    
    # 检查是否有更改
    if git diff --cached --quiet; then
        print_info "没有文件更改，跳过提交" >> "$LOG_FILE"
        return 0
    fi
    
    # 提交更改
    print_info "提交更改..." >> "$LOG_FILE"
    git commit -m "OpenClaw 自动备份 - $TODAY $WEEKDAY_NAME" || {
        print_error "提交失败" >> "$LOG_FILE"
        return 1
    }
    
    # 推送到 GitHub
    print_info "推送到远程仓库..." >> "$LOG_FILE"
    git push -u origin master --force 2>&1 | tee -a "$LOG_FILE" || {
        print_error "推送失败" >> "$LOG_FILE"
        return 1
    }
    
    print_success "GitHub 备份完成" >> "$LOG_FILE"
    return 0
}

# 从 GitHub 拉取更新
pull_from_github() {
    print_info "从 GitHub 拉取更新..." >> "$LOG_FILE"
    
    if [ -z "$GITHUB_REPO" ]; then
        print_warning "未设置 GitHub 仓库地址" >> "$LOG_FILE"
        return 1
    fi
    
    cd "$WORKSPACE_DIR"
    
    if [ ! -d ".git" ]; then
        print_error "当前目录不是 Git 仓库" >> "$LOG_FILE"
        return 1
    fi
    
    git fetch origin
    git merge origin/master --no-edit 2>&1 | tee -a "$LOG_FILE"
    
    if [ $? -eq 0 ]; then
        print_success "GitHub 更新完成" >> "$LOG_FILE"
        return 0
    else
        print_error "GitHub 更新失败" >> "$LOG_FILE"
        return 1
    fi
}

# 更新状态文件
update_state_file() {
    # 计算当前文件总大小
    CURRENT_TOTAL_SIZE=0
    for item in "${IMPORTANT_FILES[@]}"; do
        if [ -e "$WORKSPACE_DIR/$item" ]; then
            if [ -d "$WORKSPACE_DIR/$item" ]; then
                size=$(du -sk "$WORKSPACE_DIR/$item" | cut -f1)
            else
                size=$(stat -c%s "$WORKSPACE_DIR/$item" 2>/dev/null || echo "0")
                size=$((size / 1024))
            fi
            CURRENT_TOTAL_SIZE=$((CURRENT_TOTAL_SIZE + size))
        fi
    done
    
    # 更新状态文件
    cat > "$STATE_FILE" << EOF
{
    "last_backup_time": $(date +%s),
    "last_backup_date": "$TODAY",
    "last_backup_weekday": "$WEEKDAY_NAME",
    "last_total_size": $CURRENT_TOTAL_SIZE,
    "local_backup_location": "$BACKUP_ROOT/weekly/$WEEKDAY_NAME/$TODAY",
    "github_repo": "${GITHUB_REPO:-未配置}",
    "backup_type": "local_github"
}
EOF
}

# 清理旧备份（保留最近7天）
cleanup_old_backups() {
    print_info "清理旧备份..." >> "$LOG_FILE"
    
    # 保留最近7天的备份
    find "$BACKUP_ROOT/weekly" -type d -name "202*" -mtime +7 -exec rm -rf {} \; 2>/dev/null || true
    
    echo "备份清理完成" >> "$LOG_FILE"
}

# 显示备份状态
show_backup_status() {
    print_info "备份状态检查..."
    
    if [ -f "$STATE_FILE" ]; then
        echo ""
        echo "=== 备份状态 ==="
        cat "$STATE_FILE" | python3 -m json.tool 2>/dev/null || cat "$STATE_FILE"
    else
        echo "从未备份"
    fi
    
    echo ""
    echo "=== 本地备份目录 ==="
    if [ -d "$BACKUP_ROOT" ]; then
        echo "目录: $BACKUP_ROOT"
        echo "大小: $(du -sh "$BACKUP_ROOT" 2>/dev/null | cut -f1 || echo "未知")"
        echo "备份数: $(find "$BACKUP_ROOT" -type d -name "202*" 2>/dev/null | wc -l)"
    else
        echo "本地备份目录不存在"
    fi
    
    echo ""
    echo "=== Git 状态 ==="
    cd "$WORKSPACE_DIR"
    if [ -d ".git" ]; then
        echo "Git 仓库: 已初始化"
        echo "远程仓库: $(git remote get-url origin 2>/dev/null || echo "未设置")"
        echo "最后提交: $(git log -1 --format="%cd" --date=short 2>/dev/null || echo "无")"
    else
        echo "Git 仓库: 未初始化"
    fi
}

# 主函数
main() {
    echo "=== OpenClaw GitHub 备份系统启动于 $(date) ===" >> "$LOG_FILE"
    
    # 检查 Git 配置
    check_git_config
    
    # 创建备份结构
    create_backup_structure
    
    # 检查是否需要备份
    if should_backup; then
        # 执行本地备份
        perform_local_backup
        
        # 推送到 GitHub
        push_to_github
        
        # 更新状态文件
        update_state_file
        
        # 清理旧备份
        cleanup_old_backups
        
        print_success "备份流程完成"
    else
        print_info "跳过备份（未满足触发条件）"
    fi
    
    # 显示状态
    show_backup_status
    
    echo "=== 备份系统结束于 $(date) ===" >> "$LOG_FILE"
}

# 命令行参数处理
case "$1" in
    "--status" | "-s")
        show_backup_status
        ;;
    "--force" | "-f")
        # 强制备份
        create_backup_structure
        perform_local_backup
        push_to_github
        update_state_file
        cleanup_old_backups
        show_backup_status
        ;;
    "--pull" | "-p")
        pull_from_github
        ;;
    "--init-git" | "-i")
        check_git_config
        if [ $? -eq 0 ]; then
            print_success "Git 配置检查通过"
        else
            print_error "Git 配置检查失败"
        fi
        ;;
    "--help" | "-h")
        echo "OpenClaw GitHub 备份系统"
        echo "使用方法: $0 [选项]"
        echo ""
        echo "选项:"
        echo "  --status, -s     显示备份状态"
        echo "  --force, -f      强制备份（忽略触发条件）"
        echo "  --pull, -p       从 GitHub 拉取更新"
        echo "  --init-git, -i   检查 Git 配置"
        echo "  --help, -h       显示帮助信息"
        echo ""
        echo "触发条件:"
        echo "  • 距离上次备份超过24小时"
        echo "  • 文件大小变化超过10KB"
        echo ""
        echo "备份位置:"
        echo "  • 本地: $BACKUP_ROOT"
        echo "  • GitHub: ${GITHUB_REPO:-未设置}"
        echo ""
        echo "重要提示:"
        echo "  1. 请在脚本中设置 GITHUB_REPO 变量"
        echo "  2. 确保已配置 GitHub SSH 密钥"
        echo "  3. 首次使用请运行: $0 --init-git"
        ;;
    *)
        # 正常执行
        main
        ;;
esac