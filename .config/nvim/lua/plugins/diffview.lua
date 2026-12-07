vim.pack.add({
	{ src = "https://github.com/nvim-lua/plenary.nvim" },
	{ src = "https://github.com/sindrets/diffview.nvim" },
})

local actions = require("diffview.actions")

local prev_showtabline = nil
local prev_tabline = nil
local diffview_legend = table.concat({
	"%#Title# DIFFVIEW %#Comment#",
	" ]f/[f:file",
	" ]c/[c:hunk",
	" gf:lsp-tab",
	" <spc>e:tree",
	" <spc>r:refresh",
	" za/zR:fold",
	" C-h/l:pane",
	" -:stage",
	" <spc>?:ask",
	" <spc>dc:quit",
}, " ")

require("diffview").setup({
	hooks = {
		view_enter = function()
			if prev_showtabline == nil then
				prev_showtabline = vim.o.showtabline
				prev_tabline = vim.o.tabline
			end
			vim.o.showtabline = 2
			vim.o.tabline = diffview_legend
		end,
		view_leave = function()
			if prev_showtabline ~= nil then
				vim.o.showtabline = prev_showtabline
				vim.o.tabline = prev_tabline
				prev_showtabline = nil
				prev_tabline = nil
			end
		end,
	},
	view = {
		default = {
			layout = "diff2_horizontal",
		},
	},
	file_panel = {
		win_config = {
			position = "right",
			width = 35,
		},
	},
	keymaps = {
		view = {
			["<C-u>"] = actions.scroll_view(-0.25),
			["<C-d>"] = actions.scroll_view(0.25),
			["<leader>e"] = actions.toggle_files,
			["<leader>r"] = actions.refresh_files,
			["gf"] = actions.goto_file_tab,
			-- cycle files without leaving the editable diff
			["]f"] = actions.select_next_entry,
			["[f"] = actions.select_prev_entry,
			-- stage/unstage the whole current file from the view
			["<leader>gg"] = actions.toggle_stage_entry,
			-- fugitive muscle memory: stage/unstage current file
			["-"] = actions.toggle_stage_entry,
		},
		file_panel = {
			["<C-u>"] = actions.scroll_view(-0.25),
			["<C-d>"] = actions.scroll_view(0.25),
			["<leader>e"] = actions.toggle_files,
			["<leader>r"] = actions.refresh_files,
		},
		file_history_panel = {
			["<C-u>"] = actions.scroll_view(-0.25),
			["<C-d>"] = actions.scroll_view(0.25),
		},
	},
})

vim.keymap.set("n", "<leader>do", "<cmd>DiffviewOpen<CR>", { desc = "Diffview open" })
vim.keymap.set("n", "<leader>gr", function()
	vim.cmd("DiffviewOpen")
	vim.defer_fn(function()
		require("diffview.actions").select_first_entry()
		-- focus the working-tree ("after") pane explicitly: it's the only
		-- window whose buffer is a real file, not a diffview:// buffer
		vim.defer_fn(function()
			for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
				local name = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win))
				if name ~= "" and not name:match("^diffview://") then
					vim.api.nvim_set_current_win(win)
					return
				end
			end
		end, 50)
	end, 50)
end, { desc = "Review agent changes" })
vim.keymap.set("n", "<leader>dd", "<cmd>DiffviewOpen dev...HEAD<CR>", { desc = "Diff against dev" })
vim.keymap.set("n", "<leader>dc", "<cmd>DiffviewClose<CR>", { desc = "Diffview close" })
vim.keymap.set("n", "<leader>df", "<cmd>DiffviewFileHistory %<CR>", { desc = "Diffview file history" })
vim.keymap.set("n", "<leader>q", function()
	if vim.fn.tabpagenr("$") > 1 then
		vim.cmd("tabclose")
	end
end, { desc = "Close tab and return to diff" })
