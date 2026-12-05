vim.pack.add({
	{ src = "https://github.com/stevearc/conform.nvim" },
})

local conform = require("conform")

local js_ts_filetypes = {
	javascript = true,
	typescript = true,
	javascriptreact = true,
	typescriptreact = true,
}

local function has_efm(bufnr)
	return not vim.tbl_isempty(vim.lsp.get_clients({ bufnr = bufnr, name = "efm" }))
end

local function can_format(bufnr)
	if vim.bo[bufnr].buftype ~= "" then
		return false
	end

	if not vim.bo[bufnr].modifiable then
		return false
	end

	if vim.api.nvim_buf_get_name(bufnr) == "" then
		return false
	end

	return true
end

local function format_opts(bufnr, async)
	if not can_format(bufnr) then
		return nil
	end

	local ft = vim.bo[bufnr].filetype

	-- Only prefer efm for JS/TS buffers.
	-- For Go and others, let conform run configured formatters first
	-- (e.g. goimports), then fall back to LSP.
	if js_ts_filetypes[ft] and has_efm(bufnr) then
		return {
			bufnr = bufnr,
			async = async,
			timeout_ms = 5000,
			lsp_format = "prefer",
			filter = function(client)
				return client.name == "efm"
			end,
		}
	end

	return {
		bufnr = bufnr,
		async = async,
		timeout_ms = js_ts_filetypes[ft] and 20000 or 10000,
		lsp_format = "fallback",
	}
end

conform.setup({
	formatters_by_ft = {
		javascript = { "eslint_d" },
		typescript = { "eslint_d" },
		javascriptreact = { "eslint_d" },
		typescriptreact = { "eslint_d" },
		lua = { "stylua" },
		python = { "isort", "black" },
		go = { "goimports" },
	},
	format_on_save = function(bufnr)
		return format_opts(bufnr, false)
	end,
	-- format_on_save = {
	-- 	lsp_fallback = true,
	-- 	async = false,
	-- 	timeout_ms = 10000,
	-- },
})

vim.keymap.set({ "n", "v" }, "<leader>fm", function()
	local opts = format_opts(0, true)
	if not opts then
		vim.notify("Format skipped: buffer is not a normal, modifiable, named file", vim.log.levels.WARN)
		return
	end

	local ok, err = pcall(conform.format, opts)
	if not ok then
		vim.notify("Format failed: " .. tostring(err), vim.log.levels.ERROR)
	end
end, { desc = "Format file or range (in visual mode)" })

-- vim.keymap.set({ "n", "v" }, "<leader>fm", function()
-- 	conform.format({
-- 		lsp_fallback = true,
-- 		async = true,
-- 	})
-- end, { desc = "Format file or range (in visual mode)" })
