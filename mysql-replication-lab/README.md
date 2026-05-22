# MySQL GTID 主从复制 — 高可用演练

搭建 MySQL 8.0 GTID 主从复制，测试从库延迟恢复与主库宕机 Failover 场景。

## 架构

```
┌─────────────┐   binlog (GTID)    ┌─────────────┐
│  Master     │ ──────────────────→│  Slave      │
│  Port: 3306 │                    │  Port: 3307 │
│  server-id=1│                    │  server-id=2│
└─────────────┘                    └─────────────┘
```

## 环境

| 组件 | 版本 |
|------|------|
| MySQL | 8.0 |
| 复制方式 | GTID (MASTER_AUTO_POSITION) |
| binlog 格式 | ROW |
| 操作系统 | Ubuntu / Oracle Linux |

## 项目内容

- **GTID 主从搭建**：基于 `MASTER_AUTO_POSITION` 自动位点同步
- **故障场景一**：从库延迟 — 模拟网络延迟，观察 Seconds_Behind_Master 变化
- **故障场景二**：主库宕机 Failover — 从库提升为主库，验证数据完整性
- **原理文档**：`docs/setup_guide.md` — 每一步命令的"为什么"

## 快速验证

```bash
# 主库
mysql -u root -p -P3306 -e "SHOW MASTER STATUS\G"

# 从库
mysql -u root -p -P3307 -e "SHOW SLAVE STATUS\G" | grep -E "Running|Behind|Error"
```

期望输出：
```
Slave_IO_Running: Yes
Slave_SQL_Running: Yes
Seconds_Behind_Master: 0
Last_IO_Error:
Last_SQL_Error:
```

## 目录结构

```
├── scripts/
│   └── check_replication.sh    # 主从状态检查脚本
├── docs/
│   └── setup_guide.md          # 搭建步骤 + 原理解析
├── scenarios/
│   └── failover_scenario.md    # 主库宕机 Failover 全过程
└── README.md
```


## 作者

大三在读，数据库方向。备考 Oracle OCP 19c。
