# 场景：主库宕机 Failover

## 故障描述

MySQL 主库（3306）突然宕机，从库（3307）需要接管成为新主库，业务写操作不能中断。

## 步骤

### 1. 模拟主库宕机

```bash
sudo systemctl stop mysql    # 或 Ubuntu: sudo systemctl stop mysql
# 确认主库已停
mysql -u root -p -P3306 -e "SELECT 1;"   # 应该连不上
```

### 2. 查看从库状态（确认数据追上了）

```bash
mysql -u root -p -P3307 -e "SHOW SLAVE STATUS\G" | grep -E "Running|Behind|Gtid"
```

期望：`Slave_IO_Running: No`（主库已挂，I/O 线程连不上主库是正常的），`Seconds_Behind_Master: 0`（数据已追平）。

### 3. 从库提升为主库

```sql
mysql -u root -p -P3307

STOP SLAVE;
RESET SLAVE ALL;              -- 清除复制配置

SET GLOBAL read_only = OFF;   -- 关闭只读，允许写入
```

### 4. 验证新主库可用

```sql
-- 写入测试
INSERT INTO test_lab.test_orders VALUES (7777777, 'FAILOVER_TEST', 100, 'PENDING', NOW(), 'failover');

-- 查询验证
SELECT * FROM test_lab.test_orders WHERE order_id = 7777777;
```

### 5. （可选）原主库恢复后变成从库

```sql
-- 在原主库（3306）恢复后
CHANGE MASTER TO
  MASTER_HOST = '127.0.0.1',
  MASTER_PORT = 3307,
  MASTER_USER = 'repl',
  MASTER_PASSWORD = 'ReplPass123!',
  MASTER_AUTO_POSITION = 1;

START SLAVE;
```

## 关键认知

- Failover 前确认从库数据已追平（`Seconds_Behind_Master: 0`）
- `RESET SLAVE ALL` 清掉旧复制关系
- Failover 后立刻全量备份新主库（现在是单点）
- 原主库恢复后，需要用 `MASTER_AUTO_POSITION=1` 重新加入
