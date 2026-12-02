local options = {
  formatters_by_ft = {
    lua = { "stylua" },
    javascript = { "biome-organize-imports", "biome" },
    javascriptreact = { "biome-organize-imports", "biome" },
    typescript = { "biome-organize-imports", "biome" },
    typescriptreact = { "biome-organize-imports", "biome" },
    vue = { "biome-organize-imports", "biome" },
    json = { "biome" },
    jsonc = { "biome" },
    css = { "biome" },
    graphql = { "biome" },
  },

  format_on_save = function(bufnr)
    -- Formatters/LSPs escape backslashes and underscores in LaTeX math
    local skip = { tex = true, plaintex = true, latex = true, markdown = true, mdx = true }
    if skip[vim.bo[bufnr].filetype] then
      return nil
    end
    return { timeout_ms = 500, lsp_fallback = true }
  end,
}

return options
