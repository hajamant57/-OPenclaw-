# 三层记忆系统

## 系统概述
基于 Evermem OS 思想设计的本地三层记忆系统，提供持久高效的记忆管理。

## 快速开始

### 查看今日记忆
```bash
cat daily/$(date +%Y-%m-%d).md
```

### 搜索记忆
```bash
./retrieve.sh "关键词"
```

### 添加记忆
1. 编辑当日记忆文件: `nano daily/$(date +%Y-%m-%d).md`
2. 创建项目记忆: 在 `projects/` 目录创建 .md 文件
3. 添加知识: 在 `longterm/knowledge/` 目录创建 .md 文件

## 目录说明
- `daily/` - 每日记忆（保留30天）
- `projects/` - 项目记忆
- `longterm/knowledge/` - 知识记忆
- `longterm/experiences/` - 经验记忆
- `compressed/` - 压缩归档
- `indices/` - 索引文件

## 维护
- 自动维护: 每天凌晨2点执行
- 手动维护: `./maintain.sh`
- 查看日志: `tail -f maintenance.log`

## 设计原则
1. **分层存储**: 工作记忆、短期记忆、长期记忆
2. **智能压缩**: 自动提炼重要信息
3. **关联检索**: 多维度记忆查找
4. **自动化**: 减少人工干预
