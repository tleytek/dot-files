vim.pack.add({
	{ src = "https://git.sr.ht/~foosoft/argonaut.nvim" },
})

require("argonaut").setup({
	by_filetype = {
		go = { comma_last = true },
	},
})

local function safe_argonaut_reflow(toggle)
	local ok, result = pcall(require("argonaut").reflow, toggle)
	if not ok then
		vim.notify("Argonaut failed: " .. tostring(result), vim.log.levels.ERROR)
		return
	end

	if result == false then
		vim.notify("Argonaut: no argument list found at cursor", vim.log.levels.WARN)
	end
end

vim.keymap.set("n", "<leader>rw", function()
	safe_argonaut_reflow(true)
end, { desc = "Argonaut wrap/unwrap args" })
vim.keymap.set("n", "<leader>rr", function()
	safe_argonaut_reflow(false)
end, { desc = "Argonaut reflow args" })

vim.keymap.set({ "x", "o" }, "iA", "<cmd>ArgonautObject inner<CR>", { desc = "Inner argument" })
vim.keymap.set({ "x", "o" }, "aA", "<cmd>ArgonautObject outer<CR>", { desc = "Outer argument" })

vim.keymap.set("n", "<leader>rn", "<cmd>ArgonautObject next<CR>", { desc = "Argonaut next argument" })
vim.keymap.set("n", "<leader>rp", "<cmd>ArgonautObject previous<CR>", { desc = "Argonaut previous argument" })
vim.keymap.set("n", "<leader>rb", "<cmd>ArgonautObject beginning<CR>", { desc = "Argonaut argument beginning" })
vim.keymap.set("n", "<leader>re", "<cmd>ArgonautObject end<CR>", { desc = "Argonaut argument end" })
