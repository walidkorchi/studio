require("nvchad.configs.lspconfig").defaults()

local map = vim.keymap.set

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local buf = args.buf
    map("n", "gi", vim.lsp.buf.implementation, { buffer = buf, desc = "LSP Go to implementation" })
    map("n", "gr", vim.lsp.buf.references, { buffer = buf, desc = "LSP Show references" })
  end,
})

local cmd = { "jdtls" }
local lombok_jar = vim.fn.stdpath("data") .. "/mason/share/jdtls/lombok.jar"
if vim.fn.filereadable(lombok_jar) == 1 then
  table.insert(cmd, "--jvm-arg=-javaagent:" .. lombok_jar)
end

vim.lsp.config.jdtls = {
  cmd = cmd,
}

vim.lsp.config.vtsls = {
  filetypes = { "typescript", "typescriptreact", "javascript", "javascriptreact" },
}

vim.lsp.config.mdxlint = {
  cmd = { vim.fn.expand("~/.npm-global/bin/mdxlint-language-server"), "--stdio" },
  filetypes = { "mdx" },
  settings = {
    mdxlint = {
      requireConfig = false,
    },
  },
}
vim.lsp.enable({ "html", "cssls", "jdtls", "vtsls", "jsonls", "vue", "biome", "mdxlint" })

-- read :h vim.lsp.config for changing options of lsp servers 
