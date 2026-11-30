#!/bin/bash
set -e

BENCH_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== TPCx-AI UC10 — Spark 3-Node Setup ==="

# --- 1. Symlink (avoids spaces in path) ---
if [ ! -L /tmp/tpcxai ]; then
  ln -s "$BENCH_DIR" /tmp/tpcxai
  echo "[1/4] Symlink created"
else
  echo "[1/4] Symlink OK"
fi

# --- 2. Java 8 x86_64 (Corretto) ---
if [ ! -f /tmp/amazon-corretto-8.jdk/Contents/Home/bin/java ]; then
  echo "[2/4] Restoring Java 8 x86_64..."
  cp -r "$BENCH_DIR/lib/jdk/amazon-corretto-8.jdk" /tmp/
else
  echo "[2/4] Java 8 OK"
fi
export JAVA_HOME=/tmp/amazon-corretto-8.jdk/Contents/Home
export PATH="$JAVA_HOME/bin:$PATH"

# --- 3. Spark 3.5.3 ---
if [ ! -f /tmp/spark-3.5.3-bin-hadoop3/bin/spark-submit ]; then
  echo "[3/4] Extracting Spark 3.5.3..."
  tar -xzf "$BENCH_DIR/lib/spark-3.5.3.tgz" -C /tmp/
else
  echo "[3/4] Spark OK"
fi
export SPARK_HOME=/tmp/spark-3.5.3-bin-hadoop3
export PATH="$SPARK_HOME/bin:$PATH"
export SPARK_LOCAL_IP=127.0.0.1

# --- 4. Start cluster (Master + 3 Workers) ---
echo "[4/4] Starting Spark cluster..."

# Stop anything already running
pkill -f "spark.deploy.master.Master" 2>/dev/null; sleep 1
pkill -f "spark.deploy.worker.Worker" 2>/dev/null; sleep 1

# Write spark-env.sh
mkdir -p "$SPARK_HOME/conf"
cat > "$SPARK_HOME/conf/spark-env.sh" << EOF
export JAVA_HOME=/tmp/amazon-corretto-8.jdk/Contents/Home
export SPARK_LOCAL_IP=127.0.0.1
export SPARK_MASTER_HOST=127.0.0.1
export SPARK_MASTER_PORT=7077
export SPARK_MASTER_WEBUI_PORT=8080
EOF

"$SPARK_HOME/sbin/start-master.sh" > /dev/null 2>&1
sleep 2

mkdir -p /tmp/spark-worker1 /tmp/spark-worker2 /tmp/spark-worker3

SPARK_WORKER_WEBUI_PORT=8081 "$SPARK_HOME/bin/spark-class" org.apache.spark.deploy.worker.Worker \
  --cores 2 --memory 2g --work-dir /tmp/spark-worker1 \
  spark://127.0.0.1:7077 > /tmp/spark-worker1.log 2>&1 &

SPARK_WORKER_WEBUI_PORT=8082 "$SPARK_HOME/bin/spark-class" org.apache.spark.deploy.worker.Worker \
  --cores 2 --memory 2g --work-dir /tmp/spark-worker2 \
  spark://127.0.0.1:7077 > /tmp/spark-worker2.log 2>&1 &

SPARK_WORKER_WEBUI_PORT=8083 "$SPARK_HOME/bin/spark-class" org.apache.spark.deploy.worker.Worker \
  --cores 2 --memory 2g --work-dir /tmp/spark-worker3 \
  spark://127.0.0.1:7077 > /tmp/spark-worker3.log 2>&1 &

# Wait for all 3 workers
echo -n "    Waiting for 3 nodes"
for i in $(seq 1 30); do
  sleep 2
  ALIVE=$(curl -s http://127.0.0.1:8080/json/ 2>/dev/null | python3 -c \
    "import json,sys; d=json.load(sys.stdin); print(len([w for w in d['workers'] if w['state']=='ALIVE']))" 2>/dev/null || echo 0)
  echo -n " ."
  if [ "$ALIVE" -ge 3 ]; then
    echo ""
    echo "    Cluster ready: 3 nodes ALIVE (spark://127.0.0.1:7077)"
    break
  fi
done

if [ "$ALIVE" -lt 3 ]; then
  echo ""
  echo "ERROR: Only $ALIVE/3 workers started. Check /tmp/spark-worker*.log"
  exit 1
fi

echo ""
echo "=== Running UC10 benchmark (~8 min) ==="
echo ""

cd /tmp/tpcxai
source setenv.sh

./bin/tpcxai.sh \
  --phase TRAINING SERVING SERVING SERVING_THROUGHPUT SCORING \
  -uc 10 \
  --streams 2 \
  -sf 1 \
  -c /tmp/tpcxai/driver/config/default-spark-local.yaml
