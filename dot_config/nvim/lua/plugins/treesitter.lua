-- return {
--   {
--     "nvim-treesitter/nvim-treesitter",
--     build = ":TSUpdate",
--     config = function()
--       local config = require("nvim-treesitter.configs")
--       config.setup({
--         auto_install = true,
--         highlight = { enable = true },
--         indent = { enable = true },
--       })
--     end
--   }
-- }


return {
  {
    "nvim-treesitter/nvim-treesitter",
    build = ":TSUpdate",
    opts = {
      auto_install = true,
      highlight = { enable = true },
      indent = { enable = true },
    },
  },
}

-- return {
--   'nvim-treesitter/nvim-treesitter',
--   lazy = false,
--   build = ':TSUpdate',
--     config = function()
--       local config = require("nvim-treesitter.configs")
--       config.setup({
--         auto_install = true,
--         highlight = { enable = true },
--         indent = { enable = true },
--       })
--     end
-- }
