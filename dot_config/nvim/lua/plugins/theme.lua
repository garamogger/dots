-- Theme configuration: Catppuccin Mocha base; Matugen may override accents only.
local overrides = {}
local ok, accents = pcall(require, "matugen_colors")
if ok and type(accents) == "table" then
  overrides = accents
end

return {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,
    config = function()
      require("catppuccin").setup({
        flavour = "mocha", -- latte, frappe, macchiato, mocha
        color_overrides = {
          mocha = overrides,
        },
        background = {
          light = "latte",
          dark = "mocha",
        },
        transparent_background = true, -- enables setting the background color
        show_end_of_buffer = false, -- hides the '~' characters after the end of buffers
        term_colors = true, -- keeps terminal colors enabled
        dim_inactive = {
          enabled = false, -- keeps the background color of inactive windows unchanged
          shade = "dark",
          percentage = 0.15,
        },
        no_italic = false, -- allows italic text
        no_bold = false, -- allows bold text
        no_underline = false, -- allows underlined text
        styles = {
          comments = { "italic" },
          conditionals = {},
          loops = {},
          functions = {},
          keywords = {},
          strings = {},
          variables = {},
          numbers = {},
          booleans = {},
          properties = {},
          types = {},
          operators = {},
        },
        integrations = {
          cmp = true,
          gitsigns = true,
          nvimtree = true,
          treesitter = true,
          notify = false,
          mini = {
            enabled = true,
            indentscope_color = "",
          },
        },
      })
      vim.cmd.colorscheme("catppuccin-mocha")
    end,
  },
}
