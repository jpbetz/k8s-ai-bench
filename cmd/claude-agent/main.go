package main

import (
	"bufio"
	"context"
	"flag"
	"fmt"
	"io"
	"log"
	"os"
	"os/exec"
	"regexp"
	"strings"

	"github.com/anthropics/anthropic-sdk-go"
	"github.com/anthropics/anthropic-sdk-go/option"
)

var (
	kubeconfig      string
	modelID         string
	llmProvider     string
	enableShim      bool
	quiet           bool
	tracePath       string
	skipPermissions bool
	showToolOutput  bool
)

func main() {
	// flags match what k8s-ai-bench passes
	flag.StringVar(&kubeconfig, "kubeconfig", "", "Path to kubeconfig")
	flag.StringVar(&modelID, "model", "claude-3-5-sonnet-20240620", "Model ID") // Default to a recent Claude model
	flag.StringVar(&llmProvider, "llm-provider", "claude", "LLM Provider")
	flag.BoolVar(&enableShim, "enable-tool-use-shim", false, "Enable tool use shim")
	flag.BoolVar(&quiet, "quiet", true, "Quiet mode")
	flag.StringVar(&tracePath, "trace-path", "", "Trace path")
	flag.BoolVar(&skipPermissions, "skip-permissions", false, "Skip permissions")
	flag.BoolVar(&showToolOutput, "show-tool-output", false, "Show tool output")
	flag.Parse()

	// Read prompt from stdin
	reader := bufio.NewReader(os.Stdin)
	promptBytes, err := io.ReadAll(reader)
	if err != nil {
		log.Fatalf("Failed to read prompt from stdin: %v", err)
	}
	initialPrompt := string(promptBytes)

	apiKey := os.Getenv("CLAUDE_API_KEY")
	if apiKey == "" {
		log.Fatal("CLAUDE_API_KEY environment variable is required")
	}

	ctx := context.Background()
	client := anthropic.NewClient(option.WithAPIKey(apiKey))

	// System prompt tailored for Claude
	systemPrompt := `You are a Kubernetes expert and an autonomous agent. 
	You are given a task to perform on a Kubernetes cluster.
	You have access to 'kubectl'.

	To execute a command, output it in a markdown code block with the language 'bash', 'sh', or 'shell'.
	Example:
	reasoning...
` + "```bash" + `
kubectl get pods -A
` + "```" + `
Multiple commands in one block are allowed.
After the command is executed, you will receive the output.
Continue until the task is resolved.
When you are done, output "Task Complete".
IMPORTANT: Always start by exploring the cluster (e.g., get pods, describe failing resources) before trying to fix things.
`
	// Claude uses a specific message format
	history := []anthropic.MessageParam{
		anthropic.NewUserMessage(anthropic.NewTextBlock(systemPrompt + "\n\nTask: " + initialPrompt)),
	}

	maxTurns := 10
	for i := 0; i < maxTurns; i++ {
		// Call Claude API
		resp, err := client.Messages.New(ctx, anthropic.MessageNewParams{
			Model:    anthropic.Model(modelID), // Cast modelID to anthropic.Model
			Messages: history,
			MaxTokens: 1024, // Set a reasonable max tokens
		})
		if err != nil {
			log.Fatalf("Error generating content from Claude: %v", err)
		}

		if len(resp.Content) == 0 {
			log.Println("No content returned from Claude")
			break
		}

		var responseText string
		for _, contentBlock := range resp.Content {
			if contentBlock.Type == anthropic.ContentTypeText { // Use anthropic.ContentTypeText
				responseText += contentBlock.Text
			}
		}
		fmt.Println(responseText)

		// Update history with assistant response
		history = append(history, anthropic.NewAssistantMessage(anthropic.NewTextBlock(responseText)))

		if strings.Contains(responseText, "Task Complete") {
			break
		}

		// Extract commands
		commands := extractCommands(responseText)
		if len(commands) == 0 {
			break
		}

		// Execute commands
		var outputs strings.Builder
		for _, cmdStr := range commands {
			fmt.Printf("Running: %s\n", cmdStr) // Signal to harness

			// Execute
			cmd := exec.Command("bash", "-c", cmdStr)
			if kubeconfig != "" {
				cmd.Env = append(os.Environ(), "KUBECONFIG="+kubeconfig)
			}
			out, err := cmd.CombinedOutput()
			outputStr := string(out)
			if err != nil {
				outputStr += fmt.Sprintf("\nError: %v", err)
			}
			outputs.WriteString(fmt.Sprintf("Command: %s\nOutput:\n%s\n---\n", cmdStr, outputStr))
		}

		// Update history with tool output
		history = append(history, anthropic.NewUserMessage(anthropic.NewTextBlock(outputs.String())))
	}
}

func extractCommands(text string) []string {
	var commands []string
	// Regex for ```bash ... ```
	re := regexp.MustCompile("(?s)```(?:bash|sh|shell)\n(.*?)\n```")
	matches := re.FindAllStringSubmatch(text, -1)
	for _, match := range matches {
		if len(match) > 1 {
			// Split by newlines in case of multiple commands in one block
			lines := strings.Split(match[1], "\n")
			for _, line := range lines {
				currentLine := strings.TrimSpace(line)
				if currentLine != "" && !strings.HasPrefix(currentLine, "#") {
					commands = append(commands, currentLine)
				}
			}
		}
	}
	return commands
}