-- DevOps: Docker, Docker Compose, Kubernetes, Helm, Terraform, Ansible, GitHub Actions
-- Language servers, schemas, linters, formatters, syntax and <leader>o shortcuts.
-- Drop-in file: delete it to remove everything DevOps-related.

-- Mason packages (installed automatically in the background)
local mason_packages = {
  "dockerfile-language-server",      -- dockerls
  "docker-compose-language-service", -- docker_compose_language_service
  "terraform-ls",                    -- terraformls
  "helm-ls",                         -- helm_ls
  "ansible-language-server",         -- ansiblels
  "yaml-language-server",            -- yamlls (Kubernetes / CI schemas)
  "hadolint",                        -- Dockerfile linter
  "tflint",                          -- Terraform linter
  "actionlint",                      -- GitHub Actions linter
}

local parsers = {
  "dockerfile", "hcl", "terraform", "helm", "yaml", "json", "ini", "groovy",
  "gitignore", "git_config", "jsonnet", "nginx", "gotmpl", "ssh_config", "properties",
}

-- Folders whose YAML files are treated as Kubernetes manifests (schema validation + completion)
local k8s_globs = {
  "k8s/**/*.yaml", "k8s/**/*.yml", "kubernetes/**/*.yaml", "kubernetes/**/*.yml",
  "manifests/**/*.yaml", "manifests/**/*.yml", "deploy/**/*.yaml", "deploy/**/*.yml",
  "kustomize/**/*.yaml", "overlays/**/*.yaml", "base/**/*.yaml", "*.k8s.yaml", "*.k8s.yml",
}

-------------------------------------------------------------------------------- helpers
local function need(bin)
  if vim.fn.executable(bin) == 1 then return true end
  vim.notify(("'%s' is not installed"):format(bin), vim.log.levels.WARN, { title = "DevOps" })
  return false
end

local function float(cmd)
  if not need(cmd) then return end
  Snacks.terminal(cmd, { win = { position = "float", width = 0.92, height = 0.9, border = "rounded" } })
end

local function run(cmd, cwd)
  if not need(cmd[1]) then return end
  vim.cmd("silent! wall")
  Snacks.terminal(cmd, { cwd = cwd or vim.fn.expand("%:p:h"), auto_close = false, win = { position = "bottom", height = 0.35 } })
end

local function file() return vim.fn.expand("%:p") end
local function dir() return vim.fn.expand("%:p:h") end

local function kube_switch(kind)
  if not need("kubectl") then return end
  local list_cmd = kind == "context" and { "kubectl", "config", "get-contexts", "-o", "name" }
    or { "kubectl", "get", "namespaces", "-o", "jsonpath={.items[*].metadata.name}" }
  vim.system(list_cmd, { text = true }, function(res)
    vim.schedule(function()
      if res.code ~= 0 then return vim.notify(res.stderr, vim.log.levels.ERROR, { title = "kubectl" }) end
      local items = vim.split(vim.trim(res.stdout), "%s+")
      vim.ui.select(items, { prompt = "Kubernetes " .. kind }, function(choice)
        if not choice then return end
        local set = kind == "context" and { "kubectl", "config", "use-context", choice }
          or { "kubectl", "config", "set-context", "--current", "--namespace=" .. choice }
        local r = vim.system(set, { text = true }):wait()
        vim.notify(r.code == 0 and (kind .. " → " .. choice) or r.stderr, r.code == 0 and vim.log.levels.INFO or vim.log.levels.ERROR, { title = "kubectl" })
      end)
    end)
  end)
end

local function helm_template()
  if not need("helm") then return end
  local root = vim.fs.root(0, "Chart.yaml")
  if not root then return vim.notify("No Chart.yaml found above this file", vim.log.levels.WARN, { title = "Helm" }) end
  vim.system({ "helm", "template", root }, { text = true }, function(res)
    vim.schedule(function()
      vim.cmd("vnew")
      vim.bo.buftype, vim.bo.bufhidden, vim.bo.filetype = "nofile", "wipe", "yaml"
      local out = res.code == 0 and res.stdout or res.stderr
      vim.api.nvim_buf_set_lines(0, 0, -1, false, vim.split(out, "\n"))
    end)
  end)
end

-- Replace the visual selection with base64-encoded / decoded text (Kubernetes Secrets)
local function b64(decode)
  vim.cmd('noautocmd normal! "zy')
  local s = vim.fn.getreg("z")
  local ok, out = pcall(decode and vim.base64.decode or vim.base64.encode, vim.trim(s))
  if not ok then return vim.notify("Not valid base64", vim.log.levels.ERROR) end
  vim.fn.setreg("z", out)
  vim.cmd('noautocmd normal! gv"zp')
end

-------------------------------------------------------------------------------- spec
return {
  {
    "b0o/SchemaStore.nvim",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = { "neovim/nvim-lspconfig" }, -- core LSP setup runs first

    init = function()
      -- Filetype detection for DevOps files
      vim.filetype.add({
        filename = {
          ["docker-compose.yml"] = "yaml.docker-compose", ["docker-compose.yaml"] = "yaml.docker-compose",
          ["compose.yml"] = "yaml.docker-compose", ["compose.yaml"] = "yaml.docker-compose",
          ["Jenkinsfile"] = "groovy", [".terraformrc"] = "hcl", ["terraform.rc"] = "hcl",
        },
        extension = { tf = "terraform", tpl = "helm", hcl = "hcl", nomad = "hcl", tofu = "terraform" },
        pattern = {
          ["docker%-compose%..*%.ya?ml"] = "yaml.docker-compose",
          ["compose%..*%.ya?ml"] = "yaml.docker-compose",
          [".*/templates/.*%.ya?ml"] = function(path) -- Helm chart templates
            if vim.fs.root(path, "Chart.yaml") then return "helm" end
          end,
          [".*/values.*%.ya?ml"] = function(path) -- Helm values files
            if vim.fs.root(path, "Chart.yaml") then return "yaml.helm-values" end
          end,
          [".*/playbooks?/.*%.ya?ml"] = "yaml.ansible",
          [".*/roles/.*/tasks/.*%.ya?ml"] = "yaml.ansible",
          [".*/roles/.*/handlers/.*%.ya?ml"] = "yaml.ansible",
          [".*/playbook.*%.ya?ml"] = "yaml.ansible",
          [".*/site%.ya?ml"] = "yaml.ansible",
          ["%.env%..*"] = "sh",
        },
      })

      -- Compound filetypes use the yaml / terraform parsers
      vim.treesitter.language.register("yaml", { "yaml.docker-compose", "yaml.ansible", "yaml.helm-values", "yaml.gitlab" })
      vim.treesitter.language.register("terraform", { "terraform-vars" })

      -- Linters (run on open and save, only when installed)
      vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
        group = vim.api.nvim_create_augroup("user_devops_lint", { clear = true }),
        callback = function(ev)
          local ok, lint = pcall(require, "lint")
          if not ok then return end
          local ft, path = vim.bo[ev.buf].filetype, ev.file
          local linter = (ft == "dockerfile" and "hadolint")
            or (ft == "terraform" and "tflint")
            or (path:match("/%.github/workflows/.*%.ya?ml$") and "actionlint")
          if linter and vim.fn.executable(linter) == 1 then lint.try_lint(linter) end
        end,
      })

      -- Install extra Treesitter parsers once the editor is up
      vim.api.nvim_create_autocmd("User", {
        pattern = "VeryLazy",
        once = true,
        callback = function()
          pcall(function() require("nvim-treesitter").install(parsers) end)
          pcall(function() require("which-key").add({ { "<leader>o", group = "devops" } }) end)
        end,
      })

      -- <leader>o  DevOps shortcuts
      local map = function(lhs, fn, desc, mode) vim.keymap.set(mode or "n", lhs, fn, { desc = desc }) end
      map("<leader>ok", function() float("k9s") end, "k9s (Kubernetes UI)")
      map("<leader>od", function() float("lazydocker") end, "lazydocker (Docker UI)")
      map("<leader>oc", function() kube_switch("context") end, "Switch kube context")
      map("<leader>on", function() kube_switch("namespace") end, "Switch kube namespace")
      map("<leader>oa", function() run({ "kubectl", "apply", "-f", file() }) end, "kubectl apply this file")
      map("<leader>oD", function() run({ "kubectl", "diff", "-f", file() }) end, "kubectl diff this file")
      map("<leader>ox", function() run({ "kubectl", "delete", "-f", file() }) end, "kubectl delete this file")
      map("<leader>oh", helm_template, "Helm template chart")
      map("<leader>oH", function() run({ "helm", "lint", vim.fs.root(0, "Chart.yaml") or dir() }) end, "Helm lint chart")
      map("<leader>oi", function() run({ "terraform", "init" }) end, "Terraform init")
      map("<leader>ov", function() run({ "terraform", "validate" }) end, "Terraform validate")
      map("<leader>op", function() run({ "terraform", "plan" }) end, "Terraform plan")
      map("<leader>oA", function() run({ "terraform", "apply" }) end, "Terraform apply (asks to confirm)")
      map("<leader>ou", function() run({ "docker", "compose", "-f", file(), "up", "-d" }) end, "Compose up (this file)")
      map("<leader>oU", function() run({ "docker", "compose", "-f", file(), "down" }) end, "Compose down (this file)")
      map("<leader>ob", function()
        vim.ui.input({ prompt = "Image tag: ", default = vim.fn.fnamemodify(vim.fn.getcwd(), ":t") .. ":dev" }, function(tag)
          if tag and tag ~= "" then run({ "docker", "build", "-f", file(), "-t", tag, "." }, vim.fn.getcwd()) end
        end)
      end, "Docker build this Dockerfile")
      map("<leader>oe", function() b64(false) end, "Base64 encode selection", "x")
      map("<leader>oE", function() b64(true) end, "Base64 decode selection", "x")
    end,

    config = function()
      -- YAML: SchemaStore (GitHub Actions, GitLab CI, compose, Chart.yaml, kustomization…) + Kubernetes
      vim.lsp.config("yamlls", {
        before_init = function(_, cfg)
          local schemas = require("schemastore").yaml.schemas()
          schemas.kubernetes = k8s_globs
          cfg.settings.yaml = vim.tbl_deep_extend("force", cfg.settings.yaml or {}, { schemas = schemas })
        end,
        settings = {
          redhat = { telemetry = { enabled = false } },
          yaml = {
            keyOrdering = false,
            format = { enable = false }, -- prettierd formats YAML
            validate = true,
            schemaStore = { enable = false, url = "" }, -- use SchemaStore.nvim instead
          },
        },
      })

      -- JSON: SchemaStore (package.json, tsconfig, .eslintrc, renovate…)
      vim.lsp.config("jsonls", {
        before_init = function(_, cfg)
          cfg.settings.json = vim.tbl_deep_extend("force", cfg.settings.json or {},
            { schemas = require("schemastore").json.schemas(), validate = { enable = true } })
        end,
      })

      vim.lsp.config("helm_ls", {
        settings = { ["helm-ls"] = { yamlls = { path = "yaml-language-server" } } },
      })

      vim.lsp.config("ansiblels", {
        settings = { ansible = { validation = { lint = { enabled = true } } } },
      })

      -- Install missing packages; mason-lspconfig enables each server as it finishes
      local registry = require("mason-registry")
      registry.refresh(function()
        for _, name in ipairs(mason_packages) do
          local ok, pkg = pcall(registry.get_package, name)
          if ok and not pkg:is_installed() then
            pcall(function() if not pkg:is_installing() then pkg:install() end end)
          end
        end
      end)
    end,
  },

  -- Terraform formatting (falls back to terraform-ls if the terraform CLI isn't installed)
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        terraform = { "terraform_fmt" },
        ["terraform-vars"] = { "terraform_fmt" },
      },
    },
  },
}
