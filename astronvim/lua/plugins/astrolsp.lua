local function original(name)
  local file = vim.api.nvim_get_runtime_file("lsp/" .. name .. ".lua", false)[1]
  return file and dofile(file) or {}
end

local function uses_native_ts(bufnr)
  local root = vim.fs.root(bufnr, { "package-lock.json", "yarn.lock", "pnpm-lock.yaml", "bun.lockb", "bun.lock" })
  if not root then return false end
  local f = io.open(vim.fs.joinpath(root, "node_modules/typescript/package.json"))
  if not f then return false end
  local ok, pkg = pcall(vim.json.decode, f:read "*a")
  f:close()
  local version = ok and pkg.version and vim.version.parse(pkg.version)
  return version ~= nil and version.major >= 7
end

---@type LazySpec
return {
  "AstroNvim/astrolsp",
  ---@type AstroLSPOpts
  opts = {
    features = {
      codelens = true,
      inlay_hints = false,
      semantic_tokens = true,
    },
    formatting = {
      format_on_save = {
        enabled = true,
      },
      disabled = {
        "ts_ls",
        "tsc",
      },
      timeout_ms = 1000,
    },
    servers = {
      "helm_ls",
      "ruff",
      "pyright",
      "taplo",
      "clangd",
      "lua_ls",
      "bashls",
      "svelte",
      "ts_ls",
      "tsc",
      "emmet_ls",
      "tailwindcss",
      "yamlls",
      "buf_ls",
      "cssls",
      "expert",
      "nixd",
      "astro",
      -- "terraformls",
      "zls",
      "dockerls",
      "rust_analyzer",
      "just",
      "gopls",
    },
    ---@diagnostic disable: missing-fields
    config = {
      ts_ls = {
        root_dir = function(bufnr, on_dir)
          if uses_native_ts(bufnr) then return end
          original("ts_ls").root_dir(bufnr, on_dir)
        end,
      },
      tsc = {
        cmd = function(dispatchers, config)
          local bin = vim.fs.joinpath(config.root_dir, "node_modules/.bin/tsc")
          return vim.lsp.rpc.start({ bin, "--lsp", "--stdio" }, dispatchers)
        end,
        root_dir = function(bufnr, on_dir)
          if not uses_native_ts(bufnr) then return end
          original("tsc").root_dir(bufnr, on_dir)
        end,
      },
      clangd = {
        filetypes = { "c", "cpp", "objc", "objcpp", "cuda", "hpp" },
      },
      pyright = {
        settings = {
          pyright = {
            disableOrganizeImports = true,
          },
        },
      },
      html = {
        filetypes = { "html", "edge" },
      },
      emmet_ls = {
        filetypes = {
          "css",
          "eruby",
          "html",
          "javascript",
          "javascriptreact",
          "less",
          "sass",
          "scss",
          "svelte",
          "pug",
          "typescriptreact",
          "vue",
          "edge",
        },
      },
      cssls = {
        settings = {
          css = {
            lint = {
              unknownAtRules = "ignore",
            },
          },
        },
      },
      expert = {
        cmd = { "expert", "--stdio" },
        root_markers = { "mix.exs", ".git" },
        filetypes = { "elixir", "eelixir", "heex" },
        settings = {},
      },
      tailwindcss = {
        settings = {
          tailwindCSS = {
            includeLanguages = {
              elixir = "html-eex",
              eelixir = "html-eex",
              heex = "html-eex",
            },
          },
        },
      },
    },
    autocmds = {
      lsp_codelens_refresh = {
        cond = "textDocument/codeLens",
        {
          event = { "InsertLeave", "BufEnter" },
          desc = "Refresh codelens (buffer)",
          callback = function(args)
            if require("astrolsp").config.features.codelens then vim.lsp.codelens.refresh { bufnr = args.buf } end
          end,
        },
      },
    },
    mappings = {
      n = {
        gD = {
          function() vim.lsp.buf.declaration() end,
          desc = "Declaration of current symbol",
          cond = "textDocument/declaration",
        },
        ["<Leader>uY"] = {
          function() require("astrolsp.toggles").buffer_semantic_tokens() end,
          desc = "Toggle LSP semantic highlight (buffer)",
          cond = function(client)
            return client.supports_method "textDocument/semanticTokens/full" and vim.lsp.semantic_tokens ~= nil
          end,
        },
      },
    },
  },
}
