-- ESLint diagnostics only; formatting is handled elsewhere.
return {
  filetypes = {
    "javascript",
    "javascriptreact",
    "typescript",
    "typescriptreact",
    "vue",
  },
  settings = {
    validate = "on",
    run = "onType",
    format = false,
  },
}
