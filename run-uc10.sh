#!/bin/bash
set -e

BENCH_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== TPCx-AI UC10 — Spark 10-Node Setup ==="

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
export SPARK_SCALA_VERSION=2.12

# --- 4. Start cluster (Master + 10 Workers) ---
echo "[4/4] Starting Spark cluster..."

JAVA=/tmp/amazon-corretto-8.jdk/Contents/Home/bin/java
SPARK_CP="$SPARK_HOME/conf/:$SPARK_HOME/jars/*"

# Stop anything already running
pkill -f "spark.deploy.master.Master" 2>/dev/null; sleep 1
pkill -f "spark.deploy.worker.Worker" 2>/dev/null; sleep 1

mkdir -p "$SPARK_HOME/logs"

# Start Master
$JAVA -cp "$SPARK_CP" -Xmx1g org.apache.spark.deploy.master.Master \
  --host 127.0.0.1 --port 7077 --webui-port 8080 \
  > "$SPARK_HOME/logs/master.log" 2>&1 &
sleep 3

# Start 10 Workers
for i in $(seq 1 10); do
  mkdir -p /tmp/spark-worker$i
  SPARK_HOME=$SPARK_HOME SPARK_SCALA_VERSION=2.12 SPARK_LOCAL_IP=127.0.0.1 \
  $JAVA -cp "$SPARK_CP" -Xmx300m \
    org.apache.spark.deploy.worker.Worker \
    --cores 1 --memory 650m \
    --work-dir /tmp/spark-worker$i \
    spark://127.0.0.1:7077 \
    > /tmp/spark-worker$i.log 2>&1 &
done

# Wait for all 10 workers
echo -n "    Waiting for 10 nodes"
for i in $(seq 1 30); do
  sleep 2
  ALIVE=$(curl -s http://127.0.0.1:8080/json/ 2>/dev/null | python3 -c \
    "import json,sys; d=json.load(sys.stdin); print(len([w for w in d['workers'] if w['state']=='ALIVE']))" 2>/dev/null || echo 0)
  echo -n " ."
  if [ "$ALIVE" -ge 10 ]; then
    echo ""
    echo "    Cluster ready: 10 nodes ALIVE (spark://127.0.0.1:7077)"
    break
  fi
done

if [ "$ALIVE" -lt 10 ]; then
  echo ""
  echo "WARNING: Only $ALIVE/10 workers started. Check /tmp/spark-worker*.log"
fi

echo ""
echo "=== Running UC10 benchmark (~20 min) ==="
echo ""

cd /tmp/tpcxai
source setenv.sh
export SPARK_SCALA_VERSION=2.12
export SPARK_LOCAL_IP=127.0.0.1

./bin/tpcxai.sh \
  --phase CLEAN DATA_GENERATION LOADING TRAINING SERVING SERVING_THROUGHPUT SCORING \
  -uc 10 \
  --streams 2 \
  -sf 1 \
  -c /tmp/tpcxai/driver/config/default-spark-local.yaml
