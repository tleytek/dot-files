local M = {}

local defaults = {
	width = 120,
	height = 1,
	zindex = 50,
	keymap = "<leader>z",
}

local config = vim.deepcopy(defaults)

local state = {
	win = nil,
	bg_win = nil,
	bg_buf = nil,
	parent = nil,
	buf = nil,
	cursor = nil,
	group = nil,
	closing = false,
}

local function valid_win(win)
	return win ~= nil and vim.api.nvim_win_is_valid(win)
end

local function valid_buf(buf)
	return buf ~= nil and vim.api.nvim_buf_is_valid(buf)
end

local function round(num)
	return math.floor(num + 0.5)
end

local function editor_height()
	local height = vim.o.lines - vim.o.cmdheight
	if vim.o.laststatus == 3 then
		height = height - 1
	end
	return math.max(height, 1)
end

local function resolve_size(max, value)
	local resolved = max

	if type(value) == "function" then
		resolved = value()
	elseif value > 1 then
		resolved = value
	else
		resolved = max * value
	end

	return math.max(1, math.min(resolved, max))
end

local function layout(opts)
	local width = resolve_size(vim.o.columns, opts.width)
	local height = resolve_size(editor_height(), opts.height)

	return {
		width = round(width),
		height = round(height),
		col = round((vim.o.columns - width) / 2),
		row = round((editor_height() - height) / 2),
	}
end

local function clear_group()
	if state.group then
		pcall(vim.api.nvim_del_augroup_by_id, state.group)
		state.group = nil
	end
end

local function set_normal_background(win)
	if not valid_win(win) then
		return
	end

	pcall(vim.api.nvim_win_set_option, win, "winhighlight", "NormalFloat:Normal,EndOfBuffer:Normal")
	pcall(vim.api.nvim_win_set_option, win, "fillchars", "eob: ")
end

local function sync_parent_cursor()
	if not (valid_win(state.parent) and valid_buf(state.buf) and state.cursor) then
		return
	end

	if vim.api.nvim_win_get_buf(state.parent) == state.buf then
		pcall(vim.api.nvim_win_set_cursor, state.parent, state.cursor)
	end
end

local function cleanup(sync_cursor)
	clear_group()

	if sync_cursor then
		sync_parent_cursor()
	end

	if valid_win(state.bg_win) then
		pcall(vim.api.nvim_win_close, state.bg_win, true)
	end

	if valid_buf(state.bg_buf) then
		pcall(vim.api.nvim_buf_delete, state.bg_buf, { force = true })
	end

	state.win = nil
	state.bg_win = nil
	state.bg_buf = nil
	state.parent = nil
	state.buf = nil
	state.cursor = nil
	state.group = nil
	state.opts = nil
	state.closing = false
end

function M.is_open()
	return valid_win(state.win)
end

function M.recenter()
	if not M.is_open() then
		return
	end

	local current_layout = layout(state.opts or config)
	pcall(vim.api.nvim_win_set_config, state.win, vim.tbl_extend("force", { relative = "editor" }, current_layout))

	if valid_win(state.bg_win) then
		pcall(vim.api.nvim_win_set_config, state.bg_win, {
			relative = "editor",
			width = vim.o.columns,
			height = editor_height(),
			row = 0,
			col = 0,
		})
	end
end

function M.close()
	if not M.is_open() then
		cleanup(false)
		return
	end

	local parent = state.parent
	state.cursor = vim.api.nvim_win_get_cursor(state.win)
	state.closing = true

	pcall(vim.api.nvim_win_close, state.win, true)
	cleanup(true)

	if valid_win(parent) then
		pcall(vim.api.nvim_set_current_win, parent)
	end
end

function M.open(opts)
	if M.is_open() then
		return
	end

	opts = vim.tbl_deep_extend("force", {}, config, opts or {})
	state.opts = opts
	state.parent = vim.api.nvim_get_current_win()
	state.buf = vim.api.nvim_get_current_buf()
	state.cursor = vim.api.nvim_win_get_cursor(state.parent)
	state.closing = false

	state.bg_buf = vim.api.nvim_create_buf(false, true)
	pcall(vim.api.nvim_buf_set_option, state.bg_buf, "filetype", "center-buffer-bg")

	local ok, bg_win = pcall(vim.api.nvim_open_win, state.bg_buf, false, {
		relative = "editor",
		width = vim.o.columns,
		height = editor_height(),
		row = 0,
		col = 0,
		focusable = false,
		style = "minimal",
		border = "none",
		zindex = opts.zindex - 1,
	})

	if not ok then
		cleanup(false)
		vim.notify("Could not open centered buffer background", vim.log.levels.ERROR)
		return
	end

	state.bg_win = bg_win
	set_normal_background(state.bg_win)

	local win_opts = vim.tbl_extend("force", {
		relative = "editor",
		border = "none",
		zindex = opts.zindex,
	}, layout(opts))

	local win
	ok, win = pcall(vim.api.nvim_open_win, state.buf, true, win_opts)
	if not ok then
		cleanup(false)
		vim.notify("Could not open centered buffer", vim.log.levels.ERROR)
		return
	end

	state.win = win
	pcall(vim.api.nvim_win_set_cursor, state.win, state.cursor)
	vim.cmd("normal! zz")

	state.group = vim.api.nvim_create_augroup("MateusCenterBuffer", { clear = true })

	vim.api.nvim_create_autocmd("WinClosed", {
		group = state.group,
		pattern = tostring(state.win),
		callback = function()
			if state.closing then
				return
			end

			cleanup(true)
		end,
	})

	vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
		group = state.group,
		callback = function()
			if M.is_open() and vim.api.nvim_get_current_win() == state.win then
				state.cursor = vim.api.nvim_win_get_cursor(state.win)
			end
		end,
	})

	vim.api.nvim_create_autocmd("VimResized", {
		group = state.group,
		callback = M.recenter,
	})
end

function M.toggle(opts)
	if M.is_open() then
		M.close()
	else
		M.open(opts)
	end
end

function M.setup(opts)
	config = vim.tbl_deep_extend("force", {}, defaults, opts or {})

	vim.api.nvim_create_user_command("CenterBuffer", function(command)
		local width = tonumber(command.args)
		M.toggle(width and { width = width } or nil)
	end, {
		nargs = "?",
		desc = "Toggle a centered floating window for the current buffer",
	})

	vim.api.nvim_create_user_command("CenterBufferClose", M.close, {
		desc = "Close the centered buffer window",
	})

	if config.keymap then
		vim.keymap.set("n", config.keymap, M.toggle, { desc = "Toggle centered buffer" })
	end
end

return M
