#!/bin/bash
# 记忆维护脚本

MEMORY_ROOT="/home/wuxi/.openclaw/workspace/memory"
LOG_FILE="$MEMORY_ROOT/maintenance.log"

echo "=== 记忆维护 $(date) ===" >> "$LOG_FILE"

# 1. 确保今日记忆存在
TODAY=$(date +%Y-%m-%d)
if [ ! -f "$MEMORY_ROOT/daily/$TODAY.md" ]; then
    echo "创建今日记忆文件" >> "$LOG_FILE"
    echo "# $TODAY 记忆" > "$MEMORY_ROOT/daily/$TODAY.md"
    echo "" >> "$MEMORY_ROOT/daily/$TODAY.md"
    echo "## 时间线" >> "$MEMORY_ROOT/daily/$TODAY.md"
    echo "- $(date +%H:%M) 自动维护执行" >> "$MEMORY_ROOT/daily/$TODAY.md"
fi

# 2. 清理30天前的记忆
find "$MEMORY_ROOT/daily" -name "*.md" -mtime +30 -exec echo "归档: {}" >> "$LOG_FILE" \;

# 3. 更新索引
find "$MEMORY_ROOT/daily" -name "*.md" -mtime -7 > "$MEMORY_ROOT/indices/recent.txt" 2>/dev/null

echo "维护完成" >> "$LOG_FILE"
