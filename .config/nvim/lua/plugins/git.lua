vim.pack.add({
	{ src = "https://github.com/tpope/vim-fugitive" },
	{ src = "https://github.com/lewis6991/gitsigns.nvim" },
})

vim.keymap.set("n", "<leader>gs", function()
	local status = vim.fn["fugitive#Find"](":")
	local git_dir = vim.fn.FugitiveGitDir()

	local width = math.floor(vim.o.columns * 0.9)
	local height = math.floor(vim.o.lines * 0.8)
	local row = math.floor((vim.o.lines - height) / 2)
	local col = math.floor((vim.o.columns - width) / 2)

	local buf = vim.api.nvim_create_buf(false, true)
	vim.bo[buf].bufhidden = "wipe"

	local win = vim.api.nvim_open_win(buf, true, {
		relative = "editor",
		width = width,
		height = height,
		row = row,
		col = col,
		style = "minimal",
		border = "rounded",
	})

	vim.wo[win].number = false
	vim.wo[win].relativenumber = false
	vim.wo[win].signcolumn = "no"

	vim.cmd("edit " .. vim.fn.fnameescape(status))
	vim.opt_local.foldmarker = "<<<<<<<<,>>>>>>>>"
	vim.w.fugitive_status = git_dir

	vim.api.nvim_create_autocmd("WinLeave", {
		buffer = vim.api.nvim_get_current_buf(),
		once = true,
		callback = function()
			vim.schedule(function()
				if vim.api.nvim_win_is_valid(win) then
					vim.api.nvim_win_close(win, true)
				end
			end)
		end,
	})
end, { desc = "Git status" })

vim.api.nvim_create_autocmd("FileType", {
	pattern = "fugitive",
	callback = function(args)
		local opts = { buffer = args.buf, remap = false }

		vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = args.buf, remap = false, desc = "Close Git status" })

		-- if vim.b[args.buf].fugitive_type == "index" then
		-- 	vim.keymap.set("n", "<CR>", ":execute 'Gedit' fugitive#PorcelainCfile()<Bar>bdelete #<CR>", {
		-- 		buffer = args.buf,
		-- 		silent = true,
		-- 		desc = "Open file and close Git status",
		-- 	})
		-- end

		vim.keymap.set("n", "<leader>p", function()
			vim.cmd.Git("push")
		end, opts)

		-- rebase always
		vim.keymap.set("n", "<leader>P", function()
			vim.cmd.Git({ "pull", "--rebase" })
		end, opts)

		-- NOTE: It allows me to easily set the branch i am pushing and any tracking
		-- needed if i did not set the branch up correctly
		vim.keymap.set("n", "<leader>t", ":Git push -u origin ", opts)
	end,
})

require("gitsigns").setup({
	signs = {
		add = { text = "+" },
		change = { text = "~" },
		delete = { text = "‾" },
		topdelete = { text = "~" },
		changedelete = { text = "~" },
		untracked = { text = "┆" },
	},
	current_line_blame = false,
	on_attach = function(bufnr)
		local gs = package.loaded.gitsigns

		local function map(mode, l, r, opts)
			vim.keymap.set(mode, l, r, { buffer = bufnr, desc = opts })
			-- opts = opts or {}
			-- opts.buffer = bufnr
			-- vim.keymap.set(mode, l, r, opts)
		end

		-- Navigation
		map("n", "]h", gs.next_hunk, "Next Hunk")
		map("n", "[h", gs.prev_hunk, "Prev Hunk")

		-- Actions
		map("n", "<leader>hs", gs.stage_hunk, "Stage hunk")
		map("n", "<leader>hr", gs.reset_hunk, "Reset hunk")
		map("v", "<leader>hs", function()
			gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
		end, "Stage hunk")
		map("v", "<leader>hr", function()
			gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
		end, "Reset hunk")

		map("n", "<leader>hS", gs.stage_buffer, "Stage buffer")
		map("n", "<leader>hR", gs.reset_buffer, "Reset buffer")

		map("n", "<leader>hu", gs.undo_stage_hunk, "Undo stage hunk")

		map("n", "<leader>hp", gs.preview_hunk, "Preview hunk")

		map("n", "<leader>hb", function()
			gs.blame_line({ full = true })
		end, "Blame line")
		map("n", "<leader>hB", gs.toggle_current_line_blame, "Toggle line blame")

		map("n", "<leader>hd", gs.diffthis, "Diff this")
		map("n", "<leader>hD", function()
			gs.diffthis("~")
		end, "Diff this ~")

		-- Single-buffer review mode: show deleted lines inline as virtual
		-- text + highlight changed lines/words, all in the editable file.
		-- If pressed inside diffview, close it first and land in the real file.
		map("n", "<leader>hv", function()
			local view = require("diffview.lib").get_current_view()
			if view then
				local file = view.cur_entry and view.cur_entry.absolute_path or nil
				vim.cmd("DiffviewClose")
				if file then
					vim.cmd("edit " .. vim.fn.fnameescape(file))
				end
				vim.schedule(function()
					gs.toggle_deleted(true)
					gs.toggle_linehl(true)
					gs.toggle_word_diff(true)
				end)
				return
			end
			gs.toggle_deleted()
			gs.toggle_linehl()
			gs.toggle_word_diff()
		end, "Toggle inline review mode")

		-- Text object
		map({ "o", "x" }, "ih", ":<C-U>Gitsigns select_hunk<CR>", "Gitsigns select hunk")
	end,
})
