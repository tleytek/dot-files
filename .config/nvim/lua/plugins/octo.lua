vim.pack.add({
	{ src = "https://github.com/nvim-lua/plenary.nvim" },
	{ src = "https://github.com/nvim-telescope/telescope.nvim" },
	{ src = "https://github.com/nvim-tree/nvim-web-devicons" },
	{ src = "https://github.com/pwntester/octo.nvim" },
})

require("octo").setup({
	picker = "telescope",
	enable_builtin = true,
})

vim.treesitter.language.register("markdown", "octo")

local constants = require("octo.constants")
local Layout = require("octo.reviews.layout").Layout
local init_layout = Layout.init_layout

function Layout:init_layout()
	init_layout(self)

	vim.api.nvim_set_hl(constants.OCTO_REVIEW_LEFT_HIGHLIGHT_NS, "DiffText", {
		fg = "#1f2328",
		bg = "#f0a0aa",
	})
	vim.api.nvim_set_hl(constants.OCTO_REVIEW_RIGHT_HIGHLIGHT_NS, "DiffText", {
		fg = "#1f2328",
		bg = "#8fcb9f",
	})
end

local function octo_search(query)
	return function()
		vim.cmd("Octo search " .. query)
	end
end

vim.keymap.set(
	"n",
	"<leader>oi",
	octo_search("is:pr is:open archived:false review-requested:@me"),
	{ desc = "Octo: PRs waiting for my review" }
)
vim.keymap.set(
	"n",
	"<leader>oI",
	octo_search("is:pr is:open archived:false reviewed-by:@me -author:@me"),
	{ desc = "Octo: open PRs I already reviewed" }
)
vim.keymap.set(
	"n",
	"<leader>om",
	octo_search("is:pr is:open archived:false author:@me"),
	{ desc = "Octo: my open PRs" }
)
vim.keymap.set("n", "<leader>op", "<cmd>Octo pr list<CR>", { desc = "Octo: PRs in this repo" })
vim.keymap.set("n", "<leader>ors", function()
	require("octo.reviews").start_or_resume_review()
end, { desc = "Octo: start/resume review" })
vim.keymap.set("n", "<leader>orr", "<cmd>Octo review resume<CR>", { desc = "Octo: resume pending review" })
vim.keymap.set("n", "<leader>ork", "<cmd>Octo review commit<CR>", { desc = "Octo: review a single commit" })
vim.keymap.set("n", "<leader>ord", "<cmd>Octo review discard<CR>", { desc = "Octo: discard pending review" })
vim.keymap.set("n", "<leader>orc", "<cmd>Octo review close<CR>", { desc = "Octo: close review tab" })
