local M = {}

local ns = vim.api.nvim_create_namespace("mateus_inline_ask")
local default_question = "What is this doing and how does it fit into this file/project?"
local last_answer = nil

local config = {
	model = "sonnet",
	max_width = 96,
	context_lines = 40,
}

local function find_git_root(dir)
	if not dir or dir == "" then
		return nil
	end

	local result = vim.system({ "git", "-C", dir, "rev-parse", "--show-toplevel" }, { text = true }):wait()

	if result.code == 0 and result.stdout then
		return vim.trim(result.stdout)
	end

	return nil
end

local function git_root(bufnr)
	local file = vim.api.nvim_buf_get_name(bufnr)
	local file_dir = file ~= "" and vim.fn.fnamemodify(file, ":h") or nil
	local cwd = vim.fn.getcwd()

	return find_git_root(file_dir) or find_git_root(cwd) or cwd
end

local function wrap_line(text, width)
	if #text <= width then
		return { text }
	end

	local wrapped = {}
	local remaining = text

	while #remaining > width do
		local split_at = remaining:sub(1, width):match("^.*()%s+")

		if not split_at or split_at <= 1 then
			split_at = width
		end

		table.insert(wrapped, vim.trim(remaining:sub(1, split_at)))
		remaining = vim.trim(remaining:sub(split_at + 1))
	end

	if #remaining > 0 then
		table.insert(wrapped, remaining)
	end

	return wrapped
end

local function build_virt_lines(header, body, hl_group)
	local width = math.min(config.max_width, math.max(50, vim.api.nvim_win_get_width(0) - 10))
	local border_hl = "FloatBorder"
	local virt_lines = {}

	table.insert(virt_lines, {
		{ "  ┌─ " .. header .. " ", border_hl },
	})

	for raw_line in vim.gsplit(body, "\n", { plain = true }) do
		for _, line in ipairs(wrap_line(raw_line, width)) do
			table.insert(virt_lines, {
				{ "  │ ", border_hl },
				{ line, hl_group },
			})
		end
	end

	table.insert(virt_lines, {
		{ "  └─ (<leader>c? clear, <leader>f? float)", border_hl },
	})

	return virt_lines
end

local function render_inline(bufnr, end_line, header, body, hl_group)
	if not vim.api.nvim_buf_is_valid(bufnr) then
		return
	end

	vim.api.nvim_buf_clear_namespace(bufnr, ns, 0, -1)

	local line_count = vim.api.nvim_buf_line_count(bufnr)
	local target_row = math.min(end_line, line_count) - 1

	vim.api.nvim_buf_set_extmark(bufnr, ns, math.max(0, target_row), 0, {
		virt_lines = build_virt_lines(header, body, hl_group),
		virt_lines_above = false,
	})
end

local function get_selection_range(is_visual)
	if not is_visual then
		local row = vim.api.nvim_win_get_cursor(0)[1]
		return row, row
	end

	local start_pos = vim.fn.getpos("v")
	local end_pos = vim.fn.getpos(".")
	local start_line = math.min(start_pos[2], end_pos[2])
	local end_line = math.max(start_pos[2], end_pos[2])

	return start_line, end_line
end

local function format_numbered_lines(lines, first_line)
	local out = {}

	for idx, line in ipairs(lines) do
		table.insert(out, string.format("%d: %s", first_line + idx - 1, line))
	end

	return table.concat(out, "\n")
end

function M.clear(bufnr)
	vim.api.nvim_buf_clear_namespace(bufnr or 0, ns, 0, -1)
end

function M.open_float()
	if not last_answer then
		vim.notify("No inline answer yet", vim.log.levels.INFO)
		return
	end

	local lines = vim.split(last_answer, "\n", { plain = true })
	vim.lsp.util.open_floating_preview(lines, "markdown", {
		border = "rounded",
		max_width = config.max_width,
		max_height = 30,
		focus_id = "mateus_inline_ask",
	})
end

function M.ask(is_visual)
	local bufnr = vim.api.nvim_get_current_buf()
	local start_line, end_line = get_selection_range(is_visual)

	if is_visual then
		local esc = vim.api.nvim_replace_termcodes("<Esc>", true, false, true)
		vim.api.nvim_feedkeys(esc, "nx", false)
	end

	local file_path = vim.api.nvim_buf_get_name(bufnr)
	local root = git_root(bufnr)
	local rel_path = file_path ~= "" and vim.fn.fnamemodify(file_path, ":.") or "[unnamed]"
	local filetype = vim.bo[bufnr].filetype

	local total_lines = vim.api.nvim_buf_line_count(bufnr)
	local ctx_start = math.max(1, start_line - config.context_lines)
	local ctx_end = math.min(total_lines, end_line + config.context_lines)

	local selected_lines = vim.api.nvim_buf_get_lines(bufnr, start_line - 1, end_line, false)
	local context_lines = vim.api.nvim_buf_get_lines(bufnr, ctx_start - 1, ctx_end, false)

	vim.ui.input({ prompt = 'Ask (Enter = "What is this doing?"): ' }, function(input)
		if input == nil then
			return
		end

		local question = vim.trim(input)
		if question == "" then
			question = default_question
		end

		render_inline(bufnr, end_line, "asking (" .. config.model .. ")", "thinking...", "Comment")

		local prompt = table.concat({
			"Answer the user's question about the selected lines from their editor.",
			"Rules:",
			"- Keep it concise (4 to 8 short lines max).",
			"- Plain language, no filler, no em dashes.",
			"- Never guess or speculate about functions, types, or env vars defined outside the snippet.",
			"- Always use Read, Grep, or Glob in the repository to verify real definitions and callers before answering, and cite file:line.",
			"",
			string.format("Repo root: %s", root),
			string.format("File: %s (filetype: %s)", rel_path, filetype ~= "" and filetype or "text"),
			string.format("Selected lines: %d-%d", start_line, end_line),
			"Question: " .. question,
			"",
			"Selected snippet:",
			format_numbered_lines(selected_lines, start_line),
			"",
			string.format("Surrounding file context (lines %d-%d):", ctx_start, ctx_end),
			format_numbered_lines(context_lines, ctx_start),
		}, "\n")

		local cmd = {
			"claude",
			"-p",
			"--no-session-persistence",
			"--model",
			config.model,
			"--tools",
			"Read,Grep,Glob",
			"--allowedTools",
			"Read,Grep,Glob",
		}

		vim.system(cmd, {
			text = true,
			stdin = prompt,
			cwd = root,
		}, function(result)
			vim.schedule(function()
				if result.code == 0 and result.stdout and vim.trim(result.stdout) ~= "" then
					local answer = vim.trim(result.stdout)
					last_answer = answer
					render_inline(bufnr, end_line, question, answer, "DiagnosticInfo")
				else
					local err = vim.trim((result.stderr or "") ~= "" and result.stderr or "claude returned an error")
					render_inline(bufnr, end_line, "error", err, "DiagnosticError")
				end
			end)
		end)
	end)
end

function M.setup(opts)
	config = vim.tbl_extend("force", config, opts or {})

	vim.keymap.set("n", "<leader>?", function()
		M.ask(false)
	end, { desc = "Ask AI inline about current line" })

	vim.keymap.set("x", "<leader>?", function()
		M.ask(true)
	end, { desc = "Ask AI inline about selection" })

	vim.keymap.set("n", "<leader>c?", function()
		M.clear(0)
	end, { desc = "Clear inline AI answers" })

	vim.keymap.set("n", "<leader>f?", function()
		M.open_float()
	end, { desc = "Open last inline AI answer in float" })

	vim.api.nvim_create_user_command("InlineAskClear", function()
		M.clear(0)
	end, {})
end

return M
