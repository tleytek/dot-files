vim.pack.add({
	{ src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
})

require("nvim-treesitter").setup({})

local ensure_installed = {
	"javascript",
	"typescript",
	"rust",
	"c",
	"lua",
	"vim",
	"vimdoc",
	"query",
	"templ",
	"go",
	"php",
	"markdown",
	"markdown_inline",
}

local installed = require("nvim-treesitter").get_installed()
local missing = {}

for _, lang in ipairs(ensure_installed) do
	if not vim.tbl_contains(installed, lang) then
		table.insert(missing, lang)
	end
end

if #missing > 0 then
	require("nvim-treesitter").install(missing)
end

vim.api.nvim_create_autocmd("FileType", {
	callback = function(args)
		local lang = vim.treesitter.language.get_lang(args.match)

		if not lang or not vim.tbl_contains(require("nvim-treesitter").get_installed(), lang) then
			return
		end

		vim.treesitter.start(args.buf, lang)

		vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
	end,
})
