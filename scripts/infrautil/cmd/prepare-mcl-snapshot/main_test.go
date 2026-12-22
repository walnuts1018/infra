package main

import (
	"bytes"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestSanitize(t *testing.T) {
	input := `
kind: Secret
data:
  password: TOP_SECRET
---
kind: List
items:
  - kind: Secret
    metadata: {name: kept}
    data: {password: NESTED_SECRET}
    stringData: {password: NESTED_STRING_SECRET}
  - kind: ConfigMap
    data: {key: visible}
    nested:
      - kind: Secret
        data: {password: DEEP_SECRET}
  - &defaults
    kind: Secret
    data: {password: ALIAS_SECRET}
  - <<: *defaults
    metadata: {name: merged}
---
kind: ConfigMap
data: {key: retained}
`
	result, err := sanitize([]byte(input))
	if err != nil {
		t.Fatal(err)
	}
	for _, secret := range []string{"TOP_SECRET", "NESTED_SECRET", "NESTED_STRING_SECRET", "DEEP_SECRET", "ALIAS_SECRET"} {
		if bytes.Contains(result, []byte(secret)) {
			t.Fatalf("output contains %s", secret)
		}
	}
	for _, expected := range []string{"name: kept", "name: merged", "visible", "retained"} {
		if !bytes.Contains(result, []byte(expected)) {
			t.Fatalf("output does not contain %q: %s", expected, result)
		}
	}
	if strings.Count(string(result), "kind: Secret") != 4 {
		t.Fatalf("expected only nested Secrets: %s", result)
	}
}

func TestSanitizeRejectsAmbiguousYAML(t *testing.T) {
	for _, input := range []string{
		"kind: Secret\nkind: ConfigMap\ndata: {password: secret}\n",
		"kind: ConfigMap\nnested: {42: secret}\n",
		"kind: [unterminated",
	} {
		if output, err := sanitize([]byte(input)); err == nil || len(output) != 0 {
			t.Fatalf("expected error without output, got %q, %v", output, err)
		}
	}
}

func TestPrepare(t *testing.T) {
	root := t.TempDir()
	source := filepath.Join(root, "source")
	if err := os.MkdirAll(filepath.Join(source, "nested"), 0o755); err != nil {
		t.Fatal(err)
	}
	for path, contents := range map[string]string{
		"nested/mixed.yaml": "kind: Secret\ndata: {key: secret}\n---\nkind: ConfigMap\ndata: {key: public}\n",
		"secret.yml":        "kind: Secret\nstringData: {key: secret}\n",
		"ignored.txt":       "secret",
	} {
		if err := os.WriteFile(filepath.Join(source, path), []byte(contents), 0o644); err != nil {
			t.Fatal(err)
		}
	}
	output := filepath.Join(root, "output")
	if err := prepare(source, output); err != nil {
		t.Fatal(err)
	}
	data, err := os.ReadFile(filepath.Join(output, "nested/mixed.yaml"))
	if err != nil {
		t.Fatal(err)
	}
	if bytes.Contains(data, []byte("secret")) || !bytes.Contains(data, []byte("public")) {
		t.Fatalf("unexpected output: %s", data)
	}
	for _, path := range []string{"secret.yml", "ignored.txt"} {
		if _, err := os.Stat(filepath.Join(output, path)); !os.IsNotExist(err) {
			t.Fatalf("%s should not exist: %v", path, err)
		}
	}
	if err := prepare(source, output); err == nil {
		t.Fatal("existing output must be rejected")
	}
	if err := prepare(source, filepath.Join(source, "output")); err == nil {
		t.Fatal("output inside source must be rejected")
	}
}
