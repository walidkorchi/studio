return {
  {
    "stevearc/conform.nvim",
    event = "BufWritePre",
    opts = require "configs.conform",
  },

  {
    "davidmh/mdx.nvim",
    lazy = false,
    dependencies = { "nvim-treesitter/nvim-treesitter" },
  },

  {
    "folke/todo-comments.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = { "TodoTelescope", "TodoQuickFix", "TodoLocList" },
    event = { "BufReadPost", "BufNewFile" },
    config = true,
  },

  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    opts = {
      image = { enabled = true },
    },
  },

  {
    "neovim/nvim-lspconfig",
    config = function()
      require "configs.lspconfig"
    end,
  },

  {
    "mason-org/mason.nvim",
    opts = { ensure_installed = { "gitui", "vtsls", "jsonls" } },
    keys = {
      {
        "<leader>gG",
        function()
          Snacks.terminal { "gitui" }
        end,
        desc = "GitUi (cwd)",
      },
      {
        "<leader>gg",
        function()
          Snacks.terminal({ "gitui" }, { cwd = LazyVim.root.get() })
        end,
        desc = "GitUi (Root Dir)",
      },
    },
    init = function()
      -- delete lazygit keymap for file history
      vim.api.nvim_create_autocmd("User", {
        pattern = "LazyVimKeymaps",
        once = true,
        callback = function()
          pcall(vim.keymap.del, "n", "<leader>gf")
          pcall(vim.keymap.del, "n", "<leader>gl")
        end,
      })
    end,
  },

  {
    "vyfor/cord.nvim",
    lazy = false,
    opts = {
      editor = {
        client = "1258851506958893178",
        icon = "https://cdn.discordapp.com/app-icons/1258851506958893178/40aef3d9d97c958de70bcdc6bd7a081d.png",
        tooltip = "Walid's IDE",
      },
      text = {
        file_browser = function()
          return "🔎 浏览文件和文件夹"
        end,
        editing = function(opts)
          return "✏️ 编辑 " .. opts.filename
        end,
        workspace = function(opts)
          return "📂 正在开发 " .. opts.workspace
        end,
        terminal = "📟 在终端中",
      },
      idle = {
        details = "🌌 在另一个星系里...",
        state = "😴 走神了",
        tooltip = "😴",
      },
      display = {
        flavor = "dark",
        -- theme = "classic",
        -- swap_icons = true,
      },
    },
  },

  {
    "nickjvandyke/opencode.nvim",
    version = "*", -- Latest stable release
    config = function()
      ---@type opencode.Opts
      vim.g.opencode_opts = {
        -- Your configuration, if any; goto definition on the type for details
      }

      vim.o.autoread = true -- Required for `vim.g.opencode_opts.events.reload`

      -- Recommended/example keymaps
      vim.keymap.set({ "n", "x" }, "<leader>oa", function()
        require("opencode").ask "@this: "
      end, { desc = "Ask OpenCode…" })
      vim.keymap.set({ "n", "x" }, "<leader>os", function()
        require("opencode").select()
      end, { desc = "Select OpenCode…" })

      vim.keymap.set({ "n", "x" }, "go", function()
        return require("opencode").operator "@this "
      end, { desc = "Append range to OpenCode", expr = true })
      vim.keymap.set("n", "goo", function()
        return require("opencode").operator "@this " .. "_"
      end, { desc = "Append line to OpenCode", expr = true })

      vim.keymap.set("n", "<S-C-u>", function()
        require("opencode").command "session.half.page.up"
      end, { desc = "Scroll OpenCode up" })
      vim.keymap.set("n", "<S-C-d>", function()
        require("opencode").command "session.half.page.down"
      end, { desc = "Scroll OpenCode down" })
    end,
  },

  {
    "nvim-tree/nvim-tree.lua",
    opts = {
      view = {
        adaptive_size = true,
      },
    },
  },

  {
    "nvim-treesitter/nvim-treesitter",
    opts = {
      ensure_installed = {
        "vim",
        "lua",
        "vimdoc",
        "html",
        "css",
        "java",
        "markdown",
        "markdown_inline",
        "latex",
        "typescript",
        "tsx",
        "mermaid",
      },
      autopairs = { enable = true },
    },
  },

  {
    "windwp/nvim-autopairs",
    event = "InsertEnter",
    config = function()
      local pairs = require "nvim-autopairs"
      pairs.setup {
        check_ts = true,
        enable_check_bracket_line = false,
        ignored_next_char = [=[[%w%%%'%\"%(%{%%)%[%s%a%u%d]])]=],
        enable_moveright = true,
        disable_filetype = { "TelescopePrompt", "spectre_panel" },
        ignored_next_char_pattern = { "" },
        fast_wrap = {},
      }
    end,
  },
}
