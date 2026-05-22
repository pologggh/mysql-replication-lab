#!/bin/bash
# ============================================================
# 脚本：check_replication.sh
# 功能：检查 MySQL GTID 主从复制状态
# 用法：bash check_replication.sh
# ============================================================

MASTER_HOST="127.0.0.1"
MASTER_PORT="3306"
SLAVE_PORT="3307"
MYSQL_USER="root"
MYSQL_PASS="你的密码"

echo "=========================================="
echo " MySQL GTID 主从复制状态检查"
echo " 检查时间: $(date)"
echo "=========================================="

# 主库状态
echo ""
echo ">>> 主库 (${MASTER_PORT}) 状态："
mysql -u${MYSQL_USER} -p${MYSQL_PASS} -h${MASTER_HOST} -P${MASTER_PORT} -e "
  SELECT @@server_id AS server_id,
         @@gtid_mode AS gtid_mode,
         @@binlog_format AS binlog_format;
  SHOW MASTER STATUS\G
" 2>/dev/null

# 从库状态
echo ""
echo ">>> 从库 (${SLAVE_PORT}) 状态："
mysql -u${MYSQL_USER} -p${MYSQL_PASS} -h${MASTER_HOST} -P${SLAVE_PORT} -e "
  SELECT @@server_id AS server_id,
         @@gtid_mode AS gtid_mode,
         @@read_only AS read_only;
" 2>/dev/null

mysql -u${MYSQL_USER} -p${MYSQL_PASS} -h${MASTER_HOST} -P${SLAVE_PORT} -e "
  SHOW SLAVE STATUS\G
" 2>/dev/null | grep -E "Slave_IO_Running|Slave_SQL_Running|Seconds_Behind_Master|Last_Error|Retrieved_Gtid_Set|Executed_Gtid_Set"

echo ""
echo "=========================================="
echo " 检查完成"
echo "=========================================="
