# MySQL GTID 主从复制 — 搭建步骤与原理解析

## 前提条件

- 两台 MySQL 8.0 实例（可同一台机器不同端口）
- 主库数据存在（有 binlog）
- 复制用户已创建

## 搭建步骤

### 1. 主库配置

```ini
# my.cnf
[mysqld]
server-id       = 1
log_bin         = /var/lib/mysql/binlog
binlog_format   = ROW
gtid_mode       = ON
enforce_gtid_consistency = ON
expire_logs_days = 7
```

重启主库后创建复制用户：

```sql
CREATE USER 'repl'@'%' IDENTIFIED BY 'ReplPass123!';
GRANT REPLICATION SLAVE ON *.* TO 'repl'@'%';
FLUSH PRIVILEGES;
```

### 2. 主库全量备份（给从库做起点）

```bash
mysqldump -u root -p \
  --all-databases \
  --single-transaction \
  --master-data=2 \
  --set-gtid-purged=ON \
  > /backup/master_dump.sql
```

### 3. 从库配置

```ini
# my.cnf (从库)
[mysqld]
server-id       = 2
gtid_mode       = ON
enforce_gtid_consistency = ON
relay_log       = /var/lib/mysql_slave/relay-log
read_only       = ON
```

### 4. 从库导入备份

```bash
mysql -u root -p -P3307 < /backup/master_dump.sql
```

### 5. 建立复制

```sql
mysql -u root -p -P3307

CHANGE MASTER TO
  MASTER_HOST         = '127.0.0.1',
  MASTER_PORT         = 3306,
  MASTER_USER         = 'repl',
  MASTER_PASSWORD     = 'ReplPass123!',
  MASTER_AUTO_POSITION = 1;

START SLAVE;
```

### 6. 验证

```sql
SHOW SLAVE STATUS\G
```

关键字段：
| 字段 | 期望值 | 含义 |
|------|--------|------|
| Slave_IO_Running | Yes | I/O 线程在接收 binlog |
| Slave_SQL_Running | Yes | SQL 线程在执行 relay log |
| Seconds_Behind_Master | 0 | 无延迟 |

## 原理解析

### 三个线程

```
主库 Dump Thread  →  推 binlog
从库 I/O Thread   →  收 binlog → 写入 relay log
从库 SQL Thread   →  执行 relay log → 数据一致
```

### GTID vs 传统方式

| 传统方式 | GTID |
|----------|------|
| 靠 binlog 文件名 + 字节位置 | 靠全局事务 ID (server_uuid:txn_id) |
| 换主库需手动找位置 | MASTER_AUTO_POSITION=1 自动协商 |
| Failover 慢 | Failover 快 |

### 与 Oracle Data Guard 对比

| 维度 | Oracle DG | MySQL 主从 |
|------|-----------|-----------|
| 变更传输 | Redo (块级) | binlog (SQL 级) |
| 应用方式 | MRP 块应用 (物理) | SQL Thread 执行 (逻辑) |
| 同步模式 | SYNC / ASYNC | 半同步 / 异步 |
| 管理工具 | Broker (dgmgrl) | Orchestrator / 手动 |
