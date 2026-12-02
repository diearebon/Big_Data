# Big Data — Financial Fraud Detection with TPCx-AI (UC10)

## Project Overview

This academic project explores a **Big Data and Machine Learning pipeline** designed to identify potentially fraudulent financial transactions using **Use Case 10 (UC10: Fraud Detection)** from the **TPCx-AI** benchmark.

The project uses synthetic data defined by the **PDGF (Parallel Data Generation Framework)** data generator. Screenshots from a team member's local execution show that the UC10 model passed the accuracy verification, although **the overall AIUCpm@1.0 benchmark metric was not obtained**.

> **Scope of this document:** Data definitions are based on the project's XML configuration files, and numerical results were transcribed from terminal screenshots shared by the team. The repository's specific scripts, dependencies, and exact execution commands still need to be verified.

## Objective

To process synthetic financial account and transaction data, apply a predictive analytics workflow, and evaluate a model's ability to distinguish legitimate from fraudulent transactions.

## Input Data

The data generator configuration defines two main tables:

### `financial_account`

| Column | Description |
| --- | --- |
| `fa_customer_sk` | Account/customer identifier used to link records. |
| `transaction_limit` | Transaction limit associated with the account. |

### `financial_transactions`

| Column | Description |
| --- | --- |
| `amount` | Transaction amount. |
| `IBAN` | Bank account identifier. |
| `senderID` | Sender identifier. |
| `receiverID` | Receiver identifier. |
| `transactionID` | Unique transaction identifier. |
| `isFraud` | Target label used to distinguish legitimate and fraudulent transactions. |
| `time` | Transaction time information. |

The tables can be joined using `financial_transactions.senderID = financial_account.fa_customer_sk`. In the output XML, `isFraud` is included in the training data; in other generation modes, labels may be exported separately.

## Pipeline Workflow

```text
XML configuration files
          |
          v
 PDGF: synthetic data generation
          |
          v
 financial_account + financial_transactions
          |
          v
 Load and join tables by identifier
          |
          v
 Data cleaning and feature preparation
          |
          v
 Classification model training
          |
          v
 Transaction serving / inference
          |
          v
 Accuracy scoring and verification
          |
          v
 Parallel-stream performance testing
```

This workflow represents the **TPCx-AI UC10 reference approach**. The TPCx-AI specification describes operations such as data cleaning, calculating relative amounts, normalizing time values, and using logistic regression. The repository's actual implementation must be checked before claiming that all these steps were executed exactly as described.

## Observed Results

The following values were transcribed from the terminal screenshots provided by the team:

| Metric / Phase | Observed Value | Interpretation |
| --- | ---: | --- |
| Use case | `10` | Financial fraud detection. |
| Accuracy | `0.8166308869853163` | **81.66%** correct predictions in the displayed evaluation. |
| Minimum threshold | `0.70` | **70%** accuracy required. |
| Verification | `OK` | **81.66% ≥ 70%**: the quality criterion was met. |
| `DATAGEN` | `240.672` | Reported data generation time. |
| `TLOAD` | `2.82` | Reported data loading time. |
| `TLD` | `2.82` | Benchmark loading-time component. |
| `serving_throughput_stream_1` | `690.771` | Reported duration of the first stream. |
| `serving_throughput_stream_2` | `372.760` | Reported duration of the second stream. |
| `TTT` | `34.539` | Normalized component of the throughput test. |
| `AIUCpm@1.0` | **Not computed** | The program reported that some required phases or values were missing. |

Benchmark test timings are expressed in seconds. Stream values should be interpreted as recorded durations, **not as transactions per second**.

### Model Verification

The terminal output shows:

```text
Metric (accuracy_score): 0.8166308869853163
running Phase.VERIFICATION for uc 10
checking threshold: 0.8166308869853163 >= 0.7 OK
```

Therefore, **UC10 passed its model quality verification**. The achieved accuracy exceeded the minimum threshold by approximately **11.66 percentage points**. However, accuracy alone does not show how many fraudulent cases the model correctly detected. Other metrics, such as *precision*, *recall*, F1-score, and a confusion matrix, would be needed to assess that aspect.

### Serving and Performance Testing

The logs show inference executed using two streams: `serving_throughput_stream_1` and `serving_throughput_stream_2`.

The partial results table also shows a value of `476.051` under `Phase.SERVING_1`, but **the complete column heading is not visible in the screenshot**, so no specific interpretation is assigned to that value here.

### Overall Benchmark Metric Limitation

The execution ended with the following message:

```text
Unable to compute AIUCpm@1.0. One or more required phases or values
couldn't be executed or computed for this benchmark run.
```

This **does not contradict** UC10's successful accuracy verification. It means that the benchmark's composite performance metric could not be calculated. To identify the precise cause, the complete logs and the phases actually executed must be reviewed. **This run should not be reported as a complete or official TPCx-AI benchmark result.**

## Identified Tools and Files

- **TPCx-AI:** Benchmark framework for AI pipelines.
- **PDGF:** Synthetic data generation framework.
- **`tpcxai-schema.xml`:** Rules, relationships, and parameters for data generation.
- **`tpcxai-generation.xml`:** Output configuration, including CSV file formats.
- **`financial_account` and `financial_transactions`:** Data sources used by UC10.
- **Local terminal:** Screenshots show a directory named `tpcx-ai-v2.0.0`; the exact dependency versions should be recorded from the machine used for the execution.

## Reproducing the Experiment — To Be Completed

To make the experiment reproducible, the team should document:

1. The operating system, Python/Java versions, and dependencies actually installed.
2. The exact command used to generate data with PDGF and the scale factor used (the final screenshot mentions `@1.0`).
3. The name and path of the script used to run UC10.
4. Training parameters, the model actually used, and the random seed.
5. Paths to logs and result files.
6. Instructions for rerunning verification and throughput testing.

**No execution commands have been invented:** this section should be completed after inspecting the repository's actual scripts and configuration.

## Conclusion

The available evidence indicates that the **UC10 model quality evaluation was successful**, achieving **81.66% accuracy**, above the **70%** minimum threshold. Data generation, loading, and concurrent inference execution times were also recorded.

The main limitation is that **`AIUCpm@1.0` was not obtained**. As a result, the experiment supports reporting partial use-case results, but not the overall benchmark performance. The next documentation step is to include the exact commands, files, and logs needed to ensure reproducibility.

## References

- Transaction Processing Performance Council (TPC), **TPCx-AI Benchmark**: https://www.tpc.org/tpcx-ai/default5.asp
- TPC, **TPCx-AI Standard Specification**, sections on *Use Case 10 – Fraud Detection* and performance metrics: https://www.tpc.org/TPC_Documents_Current_Versions/pdf/TPCX-AI_v1.0.3.1.pdf
- XML configuration files and terminal logs provided by the team.
