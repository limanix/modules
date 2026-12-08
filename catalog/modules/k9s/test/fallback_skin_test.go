package ui

import (
	"fmt"
	"os"
	"path/filepath"
	"testing"

	"github.com/derailed/k9s/internal/config"
	"github.com/derailed/k9s/internal/config/mock"
	"github.com/stretchr/testify/require"
	"k8s.io/cli-runtime/pkg/genericclioptions"
)

func TestLimaNixFallbackSkin(t *testing.T) {
	skins, contexts := config.AppSkinsDir, config.AppContextsDir
	config.AppSkinsDir, config.AppContextsDir = t.TempDir(), t.TempDir()
	t.Cleanup(func() { config.AppSkinsDir, config.AppContextsDir = skins, contexts })

	fallback := filepath.Join(t.TempDir(), "limanix.yaml")
	const fallbackColor = "#112233"
	const cpuColor = "#abcdef"
	require.NoError(t, os.WriteFile(fallback, []byte(fmt.Sprintf(
		"k9s:\n  body:\n    fgColor: %q\n  info:\n    cpuColor: %q\n", fallbackColor, cpuColor,
	)), 0o600))
	t.Setenv("LMX_K9S_FALLBACK_SKIN", fallback)

	colors := map[string]string{"global": "#223344", "context": "#334455", "environment": "#445566"}
	for name, color := range colors {
		file := config.SkinFileFromName(name)
		require.NoError(t, os.WriteFile(file, []byte(fmt.Sprintf("k9s:\n  body:\n    fgColor: %q\n", color)), 0o600))
	}

	cluster, context := "cl-1", "ct-1-1"
	settings := mock.NewMockKubeSettings(&genericclioptions.ConfigFlags{ClusterName: &cluster, Context: &context})
	k9s := config.NewK9s(mock.NewMockConnection(), settings)
	active, err := k9s.ActivateContext(context)
	require.NoError(t, err)

	cfg := Configurator{Config: &config.Config{K9s: k9s}, Styles: config.NewStyles()}
	stockCPUColor := cfg.Styles.K9s.Info.CPUColor
	for _, tc := range []struct {
		name, environment, context, global, wanted string
	}{
		{name: "fallback"},
		{name: "global", global: "global", wanted: "global"},
		{name: "context", context: "context", global: "global", wanted: "context"},
		{name: "environment", environment: "environment", context: "context", global: "global", wanted: "environment"},
		{name: "missing environment", environment: "missing", context: "context", global: "global", wanted: "context"},
		{name: "missing user skins", environment: "missing", context: "missing", global: "missing"},
	} {
		t.Run(tc.name, func(t *testing.T) {
			t.Setenv("K9S_SKIN", tc.environment)
			active.Skin, k9s.UI.Skin = tc.context, tc.global
			cfg.loadSkinFile(nil)
			require.Equal(t, tc.wanted == "", cfg.UsesLimaNixSkin())

			if tc.wanted == "" {
				require.Equal(t, fallback, cfg.skinFile)
				require.Equal(t, config.Color(fallbackColor), cfg.Styles.Body().FgColor)
				require.Equal(t, config.Color(cpuColor), cfg.Styles.K9s.Info.CPUColor)
			} else {
				require.Equal(t, config.SkinFileFromName(tc.wanted), cfg.skinFile)
				require.Equal(t, config.Color(colors[tc.wanted]), cfg.Styles.Body().FgColor)
				require.Equal(t, stockCPUColor, cfg.Styles.K9s.Info.CPUColor)
			}
		})
	}
}
