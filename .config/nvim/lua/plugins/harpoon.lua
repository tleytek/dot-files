vim.pack.add({
	{ src = "https://github.com/nvim-lua/plenary.nvim" },
	{ src = "https://github.com/ThePrimeagen/harpoon", version = "harpoon2" },
})

require("harpoon"):setup()

vim.keymap.set("n", "<leader>a", function()
	require("harpoon"):list():add()
end)
vim.keymap.set("n", "<C-e>", function()
	require("harpoon").ui:toggle_quick_menu(require("harpoon"):list())
end)

vim.keymap.set("n", "<C-h>", function()
	require("harpoon"):list():select(1)
end)
vim.keymap.set("n", "<C-t>", function()
	require("harpoon"):list():select(2)
end)
vim.keymap.set("n", "<C-s>", function()
	require("harpoon"):list():select(3)
end)
vim.keymap.set("n", "<C-n>", function()
	require("harpoon"):list():select(4)
end)

vim.keymap.set("n", "<C-S-P>", function()
	require("harpoon"):list():prev()
end)
vim.keymap.set("n", "<C-S-N>", function()
	require("harpoon"):list():next()
end)
