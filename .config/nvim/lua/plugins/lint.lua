vim.pack.add({
	{ src = "https://github.com/mfussenegger/nvim-lint" },
})

local lint = require("lint")

local js_ts_filetypes = {
	javascript = true,
	typescript = true,
	javascriptreact = true,
	typescriptreact = true,
}

local function has_efm(bufnr)
	return not vim.tbl_isempty(vim.lsp.get_clients({ bufnr = bufnr, name = "efm" }))
end

local function lint_opts(bufnr, ignore_errors)
	local opts = { ignore_errors = ignore_errors }
	local bufname = vim.api.nvim_buf_get_name(bufnr)

	if bufname == "" then
		return opts
	end

	if js_ts_filetypes[vim.bo[bufnr].filetype] then
		local package_json = vim.fs.find("package.json", {
			path = vim.fs.dirname(bufname),
			upward = true,
		})[1]

		if package_json then
			opts.cwd = vim.fs.dirname(package_json)
		end
	end

	return opts
end

lint.linters_by_ft = {
	javascript = { "eslint_d" },
	typescript = { "eslint_d" },
	javascriptreact = { "eslint_d" },
	typescriptreact = { "eslint_d" },
	python = { "pylint" },
	go = { "golangcilint" },
}

local lint_augroup = vim.api.nvim_create_augroup("lint", { clear = true })

vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
	group = lint_augroup,
	callback = function(args)
		-- Only skip nvim-lint when efm is attached for JS/TS.
		-- Keep Go linting enabled via golangci-lint.
		if js_ts_filetypes[vim.bo[args.buf].filetype] and has_efm(args.buf) then
			return
		end

		if vim.bo[args.buf].buftype ~= "" then
			return
		end

		if js_ts_filetypes[vim.bo[args.buf].filetype] and args.event ~= "BufEnter" then
			return
		end

		lint.try_lint(nil, lint_opts(args.buf, true))
	end,
})

vim.keymap.set("n", "<leader>lt", function()
	if js_ts_filetypes[vim.bo[0].filetype] and has_efm(0) then
		return
	end

	lint.try_lint(nil, lint_opts(0, false))
end, { desc = "Trigger linting for current file" })
