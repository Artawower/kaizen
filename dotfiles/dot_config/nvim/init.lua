vim.loader.enable()

vim.g.mapleader = " "
vim.g.loaded_python3_provider = 0

local pack = require("kaizen.pack")
pack.add("lumen-oss/lz.n")
pack.add("nvim-lua/plenary.nvim")
