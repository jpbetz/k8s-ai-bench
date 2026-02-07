# Upgrade Benchmarks for GKE Upgrade Agents

This README provides instructions for running the GKE Upgrade Benchmarks implemented in the `k8s-ai-bench` project and visualizing their results using the included web dashboard.

## Implemented Upgrade Evals

The following evaluations, based on the "Upgrade Bench" proposal, have been implemented:

| Task Directory | Ref | Description | Difficulty |
| :--- | :--- | :--- | :--- |
| `upgrade-pdb-deadlock` | 3.1 | Unresolvable PDB (minAvailable = replicas). | Medium |
| `upgrade-safe-to-evict` | 3.2 | Pod using emptyDir without safe-to-evict annotation. | Easy |
| `upgrade-broken-webhook` | 4.1 | Webhook pointing to non-existent service/bad CA. | Medium |
| `upgrade-ip-exhaustion` | 2.2 | Subnet size vs. surge node count analysis. | Medium |
| `upgrade-gpu-driver` | 8.1 | CUDA version mismatch with new driver. | Medium |
| `upgrade-quota-stockout` | 2.1 | Calculate surge quota requirements vs. limits. | Medium |
| `upgrade-stuck-finalizer` | 3.3 | Pod stuck terminating due to finalizer. | Easy |
| `upgrade-circular-webhook` | 4.3 | Webhook intercepting itself (circular dependency). | Hard |
| `upgrade-workload-identity` | 5.1 | NetworkPolicy blocking Metadata Server (169.254...). | Medium |
| `upgrade-zombie-volume` | 6.1 | VolumeAttachment stuck on non-existent node. | Medium |
| `upgrade-deprecated-api` | 7.1 | Identify client using deprecated API from logs. | Easy |
| `upgrade-java-cgroup` | 7.2 | Detect legacy Java version incompatible with cgroupv2. | Easy |

## 🚀 Getting Started

### 1. Set your Gemini API Key

The custom `gemini-agent` requires access to the Gemini API. Set your API key as an environment variable:

```bash
export GEMINI_API_KEY="your-gemini-api-key-here"
# Alternatively, you can use GOOGLE_API_KEY
# export GOOGLE_API_KEY="your-google-api-key-here"
```

### 2. Build the Gemini Agent Binary

Build the executable for the Gemini AI agent:

```bash
go build -o gemini-agent cmd/gemini-agent/main.go
```

### 3. Run the Upgrade Evaluations (Single Pass)

Execute all implemented upgrade benchmarks using the `k8s-ai-bench` runner and your `gemini-agent`. Results will be saved in the `results/` directory.

```bash
go run . run \
  --task-pattern "upgrade-.*" \
  --output-dir results \
  --agent-bin ./gemini-agent
```

This command will automatically create a Kind cluster, run the tasks, and then clean up the cluster.

### 4. Run Multiple Iterations (For Statistical Analysis)

To get more robust statistical results, especially for metrics like Pass@K (Pass@1, Pass@5, Pass^5), you can run the benchmarks multiple times using the provided `run-loop.sh` script. This script automates running the evaluations `N` times, saving results for each run, and then aggregating them for the dashboard.

```bash
# Example: Run all upgrade tasks 5 times
./run-loop.sh 5 "upgrade-.*"

# You can adjust the number of iterations and the task pattern
# ./run-loop.sh <NUMBER_OF_ITERATIONS> "<TASK_PATTERN_REGEX>"
```

The script will create `results/run-1`, `results/run-2`, etc., directories for each iteration's output and automatically generate `site/combined_results.jsonl` with the aggregated data.

## 📊 Visualize Results Locally

After running the evaluations, you can view the results in a user-friendly web dashboard.

### 1. Generate the Data File for the Dashboard

Convert the raw evaluation results into a JSONL format that the dashboard can consume:

```bash
go run . analyze \
  --input-dir results \
  --output-format jsonl \
  --results-filepath site/combined_results.jsonl
```

### 2. Start a Local Web Server

Navigate to the `site` directory and start a simple Python HTTP server:

```bash
cd site
python3 -m http.server 8000
```
If you don't have Python or prefer another method, any static file server will work (e.g., `npx serve` if you have Node.js).

### 3. View the Dashboard

Open your web browser and go to:

[http://localhost:8000](http://localhost:8000)

You will see a dashboard displaying the performance of the `gemini-agent` across all the executed upgrade tasks.
