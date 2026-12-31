package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path"
	"path/filepath"
	"strings"

	"gopkg.in/yaml.v3"
)

type object map[string]any

type application struct {
	Kind     string `json:"kind"`
	Metadata struct {
		Name string `json:"name"`
	} `json:"metadata"`
	Spec struct {
		Source struct {
			Path           string          `json:"path"`
			TargetRevision string          `json:"targetRevision"`
			Helm           json.RawMessage `json:"helm"`
			Plugin         struct {
				Name       string          `json:"name"`
				Parameters json.RawMessage `json:"parameters"`
			} `json:"plugin"`
		} `json:"source"`
		Destination struct {
			Namespace string `json:"namespace"`
		} `json:"destination"`
	} `json:"spec"`
}

func run(input []byte, name string, args ...string) ([]byte, error) {
	cmd := exec.Command(name, args...)
	cmd.Stdin = bytes.NewReader(input)
	cmd.Stderr = os.Stderr
	out, err := cmd.Output()
	if err != nil {
		if name != "kubectl" {
			return nil, fmt.Errorf("%s: %w", name, err)
		}
		return nil, fmt.Errorf("%s: %w", cmd, err)
	}
	return out, nil
}

func documents(data []byte) ([]object, error) {
	decoder := yaml.NewDecoder(bytes.NewReader(data))
	var result []object
	for {
		var doc object
		if err := decoder.Decode(&doc); err == io.EOF {
			return result, nil
		} else if err != nil {
			return nil, err
		}
		if len(doc) > 0 {
			result = append(result, doc)
		}
	}
}

func readDocuments(name string) ([]object, error) {
	data, err := os.ReadFile(name)
	if err != nil {
		return nil, err
	}
	return documents(data)
}

func child(m object, key string) object {
	return asObject(m[key])
}

func asObject(value any) object {
	switch v := value.(type) {
	case object:
		return v
	case map[string]any:
		return v
	default:
		return nil
	}
}

func text(m object, key string) string {
	v, _ := m[key].(string)
	return v
}

func selected(docs []object, predicate func(object) bool) []object {
	var result []object
	for _, doc := range docs {
		if predicate(doc) {
			result = append(result, doc)
		}
	}
	return result
}

func apply(docs []object, args ...string) error {
	data, err := json.Marshal(object{"apiVersion": "v1", "kind": "List", "items": docs})
	if err != nil {
		return err
	}
	_, err = run(data, "kubectl", args...)
	return err
}

func generate(app application) ([]byte, error) {
	src := app.Spec.Source
	if src.Plugin.Name != "mcl" || (len(src.Helm) > 0 && string(src.Helm) != "null") || src.TargetRevision != "main" || src.Path == "" {
		return nil, fmt.Errorf("invalid CMP source for %s", app.Metadata.Name)
	}
	root, err := os.Getwd()
	if err != nil {
		return nil, err
	}
	return run(nil, "docker", "run", "--rm", "--network", "none", "--read-only", "--cap-drop", "ALL", "--tmpfs", "/tmp",
		"--user", fmt.Sprintf("%d:%d", os.Getuid(), os.Getgid()), "-v", root+"/k8s:/repo/k8s:ro", "-w", "/repo/"+src.Path,
		"-e", "MCL_CACHE_DIRECTORY=/repo/k8s/.mcl/cache", "-e", "GOMAXPROCS=2",
		"-e", "ARGOCD_APP_SOURCE_PATH="+src.Path, "-e", "ARGOCD_APP_NAME="+app.Metadata.Name,
		"-e", "ARGOCD_APP_NAMESPACE="+app.Spec.Destination.Namespace, "-e", "ARGOCD_APP_PARAMETERS="+string(src.Plugin.Parameters),
		"--entrypoint", "/usr/local/bin/mcl-argocd", os.Getenv("MCL_IMAGE"), "generate")
}

func decodeApplication(doc object) (application, error) {
	var app application
	data, err := json.Marshal(doc)
	if err == nil {
		err = json.Unmarshal(data, &app)
	}
	return app, err
}

func inventory(appsets []object) error {
	var patterns []string
	for _, appset := range appsets {
		if text(child(appset, "metadata"), "name") != "apps" {
			continue
		}
		generators, _ := child(appset, "spec")["generators"].([]any)
		for _, generator := range generators {
			g := asObject(generator)
			matrix, _ := child(g, "matrix")["generators"].([]any)
			for _, item := range matrix {
				entry := asObject(item)
				files, _ := child(entry, "git")["files"].([]any)
				for _, file := range files {
					f := asObject(file)
					prefix := ":(glob)"
					if exclude, _ := f["exclude"].(bool); exclude {
						prefix = ":(glob,exclude)"
					}
					patterns = append(patterns, prefix+text(f, "path"))
				}
			}
		}
	}
	elements := []object{}
	if len(patterns) > 0 {
		out, err := run(nil, "git", append([]string{"ls-files", "-z", "--"}, patterns...)...)
		if err != nil {
			return err
		}
		if len(out) == 0 {
			return fmt.Errorf("ApplicationSet inventory matched no files")
		}
		files := strings.Split(strings.TrimSuffix(string(out), "\x00"), "\x00")
		for _, name := range files {
			data, err := os.ReadFile(name)
			if err != nil {
				return err
			}
			var item object
			if err := json.Unmarshal(data, &item); err != nil {
				return err
			}
			dir := path.Dir(name)
			item["path"] = object{"path": dir, "basename": path.Base(dir)}
			elements = append(elements, item)
		}
	}
	for _, appset := range appsets {
		generators, _ := child(appset, "spec")["generators"].([]any)
		for _, generator := range generators {
			g := asObject(generator)
			matrix, _ := child(g, "matrix")["generators"].([]any)
			for i, entry := range matrix {
				item := asObject(entry)
				if _, ok := item["git"]; ok {
					matrix[i] = object{"list": object{"elements": elements}}
				}
			}
		}
	}
	return nil
}

func check(names []string) error {
	if os.Getenv("MCL_IMAGE") == "" {
		return fmt.Errorf("MCL_IMAGE is required")
	}
	root, err := readDocuments("k8s/bootstrap/berry/root.yaml")
	if err != nil || len(root) != 1 {
		return fmt.Errorf("read root application: %v", err)
	}
	rootApp, err := decodeApplication(root[0])
	if err != nil {
		return err
	}
	rendered, err := generate(rootApp)
	if err != nil {
		return err
	}
	root, err = documents(rendered)
	if err != nil {
		return err
	}
	appsets := selected(root, func(o object) bool { return text(o, "kind") == "ApplicationSet" })
	if len(appsets) == 0 {
		return fmt.Errorf("no ApplicationSets generated")
	}
	if err := inventory(appsets); err != nil {
		return err
	}
	snapshots := os.Getenv("MCL_SNAPSHOT_DIR")
	if snapshots == "" {
		snapshots = "k8s/snapshots"
	}
	base := filepath.Join(snapshots, "berry/clusters/berry")
	argocd, err := readDocuments(filepath.Join(snapshots, "berry/platform/argocd.yaml"))
	if err != nil {
		return err
	}
	if _, err := run(nil, "kubectl", "create", "namespace", "argocd"); err != nil {
		return err
	}
	if _, err := run(nil, "kubectl", "config", "set-context", "--current", "--namespace=argocd"); err != nil {
		return err
	}
	crds := selected(argocd, func(o object) bool { return text(o, "kind") == "CustomResourceDefinition" })
	if err := apply(crds, "apply", "--server-side", "-f", "-"); err != nil {
		return err
	}
	// The API server stores status.conditions as an explicit null until the naming controller first writes
	// status, and kubectl wait's condition accessor fails on that null. The naming controller writes
	// acceptedNames and the conditions in one status update, so waiting for the accepted kind first
	// guarantees the Established condition wait finds an array.
	crdNames := []string{"crd/applications.argoproj.io", "crd/applicationsets.argoproj.io", "crd/appprojects.argoproj.io"}
	for _, crd := range []struct {
		name string
		kind string
	}{
		{"crd/applications.argoproj.io", "Application"},
		{"crd/applicationsets.argoproj.io", "ApplicationSet"},
		{"crd/appprojects.argoproj.io", "AppProject"},
	} {
		if _, err := run(nil, "kubectl", "wait", "--for=jsonpath={.status.acceptedNames.kind}="+crd.kind, "--timeout=120s", crd.name); err != nil {
			return err
		}
	}
	if _, err := run(nil, "kubectl", append([]string{"wait", "--for=condition=Established", "--timeout=120s"}, crdNames...)...); err != nil {
		return err
	}
	project := object{"apiVersion": "argoproj.io/v1alpha1", "kind": "AppProject", "metadata": object{"name": "default"}, "spec": object{}}
	if err := apply([]object{project}, "create", "-f", "-"); err != nil {
		return err
	}
	resources, err := readDocuments(filepath.Join(base, "resources.yaml"))
	if err != nil {
		return err
	}
	for _, site := range []string{"biscuit", "kurumi"} {
		if _, err := os.Stat(filepath.Join("k8s/clusters", site)); os.IsNotExist(err) {
			continue
		} else if err != nil {
			return err
		}
		projects := selected(resources, func(o object) bool {
			return text(o, "kind") == "AppProject" && text(child(o, "metadata"), "name") == site
		})
		if len(projects) != 1 {
			return fmt.Errorf("expected one AppProject for %s", site)
		}
		if err := apply(projects, "create", "-f", "-"); err != nil {
			return err
		}
		if _, err := run(nil, "kubectl", "create", "secret", "generic", site, "--from-literal=name="+site, "--from-literal=server=https://"+site+".invalid"); err != nil {
			return err
		}
		if _, err := run(nil, "kubectl", "label", "secret", site, "argocd.argoproj.io/secret-type=cluster", "argocd-agent.argoproj-labs.io/agent-name="+site); err != nil {
			return err
		}
	}
	controller := selected(argocd, func(o object) bool {
		name := text(child(o, "metadata"), "name")
		return text(o, "kind") == "ConfigMap" || name == "argocd-secret" || name == "argocd-applicationset-controller"
	})
	if err := apply(controller, "apply", "--server-side", "-f", "-"); err != nil {
		return err
	}
	if _, err := run(nil, "kubectl", "rollout", "status", "deployment/argocd-applicationset-controller", "--timeout=3m"); err != nil {
		return err
	}
	if err := apply(appsets, "apply", "--server-side", "-f", "-"); err != nil {
		return err
	}
	// kubectl rejects a JSONPath that matches more than one value, and an ApplicationSet can carry several
	// conditions. Indexing the first entry only checks that the API has materialized the array; kubectl wait
	// then watches the ResourcesUpToDate condition without hitting the null-array accessor error.
	if _, err := run(nil, "kubectl", "wait", "--for=jsonpath={.status.conditions[0].type}", "applicationsets", "--all", "--timeout=120s"); err != nil {
		return err
	}
	if _, err := run(nil, "kubectl", "wait", "--for=condition=ResourcesUpToDate", "applicationsets", "--all", "--timeout=120s"); err != nil {
		return err
	}
	data, err := run(nil, "kubectl", "get", "applications", "-o", "json")
	if err != nil {
		return err
	}
	var list struct {
		Items []application `json:"items"`
	}
	if err := json.Unmarshal(data, &list); err != nil {
		return err
	}
	for _, doc := range root {
		if text(doc, "kind") == "Application" {
			app, err := decodeApplication(doc)
			if err != nil {
				return err
			}
			list.Items = append(list.Items, app)
		}
	}
	var argocdOutput []object
	for _, name := range names {
		fmt.Println("Checking", name)
		var matches []application
		for _, app := range list.Items {
			if app.Metadata.Name == name {
				matches = append(matches, app)
			}
		}
		if len(matches) != 1 {
			return fmt.Errorf("expected one application named %s, found %d", name, len(matches))
		}
		output, err := generate(matches[0])
		if err != nil {
			return err
		}
		if len(output) == 0 {
			return fmt.Errorf("empty output for %s", name)
		}
		if name == "berry-argocd" {
			argocdOutput, err = documents(output)
			if err != nil {
				return err
			}
		}
	}
	values, err := readDocuments("k8s/bootstrap/charts/argocd/sso.yaml")
	if err != nil || len(values) != 1 {
		return fmt.Errorf("read SSO values: %v", err)
	}
	expected := text(child(child(child(values[0], "argo-cd"), "configs"), "cm"), "oidc.config")
	cms := selected(argocdOutput, func(o object) bool {
		return text(o, "kind") == "ConfigMap" && text(child(o, "metadata"), "name") == "argocd-cm"
	})
	if len(cms) != 1 || text(child(cms[0], "data"), "oidc.config") != expected {
		return fmt.Errorf("generated argocd-cm OIDC configuration differs from SSO values")
	}
	return nil
}

func main() {
	root := os.Getenv("GITHUB_WORKSPACE")
	if root == "" {
		root = "../.."
	}
	if err := os.Chdir(root); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	if err := check(os.Args[1:]); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
