local options = {
  formatters_by_ft = {
    lua = { "stylua" },
    javascript = { "biome_organize_imports", "biome_tailwind_sort", "biome" },
    javascriptreact = { "biome_organize_imports", "biome_tailwind_sort", "biome" },
    typescript = { "biome_organize_imports", "biome_tailwind_sort", "biome" },
    typescriptreact = { "biome_organize_imports", "biome_tailwind_sort", "biome" },
    json = { "biome" },
    jsonc = { "biome" },
    css = { "biome" },
    graphql = { "biome" },
  },

  formatters = {
    biome_organize_imports = {
      command = "biome",
      args = { "check", "--write", "--assist-enabled=true", "--formatter-enabled=false", "--linter-enabled=false", "--stdin-file-path", "$FILENAME" },
      stdin = true,
    },
    biome_tailwind_sort = {
      command = "biome",
      args = { "check", "--write", "--unsafe", "--only=nursery/useSortedClasses", "--formatter-enabled=false", "--linter-enabled=true", "--assist-enabled=false", "--stdin-file-path", "$FILENAME" },
      stdin = true,
    },
  },

  format_on_save = {
    timeout_ms = 500,
    lsp_fallback = true,
  },
}

return options
