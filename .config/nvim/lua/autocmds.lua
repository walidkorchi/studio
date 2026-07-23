require "nvchad.autocmds"

vim.api.nvim_create_autocmd("ColorScheme", {
  callback = function()
    vim.api.nvim_set_hl(0, "@markup.math", { link = "Special" })
  end,
})
