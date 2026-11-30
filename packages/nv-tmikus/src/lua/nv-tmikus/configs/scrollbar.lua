-- nvim-scrollbar v2 configuration.
-- Only options that differ from the v2 defaults are set here; see
-- https://github.com/petertriho/nvim-scrollbar/blob/main/docs/configuration.md
return {
  set_highlights = true,
  providers = {
    cursor = true,
    diagnostic = true,
    gitsigns = false,
    ale = false,
  },
  scrollbar = {
    show = true,
    visibility = "all",          -- show in every window, not only the active one
    unit = "screenline",         -- account for closed folds and wrapped lines
    max_lines = false,           -- no line-count limit
    hide_if_all_visible = false, -- keep the scrollbar when the whole buffer fits
    thumb = {
      text = " ",
      blend = 30,                -- 0 fully opaque, 100 fully transparent
      highlight = "Visual",      -- use Visual highlight group for theme-aware coloring
      hide_if_all_visible = true, -- hide the thumb if all lines are visible
    },
  },
}
