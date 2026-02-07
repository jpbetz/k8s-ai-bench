#!/bin/bash
set -e

# Usage: ./run-loop.sh <iterations> [task-pattern]
ITERATIONS=${1:-5}
PATTERN=${2:-"upgrade-.*"}
AGENT_BIN="./gemini-agent"

echo "Starting $ITERATIONS runs for tasks matching '$PATTERN'..."

for i in $(seq 1 $ITERATIONS); do
  echo "--------------------------------------------------"
  echo "Run #$i of $ITERATIONS"
  echo "--------------------------------------------------"
  
  # output to results/run-1, results/run-2, etc.
  OUT_DIR="results/run-$i"
  
  go run . run \
    --task-pattern "$PATTERN" \
    --output-dir "$OUT_DIR" \
    --agent-bin "$AGENT_BIN" \
    --quiet
    
  # Generate the JSONL for this specific run immediately
  go run . analyze \
    --input-dir "$OUT_DIR" \
    --output-format jsonl \
    --results-filepath "$OUT_DIR/results.jsonl"
done

echo "--------------------------------------------------"
echo "All runs completed."
echo "Aggregating results for dashboard..."

# Combine all JSONL files into one for the dashboard
cat results/run-*/results.jsonl > site/combined_results.jsonl

echo "Done! Refresh http://localhost:8080 to see the aggregated stats."
