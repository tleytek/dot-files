vim.pack.add({
	{
		src = "https://github.com/rose-pine/neovim",
	},
	-- {
	-- 	src = "https://github.com/y9san9/y9nika.nvim",
	-- },
	{
		src = "https://github.com/p00f/alabaster.nvim",
	},
	{
		src = "https://github.com/catppuccin/nvim",
	},
	{
		src = "https://github.com/projekt0n/github-nvim-theme",
	},
})

require("github-theme").setup({
	options = {
		transparent = false,
	},
	specs = {
		github_dark_high_contrast = {
			bg0 = "#000000",
			bg1 = "#000000",
		},
	},
})

vim.cmd([[colorscheme github_dark_high_contrast]])
-- vim.cmd([[colorscheme github_light_default]])
-- vim.opt.background = "light"
-- vim.cmd([[colorscheme catppuccin]])
-- vim.cmd([[colorscheme rose-pine-dawn]])
-- vim.cmd([[colorscheme alabaster]])
-- vim.cmd([[colorscheme morning]])

-- Re-enable syntax highlighting (y9nika disables it, breaking fugitive)
-- vim.cmd("syntax on")
