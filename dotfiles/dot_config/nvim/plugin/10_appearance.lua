local pack = require("kaizen.pack")

local function detect_initial_mode()
  if vim.fn.has("mac") == 1 then
    local result = vim.system({ "/usr/bin/defaults", "read", "-g", "AppleInterfaceStyle" }):wait(200)
    if result.code == 0 then
      return result.stdout == "Dark\n" and "dark" or "light"
    end
    if result.code == 1 then
      return "light"
    end
  end
  return vim.o.background
end

local function set_appearance(mode)
  if vim.o.background == mode and vim.g.colors_name then
    return
  end
  local changed = vim.o.background ~= mode
  vim.o.background = mode
  vim.cmd.colorscheme("catppuccin")
  if changed and package.loaded["lualine"] then
    require("lualine").refresh({ force = true })
  end
end

pack.add("catppuccin/nvim")
require("catppuccin").setup({
  flavour = "auto",
  background = {
    light = "latte",
    dark = "mocha",
  },
  transparent_background = true,
  float = {
    transparent = true,
    solid = false,
  },
})

set_appearance(detect_initial_mode())

pack.add("tiagovla/tokyodark.nvim", {
  colorscheme = "tokyodark",
  after = pack.setup("tokyodark", { transparent_background = true }),
})

pack.add("olimorris/onedarkpro.nvim", {
  colorscheme = { "onedark", "onelight", "vaporwave" },
  cmd = "OneDarkPro",
  after = pack.setup("onedarkpro", {
    options = {
      transparency = true,
      lualine_transparency = true,
    },
  }),
})

local tokyonight = {
  style = "moon",
  light_style = "day",
  transparent = true,
  styles = {
    sidebars = "transparent",
    floats = "transparent",
  },
  on_highlights = function(hl, c)
    hl.FloatBorder = {
      fg = c.comment,
      bg = "NONE",
    }
    hl.BlinkCmpDocBorder = {
      fg = c.comment,
      bg = "NONE",
    }
    hl.BlinkCmpMenuBorder = {
      fg = c.comment,
      bg = "NONE",
    }
  end,
}

pack.add("folke/tokyonight.nvim", {
  colorscheme = { "tokyonight", "tokyonight-night", "tokyonight-storm", "tokyonight-day", "tokyonight-moon" },
  after = pack.setup("tokyonight", tokyonight),
})

pack.add("f-person/auto-dark-mode.nvim", {
  event = "DeferredUIEnter",
  after = pack.setup("auto-dark-mode", {
    update_interval = 1000,
    set_dark_mode = function()
      set_appearance("dark")
    end,
    set_light_mode = function()
      set_appearance("light")
    end,
  }),
})
