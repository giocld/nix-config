vim.g.rustaceanvim = {
  tools = {
    executor = require("rustaceanvim.executors").toggleterm,
    -- rustaceanvim otherwise forces `cargo clippy --no-deps` on save; in
    -- workspaces that set dep opt-level (crypt: 3) that rebuilds the whole
    -- dependency graph through LLVM and swaps the machine.
    enable_clippy = false,
    inlay_hints = {
      auto = true,
    },
  },
  server = {
    default_settings = {
      ["rust-analyzer"] = {
        -- rust-analyzer's own analysis still reports diagnostics.
        checkOnSave = false,
        -- To keep on-save checks, match the project CI instead of clippy's
        -- default profile:
        -- check = {
        --   command = "clippy",
        --   extraArgs = { "--no-deps", "--config", 'profile.dev.package."*".opt-level=0' },
        --   extraEnv = { CARGO_BUILD_JOBS = "4" },
        -- },
      },
    },
  },
}

vim.api.nvim_create_autocmd("FileType", {
  pattern = "rust",
  callback = function()
    vim.keymap.set("n", "<leader>rr", function() vim.cmd.RustLsp("run") end, { desc = "Run Rust code" })
    vim.keymap.set("n", "<leader>rt", function() vim.cmd.RustLsp("testables") end, { desc = "Run Rust tests" })
  end,
})
