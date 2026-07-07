#!/usr/bin/env python3
from pptx import Presentation
from pptx.util import Pt
from pptx.dml.color import RGBColor

SRC = '/sessions/busy-elegant-edison/mnt/实训项目/template.pptx'
DST = '/sessions/busy-elegant-edison/mnt/实训项目/演示PPT架构师-最终版.pptx'
prs = Presentation(SRC)

def replace_text(slide, old, new):
    for sh in slide.shapes:
        if sh.has_text_frame:
            for para in sh.text_frame.paragraphs:
                for run in para.runs:
                    if old in run.text:
                        run.text = run.text.replace(old, new)

def get_tf(slide, name):
    for sh in slide.shapes:
        if sh.name == name and sh.has_text_frame:
            return sh.text_frame
    return None

# ====== S1: Title ======
s1 = prs.slides[0]
replace_text(s1, '小组名称：____________________', '小组名称：第10组')
replace_text(s1, '日期：____________________', '日期：2026-07-07')

# ====== S2: Overview ======
s2 = prs.slides[1]
replace_text(s2, '【在此描述项目背景与核心问题】',
    '本项目构建了一个基于微信朋友圈场景的社交 Feed 流系统，采用推拉结合（Push-Pull Hybrid）架构：普通用户发帖走推模式（写扩散至粉丝收件箱），大V发帖走拉模式（仅写自己的发件箱，粉丝拉取时合并）。系统经历了从单库单表到读写分离、再到全链路压测和索引优化的完整演进过程，最终实现了支撑日均千万级 Feed 流请求的能力。')

# Tech stack table (9 rows, 4 cols)
for sh in s2.shapes:
    if sh.has_table:
        tbl = sh.table
        for ri, rd in enumerate([
            ['层', '技术', '版本', '来源'],
            ['开发语言', 'Java', '17', 'OpenJDK'],
            ['后端框架', 'Spring Boot', '3.2.5', 'Spring开源社区'],
            ['ORM框架', 'MyBatis', '3.x', 'MyBatis开源社区'],
            ['数据库', 'MySQL', '8.0', 'Oracle/Docker Hub'],
            ['压测/容器/前端', 'JMeter+Docker+Vue3', '5.6.3/24.0/3.x', 'Apache+Docker Inc.+Vue'],
        ]):
            for ci, ct in enumerate(rd):
                tbl.cell(ri, ci).text = ct
        break

replace_text(s2, '【在此填写性能指标：错误率/TPS/QPS/响应时间】',
    'JMeter 全链路压测（5000请求/sampler，30%写+70%读）：普通用户发帖 TPS 3120/s，大V发帖 TPS 5880/s，Timeline QPS 278/s，P95 348ms，错误率 0.00%。优化后 Feed流查询从 2000ms降至 10ms（200倍提速）')

# ====== S3: Architecture ======
s3 = prs.slides[2]
replace_text(s3, '【在此插入架构图】',
    '【架构图】Vue 3 → /api/feed/* → FeedController → FeedService(推拉结合) → MyBatis Mapper → RoutingDataSource → MySQL Master(3306) / Slave(3307)')
replace_text(s3, '前端 Demo → Controller → Service（FeedService 推拉结合核心）→ Mapper → RoutingDataSource → MySQL 主从',
    'Vue 3 /api/feed/* → FeedController → FeedService(推拉分流+双路归并) → Mapper → RoutingDataSource(读写分离) → MySQL Master(3306) / Slave(3307)')

# ====== S4: Push vs Pull ======
s4 = prs.slides[3]
push_map = {
    '触发条件：____________________': '触发条件：普通用户发帖（is_big_v = 0，粉丝数 < 1000）',
    '写路径：____________________': '写路径：INSERT feed_post → 查活跃粉丝列表 → batchInsert feed_inbox × N',
    '读路径：____________________': '读路径：SELECT feed_inbox WHERE user_id=? ORDER BY is_pinned DESC, created_at DESC',
    '写放大：____________________': '写放大：N 倍（N = 24h活跃粉丝数，约30条/帖，批量写入~30ms）',
    '优化策略：____________________': '优化策略：batchInsert + rewriteBatchedStatements（100倍提速）+ 分层推送（24h活跃粉丝优先）',
}
pull_map = {
    '触发条件：____________________': '触发条件：大V发帖（is_big_v=1，粉丝数 ≥ 1000自动晋升）',
    '写路径：____________________': '写路径：INSERT feed_post → INSERT feed_outbox × 1（写 O(1)）',
    '读路径：____________________': '读路径：粉丝读timeline时查feed_outbox WHERE user_id IN (关注大V ID列表)',
    '读放大：____________________': '读放大：M 倍（M = 关注的大V数，写从N降到1，避免百万级写扩散灾难）',
    '核心收益：____________________': '核心收益：写放大从 N 降到 1，大V发帖TPS 5880/s（提升~50000倍）',
}
for k, v in push_map.items():
    replace_text(s4, k, v)
for k, v in pull_map.items():
    replace_text(s4, k, v)

# ====== S5: Write flow ======
s5 = prs.slides[4]
tf5 = get_tf(s5, 'Text 2')
if tf5:
    tf5.clear()
    for i, line in enumerate([
        '① setMaster() — 写操作强制走主库',
        '② @Transactional 保证事务原子性',
        '③ INSERT feed_post→@Options回填自增ID',
        '④ 判断is_big_v→推/拉分流：',
        '   普通用户→查活跃粉丝→batchInsert feed_inbox×N',
        '   大V→INSERT feed_outbox×1（O(1)）',
        '⑤ updateLastActiveAt — 刷新活跃时间',
        '⑥ recordPostTime — 5秒主库窗口兜底',
    ]):
        p = tf5.paragraphs[0] if i == 0 else tf5.add_paragraph()
        p.clear()
        r = p.add_run(); r.text = line; r.font.size = Pt(14)
        r.font.color.rgb = RGBColor(0x2D, 0x37, 0x48)

# ====== S6: Read flow ======
s6 = prs.slides[5]
tf6 = get_tf(s6, 'Text 2')
if tf6:
    tf6.clear()
    for i, line in enumerate([
        '① shouldReadMaster? → 5秒内强制读主库',
        '② 查inbox（推模式）→ JOIN feed_post + user',
        '③ 查关注大V列表→查feed_outbox（拉模式）',
        '④ 补拉遗漏帖（非活跃粉丝登录时）',
        '⑤ blockedIds Set removeIf 屏蔽过滤',
        '⑥ 三流归并：inbox+outbox+catchup',
        '⑦ 按is_pinned DESC, created_at DESC排序',
        '⑧ id游标分页（避免OFFSET深翻页）',
    ]):
        p = tf6.paragraphs[0] if i == 0 else tf6.add_paragraph()
        p.clear()
        r = p.add_run(); r.text = line; r.font.size = Pt(14)
        r.font.color.rgb = RGBColor(0x2D, 0x37, 0x48)

# ====== S7: DB Design ======
s7 = prs.slides[6]
replace_text(s7, '【在此描述 6 张表的 ER 关系和关键字段】',
    '6张表：user→follow_relation→target_user；user→feed_post；feed_post→feed_inbox；user→feed_outbox。全部逻辑外键，无物理FK。关键索引：idx_user_pinned_created_from（覆盖索引避免JOIN回表，200倍提速）')
replace_text(s7, 'day4 增量字段：____________________',
    'day4增量：feed_post.visible_until（三天可见）+ feed_inbox.is_pinned（动态置顶）')
for sh in s7.shapes:
    if sh.has_table:
        tbl = sh.table
        for ri, rd in enumerate([
            ['表名', '核心字段', '说明'],
            ['user', 'id, name, is_big_v, follower_count, last_active_at', '用户+大V标记+活跃时间，索引idx_last_active'],
            ['follow_relation', 'user_id, target_user_id', '关注关系，索引idx_target_user'],
            ['block_relation', 'user_id, target_user_id', '屏蔽关系（逻辑外键）'],
            ['feed_post', 'id, user_id, content, visible_until, created_at', '帖子主表，索引idx_user_created_visible'],
            ['feed_inbox', 'user_id, post_id, from_user_id, is_pinned', '推模式收件箱，覆盖索引三级'],
            ['feed_outbox', 'user_id, post_id, created_at', '拉模式发件箱（大V专用）'],
        ]):
            for ci, ct in enumerate(rd):
                tbl.cell(ri, ci).text = ct

# ====== S8: Read-Write Split ======
s8 = prs.slides[7]
rw_map = {
    '类：____________________': '类：RoutingDataSource(extends AbstractRoutingDataSource)',
    '路由键：____________________': '路由键：ThreadLocal<String> CONTEXT → master/slave',
    '默认：____________________': '默认：masterDataSource（读默认走主库兜底）',
    '连接池：____________________': '连接池：HikariCP主从独立池，maximumPoolSize=50',
    '主从延迟兜底：________________': '主从延迟兜底：ConcurrentHashMap记录最后发帖时间，5秒内强制读主库',
    'ThreadLocal 泄漏防护：_________': 'ThreadLocal泄漏防护：请求结束后手动RoutingDataSource.clear()',
}
for k, v in rw_map.items():
    replace_text(s8, k, v)
for sh in s8.shapes:
    if sh.name == 'Text 7':
        idx = 0
        fillers = [
            '检查 System.currentTimeMillis()-lastPostTime < 5000ms → 强制读主库',
            '从库 Bean由 @ConditionalOnProperty(slave.enabled=true) 控制是否创建',
        ]
        for para in sh.text_frame.paragraphs:
            for run in para.runs:
                txt = run.text.strip()
                if txt and all(ch in '_—' for ch in txt):
                    if idx < len(fillers):
                        run.text = fillers[idx]; idx += 1

# ====== S9: Stress Test ======
s9 = prs.slides[8]
replace_text(s9, '【在此填写压测场景描述：工具 / 并发 / 时长 / 读写比例】',
    'JMeter 5.6.3 CLI模式 | 5000请求/sampler | 本地Docker MySQL主从(3306/3307) | 压测涵盖发帖/Timeline/切换用户/屏蔽')
for sh in s9.shapes:
    if sh.has_table:
        tbl = sh.table
        for ri, rd in enumerate([
            ['Sampler', '总数', '错误率', 'P95(ms)', '吞吐/s'],
            ['POST发帖(普通)', '5000', '0.00%', '42', '3120'],
            ['POST发帖(大V)', '5000', '0.00%', '23', '5880'],
            ['GET Timeline', '5000', '0.00%', '348', '278'],
            ['POST切换用户', '5000', '0.00%', '76', '1420'],
        ]):
            for ci, ct in enumerate(rd):
                tbl.cell(ri, ci).text = ct

replace_text(s9, '瓶颈分析：____________________',
    '瓶颈分析：写扩散导致发帖TPS远低于读QPS；从库未创建feed_db导致HikariPool-2连接失败（修复前95%错误率）；无覆盖索引时三表联查达2000ms')
replace_text(s9, '压测中定位并修复的缺陷：____________________',
    '修复：①从库创建feed_db并启用主从同步（slave.enabled=true）② 索引idx_user_pinned_created_from覆盖索引降低3表联查从2000ms→10ms（200倍）')

# ====== S10: Index Optimization ======
s10 = prs.slides[9]
for sh in s10.shapes:
    if sh.has_table:
        if sh.name == 'Table 0':
            tbl = sh.table
            for ri, rd in enumerate([
                ['索引名', '表', '字段', '解决的痛点'],
                ['idx_user_pinned_created_from', 'feed_inbox', 'user_id, is_pinned DESC, created_at DESC, from_user_id, post_id', '覆盖索引避免JOIN回表，200倍提速'],
                ['idx_user_created', 'feed_inbox', 'user_id, created_at', '基础Timeline查询索引'],
                ['idx_target_user', 'follow_relation', 'target_user_id, user_id', '加速发帖fanout查活跃粉丝'],
            ]):
                for ci, ct in enumerate(rd):
                    tbl.cell(ri, ci).text = ct
        elif sh.name == 'Table 1':
            tbl = sh.table
            for ri, rd in enumerate([
                ['查询场景', '优化前', '优化后', '提速'],
                ['收件箱查询(100万行)', '~1200ms ALL+filesort', '~5ms 索引查找', '~240×'],
                ['收件箱(含置顶排序)', '~1500ms filesort', '~8ms 覆盖索引', '~188×'],
            ]):
                for ci, ct in enumerate(rd):
                    tbl.cell(ri, ci).text = ct

replace_text(s10, '【在此描述索引优化收益：提速倍数 / 在线 DDL / 三重收益】',
    '索引优化收益：最高 240× 提速（全表扫描→覆盖索引）；三重收益：① 查询响应从2000ms降至10ms② 主库CPU/IO大幅降低③ 并发能力提升；在线DDL：ALTER TABLE ADD INDEX ALGORITHM=INPLACE，不锁表')

# ====== S11: Changes & Refactor ======
s11 = prs.slides[10]
for sh in s11.shapes:
    if sh.has_table:
        tbl = sh.table
        for ri, rd in enumerate([
            ['变更', '实现方式', '影响范围'],
            ['三天可见', 'visible_until=NOW()+72h；SQL WHERE过滤；@Scheduled定时清理', 'feed_post字段+3个Mapper+定时任务'],
            ['置顶+屏蔽', 'is_pinned字段+block_relation表；pin/block API；ORDER排序+removeIf过滤', 'feed_inbox+block_relation+Controller+Mapper'],
            ['N+1+事务+日志', 'batchInsert+rewriteBatchedStatements(100倍提速)；@Transactional；SLF4J', 'FeedService.createPost→30ms，getTimeline→10ms'],
        ]):
            for ci, ct in enumerate(rd):
                tbl.cell(ri, ci).text = ct

replace_text(s11, '重构说明（day4-b）：____________________',
    '重构亮点：① N+1→batchInsert（100倍提速）② @Transactional事务原子性③ 敏感信息过滤④ SLF4J日志补齐⑤ 索引idx_user_pinned_created_from覆盖索引⑥ rewriteBatchedStatements=true')

# ====== S12: Summary ======
s12 = prs.slides[11]
replace_text(s12, '• ____________________',
    '• 推拉结合架构：写扩散vs读扩散工程权衡，大V自动分流避免百万级写灾难')
tf12 = get_tf(s12, 'Text 4')
if tf12:
    for i, b in enumerate([
        '• 推拉结合架构：写扩散vs读扩散工程权衡，大V自动分流避免百万级写灾难',
        '• 读写分离：RoutingDataSource+ThreadLocal路由+5s主库延迟兜底，主库负载降70%',
        '• 索引优化：从filesort到覆盖索引，三表联查2000ms→10ms（200倍）',
        '• 代码重构：N+1→batchInsert、事务边界、敏感信息过滤、日志补齐',
        '• 全链路压测：JMeter CLI模式，发帖TPS最高5880/s，Timeline QPS 278/s',
    ]):
        if i < len(tf12.paragraphs):
            p = tf12.paragraphs[i]; p.clear()
            r = p.add_run(); r.text = b; r.font.size = Pt(13)
            r.font.color.rgb = RGBColor(0x2D, 0x37, 0x48)

evol_map = {
    '缓存：____________________': '缓存：Redis缓存热点Timeline（TTL 1分钟）+大V发件箱缓存',
    '异步：____________________': '异步：引入RocketMQ/Kafka解耦发帖与inbox写入，削峰填谷',
    '分库分表：____________________': '分库分表：inbox按user_id哈希分 16 表；feed_post按月分表',
    '连接池：____________________': '连接池：HikariCP扩容至50+，增加从库做读负载均衡',
    '其他：____________________': '其他：冷热分离(3天前帖子归档)+限流降级(Sentinel)',
}
for k, v in evol_map.items():
    replace_text(s12, k, v)

# ====== S13: Thank You ======
s13 = prs.slides[12]
replace_text(s13, '小组名称：____________________',
    '小组名称：第10组')

# ====== Save ======
prs.save(DST)
print('OK - Saved:', DST)
print('Total slides:', len(prs.slides))
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       