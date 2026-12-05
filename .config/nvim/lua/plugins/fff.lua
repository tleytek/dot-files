vim.api.nvim_create_autocmd("PackChanged", {
  callback = function(ev)
    local spec = ev.data.spec or {}
    local name = spec.name or ""
    local kind = ev.data.kind

    if (name == "fff" or name == "fff.nvim") and (kind == "install" or kind == "update") then
      if not ev.data.active then
        vim.cmd.packadd(name)
      end

      require("fff.download").download_or_build_binary()
    end
  end,
})

vim.pack.add({
  { src = "https://github.com/dmtrKovalenko/fff" },
})

require("fff").setup({
  lazy_sync = true,
  layout = {
    width = 0.95,
    height = 0.9,
    preview_position = "bottom",
    preview_size = 0.5,
    flex = nil,
  },
  preview = {
    line_numbers = true,
  },
})

vim.keymap.set("n", "<leader>ff", function()
  require("fff").find_files()
end, { desc = "FFF find files" })

vim.keymap.set("n", "<leader>fg", function()
  require("fff").live_grep()
end, { desc = "FFF live grep" })

local function selected_text()
  local start_pos = vim.fn.getpos("'<")
  local end_pos = vim.fn.getpos("'>")
  local start_line, start_col = start_pos[2], start_pos[3]
  local end_line, end_col = end_pos[2], end_pos[3]

  if start_line > end_line or (start_line == end_line and start_col > end_col) then
    start_line, end_line = end_line, start_line
    start_col, end_col = end_col, start_col
  end

  local lines = vim.fn.getline(start_line, end_line)
  if #lines == 0 then
    return ""
  end

  if vim.fn.visualmode() ~= "V" then
    lines[#lines] = string.sub(lines[#lines], 1, end_col)
    lines[1] = string.sub(lines[1], start_col)
  end

  return vim.trim(table.concat(lines, " "))
end

vim.keymap.set("n", "<leader>fw", function()
  require("fff").live_grep({ query = vim.fn.expand("<cword>") })
end, { desc = "FFF grep word" })

vim.keymap.set("x", "<leader>fw", function()
  require("fff").live_grep({ query = selected_text() })
end, { desc = "FFF grep selection" })

vim.keymap.set("n", "<leader>fW", function()
  require("fff").live_grep({ query = vim.fn.expand("<cWORD>") })
end, { desc = "FFF grep WORD" })

vim.keymap.set("n", "<leader>fz", function()
  require("fff").live_grep({ grep = { modes = { "fuzzy", "plain" } } })
end, { desc = "FFF fuzzy grep" })

vim.keymap.set("n", "<leader>fr", function()
  require("fff").scan_files()
end, { desc = "FFF rescan files" })

vim.keymap.set("n", "<leader>fh", "<cmd>FFFHealth<CR>", { desc = "FFF health" })
