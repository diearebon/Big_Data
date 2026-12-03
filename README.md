# TPCx-AI Fraud Detection (Use Case 10) on Python and Apache Spark

This repository runs TPCx-AI Use Case 10 (Fraud Detection) at increasing scale factors (SF): a single-node Python implementation at SF-1, a standalone Apache Spark cluster at SF-3, and a larger run at SF-10. Every completed run follows the TPCx-AI order of phases: data generation, loading, training, serving, scoring, and a two-stream serving throughput test. All completed runs reach an accuracy of about 0.8166, above the 0.70 quality threshold required by the benchmark.

## System Design

TPCx-AI is organized in three layers:

* **Benchmark Control:** The Benchmark Driver manages the workflow, starts the phases, and collects metrics. The Parallel Data Generation Framework (PDGF) creates the synthetic data.
* **AI Execution:** The System Under Test (SUT) runs data loading, preprocessing, model training, model inference, and result evaluation.
* **Infrastructure:** CPU, memory, storage, networking, and the software stack (Python, Apache Spark, and machine learning libraries).

Implementations:

* **Python (SF-1, single node):** pandas loads `financial_account.csv` and `financial_transactions.csv`, merges them, builds normalized feature vectors, and trains an `XGBClassifier` in one process. The model is saved to `output/model/uc10/`.
* **Spark (SF-3, standalone cluster):** One master and three workers (2 cores and 2 GB each, 6 cores and 6 GB in total) on a single host. A Scala workload JAR is submitted with `spark-submit`. Data is split into 4 partitions, and XGBoost4J-Spark trains for 100 rounds. Data generation stays on the local file system, while every machine learning phase uses HDFS.
* **SF-10 run:** Executed inside `tpcx-ai-v2.0.0` with the same phase order. PDGF (`data_generation.py`, `includeLabels` flag) builds separate training, serving, and scoring datasets. The pipeline joins the account and transaction tables and turns transaction limits, amounts, and timestamps into features.
* **Quality check:** Predictions are compared with ground-truth labels using `sklearn.metrics.accuracy_score()`.

Software versions:

| Component | Version used | Spec minimum |
|---|---|---|
| Apache Spark | 3.5.3 (Scala 2.12) | 2.4 |
| XGBoost4J | 1.5.0 | 1.0.0 |
| Scallop | 4.1.0 | 3.1.3 |
| Java (PDGF and Spark) | 8 (Amazon Corretto, x86_64) | 8 |
| Python | 3.9 | n/a |
| scikit-learn | 1.2.2 | n/a |

## Getting Started

Requirements:

* macOS (the scripts use the Amazon Corretto macOS layout and Rosetta for x86_64 binaries on Apple Silicon)
* Python 3.9 with pandas, scikit-learn, and xgboost
* `curl` and `python3` available in the shell
* The TPCx-AI kit with `lib/jdk/amazon-corretto-8.jdk` and `lib/spark-3.5.3.tgz` inside the repository
* Enough RAM for the chosen scale factor (see the limits above)

Clone the repository:

```
git clone https://github.com/diearebon/Big_Data.git
cd Big_Data
```

## Execution

### Python (single node, SF-1)

1. Load the environment

```
cd Big_Data
source setenv.sh
```

2. Run the full benchmark for Use Case 10 with two serving streams

```
./bin/tpcxai.sh \
  --phase CLEAN DATA_GENERATION LOADING TRAINING SERVING SERVING_THROUGHPUT SCORING \
  -uc 10 \
  --streams 2 \
  -sf 1 \
  -c driver/config/default.yaml   
```

3. Check the output

The pipeline prints the stage timings, the serving throughput table, and the quality check. Predictions are written to `predictions.csv` and the model is stored in `output/model/uc10/`.

### Spark (standalone cluster)

1. Run the setup and benchmark script

```
cd Big_Data
./setup_spark_cluster.sh   # Replace with the real script name
```

The script performs these steps:

1. Creates the symlink `/tmp/tpcxai` that points to the repository, which avoids spaces in the path.
2. Restores Java 8 (Amazon Corretto, x86_64) from `lib/jdk` into `/tmp`.
3. Extracts Spark 3.5.3 from `lib/spark-3.5.3.tgz` into `/tmp`.
4. Stops any running Spark processes, starts the master at `spark://127.0.0.1:7077`, and starts 10 workers (1 core and 650 MB each, web UI at `http://127.0.0.1:8080`). It waits until all workers are `ALIVE`.
5. Runs the benchmark (about 20 minutes):

```
cd /tmp/tpcxai
source setenv.sh
./bin/tpcxai.sh \
  --phase CLEAN DATA_GENERATION LOADING TRAINING SERVING SERVING_THROUGHPUT SCORING \
  -uc 10 \
  --streams 2 \
  -sf 1 \
  -c /tmp/tpcxai/driver/config/default-spark-local.yaml
```

2. Inspect the cluster

Open `http://127.0.0.1:8080` to see the master and the workers. Worker logs are in `/tmp/spark-worker*.log`, and the master log is in `$SPARK_HOME/logs/master.log`.

3. Collect the predictions

Spark writes 4 part-files for serving. Merge them into one `predictions.csv`, then compute the accuracy with scikit-learn.

### Larger scale factors (SF-10 and above)

Change the scale factor with `-sf` on the command line, or set `TPCxAI_SCALE_FACTOR` in `setenv.sh`:

```
./bin/tpcxai.sh \
  --phase CLEAN DATA_GENERATION LOADING TRAINING SERVING SERVING_THROUGHPUT SCORING \
  -uc 10 \
  --streams 2 \
  -sf 10
```


## Authors

Team 1: Athira Hadriana Binti Azman, Hannah Safiah Binti Saharani, Diego Arechiga Bonilla, Kaitlyn Bresnan, Pamela Beatriz Mendez Lopez, and Valentina Castilla Melgoza.

## License

TPCx-AI components are distributed by the Transaction Processing Performance Council under its End-User License Agreement (EULA). See `EULA.txt` in the kit.

## References

* Brücke, C., Härtling, P., Escobar Palacios, R. D., Patel, H., and Rabl, T. (2023). TPCx-AI: An Industry Standard Benchmark for Artificial Intelligence and Machine Learning Systems. *Proceedings of the VLDB Endowment*, 16(12), 3649-3661. https://doi.org/10.14778/3611540.3611554
* Transaction Processing Performance Council (2024). TPC Express AI (TPCx-AI) Standard Specification, Revision 2.0.0.
* Transaction Processing Performance Council (2026). TPCx-AI Homepage. https://www.tpc.org/tpcx-ai/default5.asp
* Apache Spark documentation: Tuning. https://spark.apache.org/docs/latest/tuning.html
* XGBoost documentation: Parameters. https://xgboost.readthedocs.io/en/stable/parameter.html
