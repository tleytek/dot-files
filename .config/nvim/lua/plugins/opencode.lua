vim.pack.add({
  { src = "https://github.com/sudo-tee/opencode.nvim" },
})

require("opencode").setup()

local function set_opencode_git_colors()
  vim.api.nvim_set_hl(0, "OpencodeDiffAdd", { link = "DiffAdd" })
  vim.api.nvim_set_hl(0, "OpencodeDiffDelete", { link = "DiffDelete" })
end

set_opencode_git_colors()

vim.api.nvim_create_autocmd("ColorScheme", {
  pattern = "*",
  callback = set_opencode_git_colors,
})
