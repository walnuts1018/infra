package main

import (
	"bytes"
	"errors"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"strings"

	"gopkg.in/yaml.v3"
)

func main() {
	if len(os.Args) != 3 {
		fmt.Fprintln(os.Stderr, "usage: prepare-mcl-snapshot SOURCE OUTPUT")
		os.Exit(1)
	}
	if err := prepare(os.Args[1], os.Args[2]); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

func prepare(source, output string) error {
	sourcePath, err := filepath.EvalSymlinks(source)
	if err != nil {
		return fmt.Errorf("resolve source directory: %w", err)
	}
	sourcePath, err = filepath.Abs(sourcePath)
	if err != nil {
		return err
	}
	parent, err := filepath.EvalSymlinks(filepath.Dir(output))
	if err != nil {
		return fmt.Errorf("resolve output parent: %w", err)
	}
	outputPath, err := filepath.Abs(filepath.Join(parent, filepath.Base(output)))
	if err != nil {
		return err
	}
	relative, err := filepath.Rel(sourcePath, outputPath)
	if err != nil {
		return err
	}
	if relative == "." || (relative != ".." && !strings.HasPrefix(relative, ".."+string(filepath.Separator))) {
		return errors.New("output must be outside the source directory")
	}
	if err := os.Mkdir(output, 0o755); err != nil {
		return fmt.Errorf("create output directory: %w", err)
	}
	count := 0
	err = filepath.WalkDir(source, func(path string, entry fs.DirEntry, walkErr error) error {
		if walkErr != nil {
			return walkErr
		}
		if entry.Type()&os.ModeSymlink != 0 {
			return errors.New("source contains a symlink")
		}
		if entry.IsDir() {
			return nil
		}
		if !entry.Type().IsRegular() {
			return errors.New("source contains a non-regular file")
		}
		ext := filepath.Ext(path)
		if ext != ".yaml" && ext != ".yml" {
			return nil
		}
		input, err := os.ReadFile(path)
		if err != nil {
			return fmt.Errorf("read source: %w", err)
		}
		result, err := sanitize(input)
		if err != nil {
			return fmt.Errorf("invalid YAML in %q", path)
		}
		if len(result) == 0 {
			return nil
		}
		relative, err := filepath.Rel(source, path)
		if err != nil {
			return err
		}
		destination := filepath.Join(output, relative)
		if err := os.MkdirAll(filepath.Dir(destination), 0o755); err != nil {
			return err
		}
		if err := os.WriteFile(destination, result, 0o644); err != nil {
			return err
		}
		count++
		return nil
	})
	if err != nil {
		return fmt.Errorf("prepare snapshot: %w", err)
	}
	if count == 0 {
		return errors.New("no YAML files to publish")
	}
	fmt.Printf("Prepared %d YAML files for publication\n", count)
	return nil
}

func sanitize(input []byte) ([]byte, error) {
	decoder := yaml.NewDecoder(bytes.NewReader(input))
	var output bytes.Buffer
	encoder := yaml.NewEncoder(&output)
	encoder.SetIndent(2)
	written := false
	for {
		var document any
		if err := decoder.Decode(&document); err != nil {
			if errors.Is(err, io.EOF) {
				break
			}
			return nil, err
		}
		if document == nil {
			continue
		}
		if root, ok := document.(map[string]any); ok && isSecret(root) {
			continue
		}
		if err := redact(document); err != nil {
			return nil, err
		}
		if err := encoder.Encode(document); err != nil {
			return nil, err
		}
		written = true
	}
	if written {
		if err := encoder.Close(); err != nil {
			return nil, err
		}
	}
	return output.Bytes(), nil
}

func redact(value any) error {
	switch node := value.(type) {
	case map[string]any:
		if isSecret(node) {
			delete(node, "data")
			delete(node, "stringData")
		}
		for _, child := range node {
			if err := redact(child); err != nil {
				return err
			}
		}
	case []any:
		for _, child := range node {
			if err := redact(child); err != nil {
				return err
			}
		}
	case map[any]any:
		return errors.New("non-string YAML map key")
	}
	return nil
}

func isSecret(node map[string]any) bool {
	kind, ok := node["kind"].(string)
	return ok && kind == "Secret"
}
