package view

import (
	"os"
	"strings"
	"testing"
	"unicode/utf8"

	"github.com/derailed/k9s/internal/client"
	"github.com/derailed/k9s/internal/config"
	"github.com/derailed/k9s/internal/tchart"
	"github.com/derailed/k9s/internal/xray"
	"github.com/derailed/tcell/v2"
	"github.com/derailed/tview"
	"github.com/stretchr/testify/require"
)

func TestLimaNixViewColors(t *testing.T) {
	fixture := os.Getenv("LMX_K9S_TEST_SKIN")
	require.FileExists(t, fixture)
	t.Setenv("K9S_SKIN", "")
	t.Setenv("LMX_K9S_FALLBACK_SKIN", fixture)

	cfg := &config.Config{K9s: config.NewK9s(nil, nil)}
	cfg.K9s.UI.NoIcons = true
	app := NewApp(cfg)
	require.True(t, app.UsesLimaNixSkin())
	fg := config.Color("#586e75").Color()
	bg := config.Color("#fdf6e3").Color()
	chartBg := config.Color("#eee8d5").Color()
	require.Equal(t, fg, app.Styles.FgColor())
	require.Equal(t, bg, app.Styles.BgColor())
	require.Equal(t, config.Colors{"#6c71c4", "#cb4b16"}, app.Styles.Charts().ResourceColors["memory"])

	screen := tcell.NewSimulationScreen("")
	require.NoError(t, screen.Init())
	t.Cleanup(screen.Fini)
	screen.SetSize(60, 12)

	t.Run("XRay", func(t *testing.T) {
		view := NewXray(client.NoGVR).(*Xray)
		view.app = app
		view.SetBackgroundColor(app.Styles.Xray().BgColor.Color())
		view.SetRect(0, 0, 60, 12)
		ordinary := view.makeTreeNode(xray.NewTreeNode(client.NoGVR, "ordinary-row"))
		selected := view.makeTreeNode(xray.NewTreeNode(client.NoGVR, "selected-row"))
		ordinary.AddChild(selected)
		view.SetRoot(ordinary).SetCurrentNode(selected)
		view.Draw(screen)

		requireLimaNixCellColors(t, screen, "ordinary-row", fg, bg)
		requireLimaNixCellColors(t, screen, "selected-row", bg, fg)
	})

	t.Run("Pulse", func(t *testing.T) {
		gauge := tchart.NewGauge("gauge")
		spark := tchart.NewSparkLine(client.CpuGVR.String(), "c")
		p := Pulse{
			Grid: tview.NewGrid(),
			app:  app,
			charts: Charts{
				client.PuGVR:  gauge,
				client.CpuGVR: spark,
			},
		}
		p.StylesChanged(app.Styles)
		for _, chart := range []Graphable{gauge, spark} {
			screen.Clear()
			chart.SetRect(0, 0, 60, 12)
			chart.SetLegend("legend-text")
			chart.Draw(screen)
			requireLimaNixCellColors(t, screen, "legend-text", fg, chartBg)
		}
	})
}

func requireLimaNixCellColors(t *testing.T, screen tcell.Screen, marker string, fg, bg tcell.Color) {
	t.Helper()
	width, height := screen.Size()
	for y := range height {
		var line strings.Builder
		for x := range width {
			r, _, _, _ := screen.GetContent(x, y)
			line.WriteRune(r)
		}
		text := line.String()
		if i := strings.Index(text, marker); i >= 0 {
			x := utf8.RuneCountInString(text[:i])
			_, _, style, _ := screen.GetContent(x, y)
			actualFg, actualBg, _ := style.Decompose()
			require.Equal(t, fg, actualFg)
			require.Equal(t, bg, actualBg)
			return
		}
	}
	t.Fatalf("%q is missing from the simulated screen", marker)
}
