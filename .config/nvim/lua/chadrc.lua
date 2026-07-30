---@type ChadrcConfig
-- https://github.com/NvChad/ui/blob/23b99ce715ace72372f28e34807fd1e19023da42/lua/nvchad/stl/default.lua

local M = {}

M.base46 = {
  theme = "nightlamp",
  transparency = true,
  integrations = {},
}

local utils = require "nvchad.stl.utils"

M.ui = {
  tabufline = {
    modules = {
      btns = function()
        local btn = require("nvchad.tabufline.utils").btn
        return btn(" 󰅖 ", "CloseAllBufsBtn", "CloseAllBufs")
      end,
    },
  },
  statusline = {
    separator_style = "block",
    order = { "mode", "file", "git", "%=", "lsp_msg", "%=", "diagnostics", "lsp", "cursor", "cwd" },
    modules = {
      mode = function()
        if not utils.is_activewin() then
          return ""
        end

        local modes = utils.modes
        local m = vim.api.nvim_get_mode().mode

        return "%#St_" .. modes[m][2] .. "Mode# 🐼 " .. modes[m][1] .. " "
      end,
      file = function()
        local x = utils.file()
        return "%## " .. x[1] .. " " .. x[2] .. " %##"
      end,
      cursor = function()
        return "%##" .. " Ln %l, Col %v "
      end,
    },
  },
}

return M
