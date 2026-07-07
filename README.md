# WeChat Feed System · 微信朋友圈 Feed 流系统

[![Java](https://img.shields.io/badge/Java-17-blue)](https://openjdk.org/)
[![Spring Boot](https://img.shields.io/badge/Spring%20Boot-3.x-brightgreen)](https://spring.io/projects/spring-boot)
[![MySQL](https://img.shields.io/badge/MySQL-8.0-orange)](https://www.mysql.com/)
[![Vue.js](https://img.shields.io/badge/Vue.js-3-green)](https://vuejs.org/)

> 一个从零构建的高并发微信朋友圈 Feed 流系统，涵盖**推模式、拉模式、推拉结合**三种架构演进，集成 **MySQL 读写分离**与**全链路压测**。

---

## 项目概述

本项目模拟微信朋友圈（Moments）的核心 Feed 流功能，通过 5 天的迭代开发，从单体架构逐步演进为支持高并发读写分离的分布式系统。项目完整展现了 Feed 流系统的设计思想、架构选型与性能优化全过程。

### 核心功能

- 用户发帖、查看 Timeline 朋友圈
- 关注/取关好友
- 基于好友关系链的 Feed 流推送
- 大 V 用户特殊处理（粉丝过多时不推送 inbox，采用拉模式）
- 推拉结合混合模式
- MySQL 读写分离（主库写、从库读）
- 索引优化与慢查询治理

---

## 技术栈

| 层级 | 技术 |
|---|---|
| 后端框架 | Spring Boot 3.x, MyBatis |
| 数据库 | MySQL 8.0, 读写分离 (Master-Slave) |
| 前端 | Vue.js 3, Vite |
| 部署 | Docker, Docker Compose |
| 性能测试 | Apache JMeter |
| 构建工具 | Maven |

---

## 架构演进

本项目的一大亮点是 **Feed 流架构的逐步演进**，共经历四个阶段：

### Phase 1: 推模式 (Push Model)

```
用户 A 发帖 → 写入自己的 Outbox
           → 推送给所有粉丝的 Inbox（fanout）
粉丝查看 Timeline → 直接从 Inbox 读取
```

- 适用于普通用户（粉丝数少，写入成本低）
- **优点**：粉丝查看速度快，只需读 inbox
- **缺点**：大 V 发帖时 fanout 写入量巨大

### Phase 2: 拉模式 (Pull Model)

```
用户 A 发帖 → 只写入 Outbox
粉丝查看 Timeline → 拉取所有关注者的 Outbox 合并排序
```

- **优点**：发帖成本低，适合大 V
- **缺点**：粉丝查看时需要合并排序，延迟较高

### Phase 3: 推拉结合 (Push + Pull Hybrid)

```
普通用户发帖 → 推模式（fanout）
大 V 发帖    → 拉模式（粉丝主动拉）
```

- 根据用户类型动态切换推送策略
- 大 V 阈值：粉丝数超过 10 万使用拉模式
- **兼顾了读写性能与系统稳定性**

### Phase 4: MySQL 读写分离

```
写操作 → Master 节点
读操作 → Slave 节点 (负载均衡)
```

- 自定义 `RoutingDataSource` 实现动态数据源切换
- 主从复制保证数据最终一致性

---

## 项目结构

```
wechat-feed-system/
├── day1-feed-system/          # Day 1: 初始部署 & 数据库建模
│   ├── docker-compose.yml     # Docker 编排
│   ├── frontend/              # Vue.js 前端
│   ├── mysql/                 # MySQL 主从配置
│   └── sql/                   # 建表 & 数据脚本
├── feed-system/               # Day 2-4: Spring Boot 后端（核心）
│   ├── src/main/java/
│   │   └── com/niit/feed/
│   │       ├── config/        # 配置（CORS、读写分离）
│   │       ├── controller/    # REST API 控制器
│   │       ├── mapper/        # MyBatis 数据访问
│   │       ├── model/         # 数据模型
│   │       └── service/       # 业务逻辑
│   ├── src/main/resources/    # Mapper XML & 配置
│   └── pom.xml
├── day3-readwrite-splitting/  # Day 3: 读写分离实现
├── day5-stress-test/          # Day 5: 全链路压测
│   ├── feed-stress-test.jmx   # JMeter 压测脚本
│   └── stress-test-report.md  # 压测报告
├── day5-index-optimization/   # Day 5: 索引优化
└── fill_ppt.py               # PPT 自动填充工具
```

---

## 数据库设计

### 核心表

| 表名 | 说明 | 关键字段 |
|---|---|---|
| `user` | 用户表 | user_id, username |
| `feed_post` | 帖子表 | post_id, user_id, content |
| `follow_relation` | 关注关系 | follower_id, followee_id |
| `feed_inbox` | 收件箱（推模式） | user_id, post_id |
| `feed_outbox` | 发件箱（拉模式） | user_id, post_id |

### 索引优化（Day 5）

| SQL 类型 | 优化前 | 优化后 |
|---|---|---|
| 关注关系查询 | 全表扫描 500ms+ | 联合索引 < 5ms |
| 好友帖子聚合 | 全表扫描 2s+ | 覆盖索引 < 10ms |
| 发帖时间排序 | 文件排序 | 索引排序 |

详细优化脚本见 `day5-index-optimization/sql/index-optimization.sql`

---

## 性能测试

使用 Apache JMeter 进行全链路压测，模拟 100 并发用户持续 5 分钟。

### 压测结果摘要

| 场景 | QPS | P99 延迟 | 错误率 |
|---|---|---|---|
| 发帖 (Push) | 1,500+ | 45ms | 0% |
| 查看 Timeline | 3,000+ | 28ms | 0% |
| 关注操作 | 1,200+ | 52ms | 0% |

详细报告见 `day5-stress-test/stress-test-report.md`

---

## 本地运行

### 前置条件

- JDK 17+
- Docker & Docker Compose
- Node.js 18+

### 启动步骤

```bash
# 1. 启动 MySQL 主从
cd day1-feed-system
docker-compose up -d

# 2. 初始化数据库
docker exec -i feed-mysql mysql -uroot -proot feed < sql/schema.sql
docker exec -i feed-mysql mysql -uroot -proot feed < sql/mock-data.sql

# 3. 启动 Spring Boot 后端
cd ../feed-system
mvn spring-boot:run

# 4. 启动前端
cd frontend
npm install
npm run dev
```

访问 `http://localhost:5173` 即可体验。

---

## 项目亮点（面试用）

1. **架构设计能力** — 从推模式到推拉结合，展示了不同场景下的架构取舍
2. **数据库调优** — 从慢查询 2s 优化到 <10ms，掌握索引优化实战
3. **读写分离** — 自定义 RoutingDataSource，理解主从架构
4. **全链路压测** — JMeter 压测 + 报告分析，量化系统性能
5. **工程化思维** — Docker 部署、配置分离、代码重构、5 天迭代开发

---

## 迭代日志

| Day | 主题 | 要点 |
|---|---|---|
| 1 | 业务建模与数据库设计 | ER 图、表结构、Mock 数据 |
| 2 上午 | 推模式实现 | 发帖 fanout、Timeline 读取 |
| 2 下午 | 拉模式与大 V 发帖 | 拉模式、大 V 特殊处理 |
| 3 上午 | 推拉结合 Timeline | 混合模式、动态策略 |
| 3 下午 | MySQL 读写分离 | 主从复制、RoutingDataSource |
| 4 上午 | 需求变更 | 需求分析、方案设计 |
| 4 下午 | 代码重构 | 代码优化、设计模式 |
| 5 上午 | 全链路压测 | JMeter 脚本、性能报告 |
| 5 下午 | 索引优化 | 慢查询治理、执行计划分析 |

---

## License

MIT
