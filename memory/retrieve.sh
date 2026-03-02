#!/bin/bash
# 简单记忆检索脚本

MEMORY_ROOT="/home/wuxi/.openclaw/workspace/memory"
QUERY="$1"

if [ -z "$QUERY" ]; then
    echo "使用方法: $0 <搜索关键词>"
    exit 1
fi

echo "🔍 搜索记忆: '$QUERY'"
echo ""

echo "📅 近期记忆:"
find "$MEMORY_ROOT/daily" -name "*.md" -exec grep -l "$QUERY" {} \; 2>/dev/null | head -5

echo ""
echo "📚 知识记忆:"
find "$MEMORY_ROOT/longterm" -name "*.md" -exec grep -l "$QUERY" {} \; 2>/dev/null | head -5

echo ""
echo "📁 项目记忆:"
find "$MEMORY_ROOT/projects" -name "*.md" -exec grep -l "$QUERY" {} \; 2>/dev/null | head -5
