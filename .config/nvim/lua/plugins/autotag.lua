-- https://github.com/tronikelis/ts-autotag.nvim/blob/master/README.md

return {
  "tronikelis/ts-autotag.nvim",
  opts = {
    auto_rename = {
      enabled = true,
    },
  },
  config = function(_, opts)
    require("ts-autotag").setup(opts)
  end,
}
