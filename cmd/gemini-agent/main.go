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

	"google.golang.org/genai"
)

var (
	kubeconfig      string
	modelID 		string
	llmProvider 		string
	enableShim 		bool
	quiet 			bool
	tracePath 		string
	skipPermissions 	bool
	showToolOutput 	bool
)

func main() {
	// flags match what k8s-ai-bench passes
	flag.StringVar(&kubeconfig, "kubeconfig", "", "Path to kubeconfig")
	flag.StringVar(&modelID, "model", "gemini-1.5-pro", "Model ID")
	flag.StringVar(&llmProvider, "llm-provider", "gemini", "LLM Provider")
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

	apiKey := os.Getenv("GEMINI_API_KEY")
	if apiKey == "" {
		// Fallback to GOOGLE_API_KEY
		apiKey = os.Getenv("GOOGLE_API_KEY")
	}
	if apiKey == "" {
		log.Fatal("GEMINI_API_KEY or GOOGLE_API_KEY environment variable is required")
	}

	ctx := context.Background()
	client, err := genai.NewClient(ctx, &genai.ClientConfig{
		APIKey: 	 apiKey,
		Backend: 	 genai.BackendGeminiAPI,
	})
	if err != nil {
		log.Fatalf("Failed to create Gemini client: %v", err)
	}

	// System prompt
	systemPrompt := "You are a Kubernetes expert and an autonomous agent.\n" +
		"You are given a task to perform on a Kubernetes cluster.\n" +
		"You have access to 'kubectl'.\n" +
		"To execute a command, output it in a markdown code block with the language 'bash', 'sh', or 'shell'.\n" +
		"Example:\n" +
		"reasoning...\n" +
		"```bash\n" +
		"kubectl get pods -A\n" +
		"```\n" +
		"Multiple commands in one block are allowed.\n" +
		"After the command is executed, you will receive the output.\n" +
		"Continue until the task is resolved.\n" +
		"When you are done, output \"Task Complete\".\n" +
		"IMPORTANT: Always start by exploring the cluster (e.g., get pods, describe failing resources) before trying to fix things.\n"

	history := []*genai.Content{
		{
			Role: "user",
			Parts: []*genai.Part{
				{Text: systemPrompt + "\n\nTask: " + initialPrompt},
			},
		},
	}

	maxTurns := 10
	for i := 0; i < maxTurns; i++ {
		// Call Gemini
		resp, err := client.Models.GenerateContent(ctx, modelID, history, nil)
		if err != nil {
			log.Fatalf("Error generating content: %v", err)
		}

		if len(resp.Candidates) == 0 {
			log.Println("No candidates returned")
			break
		}

		content := resp.Candidates[0].Content
		if content == nil || len(content.Parts) == 0 {
			log.Println("Empty response content")
			break
		}
		part := content.Parts[0]
		responseText := part.Text
		fmt.Println(responseText)

		// Update history with assistant response
		history = append(history, &genai.Content{
			Role: "model",
			Parts: []*genai.Part{
				{Text: responseText},
			},
		})

		if strings.Contains(responseText, "Task Complete") {
			break
		}

		// Extract commands
		commands := extractCommands(responseText)
		if len(commands) == 0 {
			// No commands, maybe asking for more info or done?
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
		history = append(history, &genai.Content{
			Role: "user",
			Parts: []*genai.Part{
				{Text: outputs.String()},
			},
		})
	}
}

func extractCommands(text string) []string {
	var commands []string
	// Regex for ```bash ... ```
	re := regexp.MustCompile("(?s)```(?:bash|sh|shell)\\n(.*?)\\n```")
	matches := re.FindAllStringSubmatch(text, -1)
	for _, match := range matches {
		if len(match) > 1 {
			// Split by newlines in case of multiple commands in one block
			lines := strings.Split(match[1], "\n")
			for _, line := range lines {
				trimmed := strings.TrimSpace(line)
				if trimmed != "" && !strings.HasPrefix(trimmed, "#") {
					commands = append(commands, trimmed)
				}
			}
		}
	}
	return commands
}
