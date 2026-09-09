package main

import (
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"testing"
)

// Check that progressive disclosure is usable, without freezing prose or a
// particular orchestration policy into string-matching assertions.
func TestSkillLocalReferencesResolve(t *testing.T) {
	root := filepath.Join("..", "..")
	links := regexp.MustCompile(`\[[^\]]+\]\(([^)]+)\)`)
	for _, relative := range []string{"SKILL.md", "docs/operations.md"} {
		path := filepath.Join(root, relative)
		raw, err := os.ReadFile(path)
		if err != nil {
			t.Fatalf("read %s: %v", relative, err)
		}
		for _, match := range links.FindAllStringSubmatch(string(raw), -1) {
			target := strings.SplitN(match[1], "#", 2)[0]
			if target == "" || strings.Contains(target, "://") {
				continue
			}
			info, err := os.Stat(filepath.Join(filepath.Dir(path), target))
			if err != nil {
				t.Errorf("%s: reference %q: %v", relative, target, err)
			} else if info.IsDir() {
				t.Errorf("%s: reference %q must point to a readable file", relative, target)
			}
		}
	}
}
