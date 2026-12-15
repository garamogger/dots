return {
  "hrsh7th/cmp-nvim-lsp",
  event = { "BufReadPre", "BufNewFile" },
  dependencies = {
    { "antosha417/nvim-lsp-file-operations", config = true },
    { "folke/lazydev.nvim", opts = {} },
  },
  config = function()
    -- Importar helper de capacidades de autocompletar
    local cmp_nvim_lsp = require("cmp_nvim_lsp")

    -- Criar capabilities que serão passadas aos servers
    -- (para que o LSP forneça sugestões completas compatíveis com nvim-cmp)
    local capabilities = cmp_nvim_lsp.default_capabilities()

    -- Helper on_attach function to map LSP-related keys
    local function on_attach(client, bufnr)
      local bufmap = function(mode, lhs, rhs, desc)
        vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
      end
      -- Jump to definition with <leader>gd
      bufmap("n", "gd", vim.lsp.buf.definition, " LSP: Go to definition")

      -- Invoke code actions with <leader>ca
      bufmap("n", "<leader>ca", vim.lsp.buf.code_action, "󰌵 LSP: Code Actions")
    end

    -- Exemplos de servidores habilitados
    -- Cada um é configurado com capabilities
    vim.lsp.config("lua_ls", {
      capabilities = capabilities,
      on_attach = on_attach,
      settings = {
        Lua = {
          diagnostics = { globals = { "vim" }},
          workspace = {
            library = vim.api.nvim_get_runtime_file("", true),
            checkThirdParty = false,
          },
        },
      },
    })
    vim.lsp.enable("lua_ls")

    vim.lsp.config("pyright", {
      capabilities = capabilities,
      on_attach = on_attach,
    })
    vim.lsp.enable("pyright")

    vim.lsp.config("tsserver", {
      capabilities = capabilities,
      on_attach = on_attach,
    })
    vim.lsp.enable("tsserver")

    -- Você pode adicionar mais servidores aqui...
  end,
}
