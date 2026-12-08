palette:
let
  inherit (palette)
    foreground
    background
    background_dark
    surface
    selection
    border
    muted
    subtle
    accent
    blue
    cyan
    green
    orange
    purple
    red
    yellow
    ;
  body = {
    fgColor = foreground;
    bgColor = background;
  };
in
{
  k9s = {
    body = body // {
      logoColor = accent;
      logoColorMsg = foreground;
      logoColorInfo = green;
      logoColorWarn = yellow;
      logoColorError = red;
    };
    prompt = body // {
      suggestColor = subtle;
      border = {
        command = accent;
        default = border;
      };
    };
    help = body // {
      sectionColor = accent;
      keyColor = blue;
      numKeyColor = cyan;
    };
    info = {
      fgColor = foreground;
      sectionColor = subtle;
      cpuColor = cyan;
      memColor = purple;
      k9sRevColor = accent;
    };
    frame = {
      border = {
        fgColor = border;
        focusColor = accent;
      };
      title = {
        fgColor = foreground;
        bgColor = background_dark;
        highlightColor = accent;
        counterColor = subtle;
        filterColor = cyan;
      };
      menu = {
        fgColor = foreground;
        keyColor = blue;
        numKeyColor = cyan;
      };
      crumbs = {
        fgColor = foreground;
        bgColor = background_dark;
        activeColor = accent;
      };
      status = {
        newColor = green;
        addColor = green;
        modifyColor = yellow;
        pendingColor = orange;
        errorColor = red;
        highlightColor = accent;
        killColor = red;
        completedColor = muted;
      };
    };
    dialog = {
      fgColor = foreground;
      bgColor = surface;
      buttonFgColor = foreground;
      buttonBgColor = background_dark;
      buttonFocusFgColor = foreground;
      buttonFocusBgColor = selection;
      labelFgColor = subtle;
      fieldFgColor = foreground;
    };
    views = {
      table = body // {
        cursorFgColor = foreground;
        cursorBgColor = selection;
        markColor = accent;
        header = {
          fgColor = foreground;
          bgColor = background_dark;
          sorterColor = accent;
          selectedSortColumnColor = cyan;
        };
      };
      xray = body // {
        cursorColor = foreground;
        cursorTextColor = background;
        graphicColor = accent;
      };
      charts = {
        bgColor = background;
        dialBgColor = background_dark;
        chartBgColor = background_dark;
        defaultDialColors = [
          green
          red
        ];
        defaultChartColors = [
          green
          red
        ];
        resourceColors = {
          cpu = [
            cyan
            blue
          ];
          memory = [
            purple
            orange
          ];
        };
        focusFgColor = foreground;
        focusBgColor = selection;
      };
      logs = body // {
        indicator = {
          fgColor = foreground;
          bgColor = background_dark;
          toggleOnColor = green;
          toggleOffColor = muted;
        };
      };
      picker = {
        mainColor = foreground;
        focusColor = accent;
        shortcutColor = cyan;
      };
      yaml = {
        keyColor = blue;
        valueColor = green;
        colonColor = subtle;
      };
    };
  };
}
