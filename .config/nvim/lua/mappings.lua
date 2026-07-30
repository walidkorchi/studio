require "nvchad.mappings"

local map = vim.keymap.set

map("n", ";", ":", { desc = "CMD enter command mode" })
map("i", "jk", "<ESC>")

map({ "n", "i", "v" }, "<C-s>", "<cmd> w <cr>")

-- swap j/k
map("n", "j", "k", { noremap = true, desc = "move up" })
map("n", "k", "j", { noremap = true, desc = "move down" })
map("x", "j", "k", { noremap = true, desc = "move selection up" })
map("x", "k", "j", { noremap = true, desc = "move selection down" })

map("n", "gl", vim.diagnostic.open_float, { desc = "LSP show line diagnostics" })
