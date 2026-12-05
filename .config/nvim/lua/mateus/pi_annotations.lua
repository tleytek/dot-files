local M = {}

local annotation_pattern = "PI_FIX|PI_QUESTION|PI_NOTE"

local function git_root()
	local result = vim.fn.systemlist({ "git", "rev-parse", "--show-toplevel" })
	if vim.v.shell_error == 0 then
		return result[1]
	end

	return vim.fn.getcwd()
end

local function state_path()
	local result = vim.fn.systemlist({ "git", "rev-parse", "--git-path", "pi.nvim.json" })
	if vim.v.shell_error == 0 then
		return git_root() .. "/" .. result[1]
	end

	return vim.fn.getcwd() .. "/.pi.nvim.json"
end

local function load_state()
	local path = state_path()
	if vim.fn.filereadable(path) == 0 then
		return {}
	end

	return vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
end

local function save_state(state)
	vim.fn.writefile({ vim.json.encode(state) }, state_path())
end

local function shell_output(command)
	local result = vim.system(command, { text = true, cwd = git_root() }):wait()
	return vim.trim(result.stdout or "")
end

local function comment_text(text)
	local commentstring = vim.bo.commentstring

	if commentstring == "" then
		commentstring = "// %s"
	end

	return commentstring:format(text)
end

function M.attach(session_id)
	if session_id == "" then
		vim.ui.input({ prompt = "Pi session id: " }, function(input)
			if input and input ~= "" then
				M.attach(input)
			end
		end)
		return
	end

	save_state({ session_id = session_id })
	vim.notify("Attached Pi session " .. session_id)
end

function M.annotate(kind, text)
	local function insert_annotation(annotation)
		local line = vim.api.nvim_win_get_cursor(0)[1]
		vim.api.nvim_buf_set_lines(0, line - 1, line - 1, false, { comment_text(kind .. ": " .. annotation) })
	end

	if text == "" then
		vim.ui.input({ prompt = kind .. ": " }, function(input)
			if input and input ~= "" then
				insert_annotation(input)
			end
		end)
		return
	end

	insert_annotation(text)
end

function M.list()
	local result = vim.system({ "rg", "--vimgrep", annotation_pattern, "." }, { text = true, cwd = git_root() }):wait()
	local items = {}

	for line in vim.gsplit(result.stdout or "", "\n", { plain = true, trimempty = true }) do
		local filename, lnum, col, text = line:match("^([^:]+):(%d+):(%d+):(.*)$")
		table.insert(items, {
			filename = git_root() .. "/" .. filename,
			lnum = tonumber(lnum),
			col = tonumber(col),
			text = text,
		})
	end

	vim.fn.setqflist(items, "r")
	vim.cmd("copen")
end

function M.send()
	local state = load_state()

	if not state.session_id then
		vim.notify("Run :PiAttach <session-id> first", vim.log.levels.ERROR)
		return
	end

	local annotations = shell_output({ "rg", "-n", "-C", "4", annotation_pattern, "." })
	local diff = shell_output({ "git", "diff", "--", "." })

	local prompt = table.concat({
		"I reviewed your previous changes and left inline annotations in the codebase.",
		"Fix the issues marked by PI_FIX / PI_QUESTION / PI_NOTE, then remove the resolved annotation comments.",
		"Keep unrelated code unchanged.",
		"",
		"Annotations with context:",
		"```",
		annotations,
		"```",
		"",
		"Current git diff:",
		"```diff",
		diff,
		"```",
	}, "\n")

	vim.notify("Sending annotations to Pi session " .. state.session_id .. "...")

	vim.system({ "pi", "--session", state.session_id, "--print" }, {
		text = true,
		stdin = prompt,
		cwd = git_root(),
	}, function(result)
		vim.schedule(function()
			if result.code == 0 then
				vim.notify("Pi finished annotation pass")
				vim.cmd("new")
				vim.bo.buftype = "nofile"
				vim.bo.bufhidden = "wipe"
				vim.api.nvim_buf_set_lines(0, 0, -1, false, vim.split(result.stdout, "\n"))
			else
				vim.notify(result.stderr, vim.log.levels.ERROR)
			end
		end)
	end)
end

function M.setup()
	vim.api.nvim_create_user_command("PiAttach", function(opts)
		M.attach(opts.args)
	end, { nargs = "?" })

	vim.api.nvim_create_user_command("PiAnnotate", function(opts)
		M.annotate("PI_FIX", opts.args)
	end, { nargs = "*" })

	vim.api.nvim_create_user_command("PiFix", function(opts)
		M.annotate("PI_FIX", opts.args)
	end, { nargs = "*" })

	vim.api.nvim_create_user_command("PiQuestion", function(opts)
		M.annotate("PI_QUESTION", opts.args)
	end, { nargs = "*" })

	vim.api.nvim_create_user_command("PiNote", function(opts)
		M.annotate("PI_NOTE", opts.args)
	end, { nargs = "*" })

	vim.api.nvim_create_user_command("PiAnnotations", M.list, {})
	vim.api.nvim_create_user_command("PiSendAnnotations", M.send, {})

	vim.keymap.set("n", "<leader>pA", ":PiAnnotate ", { desc = "Pi annotate fix" })
	vim.keymap.set("n", "<leader>pQ", ":PiQuestion ", { desc = "Pi annotate question" })
	vim.keymap.set("n", "<leader>pN", ":PiNote ", { desc = "Pi annotate note" })
	vim.keymap.set("n", "<leader>pS", M.send, { desc = "Pi send annotations" })
end

return M
