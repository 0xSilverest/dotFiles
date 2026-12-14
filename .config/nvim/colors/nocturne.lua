vim.cmd.highlight("clear")
if vim.g.syntax_on then
  vim.cmd.syntax("reset")
end

vim.o.termguicolors = true
vim.o.background = "dark"
vim.g.colors_name = "nocturne"

require("nocturne").setup()
