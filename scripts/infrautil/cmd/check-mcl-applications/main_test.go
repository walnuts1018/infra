package main

import (
	"os"
	"os/exec"
	"path/filepath"
	"testing"
)

func TestInventoryReplacesGitGenerator(t *testing.T) {
	dir := t.TempDir()
	t.Chdir(dir)
	for _, args := range [][]string{{"init", "-q"}, {"add", "apps"}} {
		if args[0] == "add" {
			for _, name := range []string{"included", "excluded"} {
				p := filepath.Join("apps", name)
				if err := os.MkdirAll(p, 0o755); err != nil {
					t.Fatal(err)
				}
				if err := os.WriteFile(filepath.Join(p, "app.json"), []byte(`{"name":"`+name+`"}`), 0o644); err != nil {
					t.Fatal(err)
				}
			}
		}
		if output, err := exec.Command("git", args...).CombinedOutput(); err != nil {
			t.Fatalf("git %v: %v: %s", args, err, output)
		}
	}
	docs, err := documents([]byte(`
kind: ApplicationSet
metadata:
  name: apps
spec:
  generators:
  - matrix:
      generators:
      - git:
          files:
          - path: apps/*/app.json
          - path: apps/excluded/app.json
            exclude: true
      - clusters: {}
`))
	if err != nil {
		t.Fatal(err)
	}
	if err := inventory(docs); err != nil {
		t.Fatal(err)
	}
	generators := child(docs[0], "spec")["generators"].([]any)
	matrix := child(asObject(generators[0]), "matrix")["generators"].([]any)
	elements := child(asObject(matrix[0]), "list")["elements"].([]object)
	if len(elements) != 1 || text(elements[0], "name") != "included" {
		t.Fatalf("unexpected inventory: %#v", elements)
	}
	if got := child(elements[0], "path"); text(got, "path") != "apps/included" || text(got, "basename") != "included" {
		t.Fatalf("unexpected path: %#v", got)
	}
	if _, ok := asObject(matrix[1])["clusters"]; !ok {
		t.Fatal("cluster generator was changed")
	}
}
