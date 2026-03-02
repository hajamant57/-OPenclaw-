#!/bin/bash

# OpenClaw GitHub 恢复系统
# 用于从本地备份或 GitHub 仓库恢复配置文件和记忆文件

set -e

# 配置
WORKSPACE_DIR="/home/wuxi/.openclaw/workspace"
BACKUP_ROOT="/home/wuxi/.openclaw/backups"
GITHUB_REPO="git@github.com:hajamant57/-OPenclaw-.git"  # 请在此设置您的 GitHub 仓库地址

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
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

# 检查备份源
check_backup_sources() {
    local sources=()
    
    # 检查本地备份
    if [ -d "$BACKUP_ROOT" ] && [ "$(ls -A "$BACKUP_ROOT/weekly" 2>/dev/null | wc -l)" -gt 0 ]; then
        sources+=("local")
    fi
    
    # 检查 GitHub 仓库
    if [ -n "$GITHUB_REPO" ] && [ -d "$WORKSPACE_DIR/.git" ]; then
        sources+=("github")
    fi
    
    echo "${sources[@]}"
}

# 列出所有本地备份
list_local_backups() {
    print_info "本地备份:"
    
    if [ ! -d "$BACKUP_ROOT/weekly" ]; then
        print_warning "未找到本地备份目录"
        return 1
    fi
    
    local count=0
    for day in Monday Tuesday Wednesday Thursday Friday Saturday Sunday; do
        if [ -d "$BACKUP_ROOT/weekly/$day" ]; then
            local backups=($(ls -1 "$BACKUP_ROOT/weekly/$day/" 2>/dev/null | sort -r))
            for backup in "${backups[@]}"; do
                if [ -d "$BACKUP_ROOT/weekly/$day/$backup" ]; then
                    local size=$(du -sh "$BACKUP_ROOT/weekly/$day/$backup" 2>/dev/null | cut -f1)
                    local files=$(find "$BACKUP_ROOT/weekly/$day/$backup" -type f | wc -l)
                    local manifest="$BACKUP_ROOT/weekly/$day/$backup/backup_manifest.txt"
                    local backup_info=""
                    
                    if [ -f "$manifest" ]; then
                        backup_info=$(grep -E "备份时间:|备份类型:" "$manifest" | head -2 | tr '\n' ' ')
                    fi
                    
                    echo "  $((++count)). $day/$backup"
                    echo "     大小: $size, 文件数: $files"
                    echo "     信息: $backup_info"
                    echo ""
                fi
            done
        fi
    done
    
    if [ $count -eq 0 ]; then
        print_warning "未找到任何本地备份"
    fi
}

# 从本地备份恢复
restore_from_local() {
    local backup_path="$1"
    
    if [ ! -d "$backup_path" ]; then
        print_error "备份目录不存在: $backup_path"
        return 1
    fi
    
    print_info "从本地备份恢复: $backup_path"
    
    # 检查备份清单
    if [ -f "$backup_path/backup_manifest.txt" ]; then
        print_info "备份信息:"
        head -15 "$backup_path/backup_manifest.txt"
        echo ""
    fi
    
    # 确认恢复
    read -p "确定要恢复这个备份吗？这将覆盖当前文件。 (y/N): " confirm
    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        print_warning "恢复已取消"
        return 0
    fi
    
    # 创建恢复前的备份
    local restore_backup_dir="$BACKUP_ROOT/restore_backup_$(date +%Y%m%d_%H%M%S)"
    mkdir -p "$restore_backup_dir"
    
    print_info "创建恢复前的备份: $restore_backup_dir"
    
    # 备份当前重要文件
    local important_files=(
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
    
    for item in "${important_files[@]}"; do
        if [ -e "$WORKSPACE_DIR/$item" ]; then
            mkdir -p "$restore_backup_dir/$(dirname "$item")"
            cp -r "$WORKSPACE_DIR/$item" "$restore_backup_dir/$item" 2>/dev/null || true
        fi
    done
    
    # 执行恢复
    print_info "开始恢复文件..."
    
    # 恢复所有文件
    rsync -av --delete "$backup_path/" "$WORKSPACE_DIR/" 2>/dev/null || true
    
    # 确保特定文件存在
    for item in "${important_files[@]}"; do
        if [ ! -e "$WORKSPACE_DIR/$item" ] && [ -e "$backup_path/$item" ]; then
            mkdir -p "$WORKSPACE_DIR/$(dirname "$item")"
            cp -r "$backup_path/$item" "$WORKSPACE_DIR/$item"
        fi
    done
    
    print_success "本地恢复完成！"
    print_info "恢复前的备份保存在: $restore_backup_dir"
    
    # 显示恢复的文件
    print_info "已恢复的文件:"
    find "$backup_path" -type f -name "*.md" -o -name "*.yaml" | while read file; do
        local rel_path="${file#$backup_path/}"
        echo "  - $rel_path"
    done | head -20
    
    print_info "总计恢复文件数: $(find "$backup_path" -type f | wc -l)"
}

# 从 GitHub 恢复
restore_from_github() {
    print_info "从 GitHub 恢复..."
    
    if [ -z "$GITHUB_REPO" ]; then
        print_error "未设置 GitHub 仓库地址"
        return 1
    fi
    
    cd "$WORKSPACE_DIR"
    
    # 检查是否已初始化 Git
    if [ ! -d ".git" ]; then
        print_info "初始化 Git 仓库..."
        git init
        git remote add origin "$GITHUB_REPO"
    fi
    
    # 创建恢复前的备份
    local restore_backup_dir="$BACKUP_ROOT/restore_backup_$(date +%Y%m%d_%H%M%S)"
    mkdir -p "$restore_backup_dir"
    
    print_info "创建恢复前的备份: $restore_backup_dir"
    
    # 备份当前重要文件
    local important_files=(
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
    
    for item in "${important_files[@]}"; do
        if [ -e "$item" ]; then
            mkdir -p "$restore_backup_dir/$(dirname "$item")"
            cp -r "$item" "$restore_backup_dir/$item" 2>/dev/null || true
        fi
    done
    
    # 确认恢复
    read -p "确定要从 GitHub 恢复吗？这将覆盖当前文件。 (y/N): " confirm
    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        print_warning "恢复已取消"
        return 0
    fi
    
    # 获取最新代码
    print_info "拉取最新代码..."
    git fetch origin
    git reset --hard origin/master
    
    if [ $? -eq 0 ]; then
        print_success "GitHub 恢复完成！"
        print_info "恢复前的备份保存在: $restore_backup_dir"
        
        # 显示恢复的文件
        print_info "已恢复的文件:"
        for item in "${important_files[@]}"; do
            if [ -e "$item" ]; then
                echo "  - $item"
            fi
        done
    else
        print_error "GitHub 恢复失败"
        return 1
    fi
}

# 克隆 GitHub 仓库（全新安装）
clone_from_github() {
    print_info "从 GitHub 克隆仓库..."
    
    if [ -z "$GITHUB_REPO" ]; then
        print_error "未设置 GitHub 仓库地址"
        return 1
    fi
    
    # 确认操作
    read -p "这将克隆 GitHub 仓库到当前目录，现有文件可能会被覆盖。继续？ (y/N): " confirm
    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        print_warning "操作已取消"
        return 0
    fi
    
    # 备份现有文件
    if [ "$(ls -A "$WORKSPACE_DIR" 2>/dev/null | wc -l)" -gt 0 ]; then
        local backup_dir="$BACKUP_ROOT/clone_backup_$(date +%Y%m%d_%H%M%S)"
        mkdir -p "$backup_dir"
        print_info "备份现有文件到: $backup_dir"
        cp -r "$WORKSPACE_DIR"/* "$backup_dir/" 2>/dev/null || true
    fi
    
    # 克隆仓库
    git clone "$GITHUB_REPO" "$WORKSPACE_DIR.tmp"
    
    if [ $? -eq 0 ]; then
        # 移动文件
        rm -rf "$WORKSPACE_DIR"
        mv "$WORKSPACE_DIR.tmp" "$WORKSPACE_DIR"
        print_success "GitHub 克隆完成！"
        
        # 显示克隆的文件
        print_info "已克隆的文件:"
        ls -la "$WORKSPACE_DIR/" | grep -E "\.md$|\.yaml$" | head -10
    else
        print_error "GitHub 克隆失败"
        return 1
    fi
}

# 查找最新本地备份
find_latest_local_backup() {
    local latest_backup=""
    local latest_time=0
    
    # 查找最新的备份
    for day in Monday Tuesday Wednesday Thursday Friday Saturday Sunday; do
        if [ -d "$BACKUP_ROOT/weekly/$day" ]; then
            local backups=($(ls -1 "$BACKUP_ROOT/weekly/$day/" 2>/dev/null | sort -r))
            for backup in "${backups[@]}"; do
                local backup_dir="$BACKUP_ROOT/weekly/$day/$backup"
                if [ -d "$backup_dir" ]; then
                    local backup_time=$(stat -c %Y "$backup_dir" 2>/dev/null || echo "0")
                    if [ $backup_time -gt $latest_time ]; then
                        latest_time=$backup_time
                        latest_backup="$backup_dir"
                    fi
                fi
            done
        fi
    done
    
    echo "$latest_backup"
}

# 快速恢复
quick_restore() {
    print_info "快速恢复..."
    
    # 检查可用备份源
    local sources=($(check_backup_sources))
    
    if [ ${#sources[@]} -eq 0 ]; then
        print_error "未找到任何备份源"
        return 1
    fi
    
    # 优先使用本地备份
    local selected_source=""
    
    for source in "${sources[@]}"; do
        if [ "$source" = "local" ]; then
            selected_source="local"
            break
        elif [ "$source" = "github" ]; then
            selected_source="github"
        fi
    done
    
    case "$selected_source" in
        "local")
            local latest_backup=$(find_latest_local_backup)
            if [ -n "$latest_backup" ]; then
                print_info "找到最新本地备份: $latest_backup"
                restore_from_local "$latest_backup"
            else
                print_error "未找到本地备份"
                return 1
            fi
            ;;
        "github")
            print_info "从 GitHub 恢复..."
            restore_from_github
            ;;
        *)
            print_error "未知备份源"
            return 1
            ;;
    esac
}

# 交互式恢复菜单
interactive_restore() {
    while true; do
        echo ""
        echo "=== OpenClaw GitHub 恢复系统 ==="
        echo "1. 列出本地备份"
        echo "2. 从本地备份恢复"
        echo "3. 从 GitHub 恢复"
        echo "4. 从 GitHub 克隆（全新安装）"
        echo "5. 快速恢复最新备份"
        echo "6. 检查备份源状态"
        echo "7. 退出"
        echo ""
        
        read -p "请选择操作 (1-7): " choice
        
        case $choice in
            1)
                list_local_backups
                ;;
            2)
                list_local_backups
                echo ""
                read -p "请输入要恢复的备份路径 (格式: Monday/2026-03-01): " backup_input
                if [ -n "$backup_input" ]; then
                    restore_from_local "$BACKUP_ROOT/weekly/$backup_input"
                fi
                ;;
            3)
                restore_from_github
                ;;
            4)
                clone_from_github
                ;;
            5)
                quick_restore
                ;;
            6)
                print_info "备份源状态:"
                local sources=($(check_backup_sources))
                if [ ${#sources[@]} -eq 0 ]; then
                    print_warning "未找到任何备份源"
                else
                    for source in "${sources[@]}"; do
                        case "$source" in
                            "local")
                                echo "✅ 本地备份: $BACKUP_ROOT"
                                ;;
                            "github")
                                echo "✅ GitHub 备份: $GITHUB_REPO"
                                ;;
                        esac
                    done
                fi
                ;;
            7)
                print_info "退出恢复系统"
                exit 0
                ;;
            *)
                print_error "无效选择"
                ;;
        esac
    done
}

# 显示帮助信息
show_help() {
    echo "OpenClaw GitHub 恢复系统"
    echo "使用方法: $0 [选项]"
    echo ""
    echo "选项:"
    echo "  --quick, -q         快速恢复最新备份"
    echo "  --interactive, -i   交互式恢复菜单"
    echo "  --list-local, -ll   列出本地备份"
    echo "  --github, -g        从 GitHub 恢复"
    echo "  --clone, -c         从 GitHub 克隆（全新安装）"
    echo "  --status, -s        检查备份源状态"
    echo "  --help, -h          显示帮助信息"
    echo ""
    echo "示例:"
    echo "  $0 --quick          快速恢复最新备份"
    echo "  $0 --list-local     列出所有本地备份"
    echo "  $0 --github         从 GitHub 恢复"
    echo "  $0                  进入交互式菜单"
    echo ""
    echo "重要提示:"
    echo "  1. 请在脚本中设置 GITHUB_REPO 变量"
    echo "  2. 确保已配置 GitHub SSH 密钥"
    echo "  3. 恢复前会自动创建备份"
}

# 主函数
main() {
    print_info "OpenClaw GitHub 恢复系统启动"
    
    # 检查参数
    case "$1" in
        "--quick" | "-q")
            quick_restore
            ;;
        "--interactive" | "-i")
            interactive_restore
            ;;
        "--list-local" | "-ll")
            list_local_backups
            ;;
        "--github" | "-g")
            restore_from_github
            ;;
        "--clone" | "-c")
            clone_from_github
            ;;
        "--status" | "-s")
            print_info "备份源状态:"
            local sources=($(check_backup_sources))
            if [ ${#sources[@]} -eq 0 ]; then
                print_warning "未找到任何备份源"
            else
                for source in "${sources[@]}"; do
                    case "$source" in
                        "local")
                            echo "✅ 本地备份: $BACKUP_ROOT"
                            ;;
                        "github")
                            echo "✅ GitHub 备份: $GITHUB_REPO"
                            ;;
                    esac
                done
            fi
            ;;
        "--help" | "-h")
            show_help
            ;;
        *)
            # 默认进入交互式菜单
            interactive_restore
            ;;
    esac
}

# 执行主函数
main "$@"