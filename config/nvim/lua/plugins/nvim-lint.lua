---@type LazySpec
return {
  {
    "mfussenegger/nvim-lint",
    event = { "BufReadPost", "BufNewFile" },
    config = function()
      local lint = require("lint")

      local severities = {
        error = vim.diagnostic.severity.ERROR,
        warn = vim.diagnostic.severity.WARN,
        info = vim.diagnostic.severity.INFO,
      }

      lint.linters.arbitre = {
        cmd = "arbitre",
        stdin = true,
        args = {
          "--format",
          "json",
          "--stdin-filename",
          function()
            return vim.api.nvim_buf_get_name(0)
          end,
          "-",
        },
        ignore_exitcode = true,
        parser = function(output)
          if output == "" then
            return {}
          end
          return vim.tbl_map(function(item)
            return {
              lnum = item.line - 1,
              end_lnum = item.line - 1,
              col = item.column - 1,
              end_col = item.end_column,
              severity = severities[item.severity],
              source = "arbitre",
              code = item.id,
              message = item.message,
            }
          end, vim.json.decode(output))
        end,
      }

      local function lint_buffer()
        lint.try_lint(nil, { ignore_errors = true })

        -- GitHub Actions workflow and action files have plain "yaml" filetype,
        -- so trigger arbitre by path instead of filetype
        local path = vim.api.nvim_buf_get_name(0)
        if path:match("%.github/workflows/") or path:match("/action%.ya?ml$") then
          lint.try_lint("arbitre")
        end
      end

      -- FileType (not BufReadPost) so linters resolve after filetype detection
      vim.api.nvim_create_autocmd({ "FileType", "BufWritePost", "InsertLeave" }, {
        group = vim.api.nvim_create_augroup("nvim-lint", { clear = true }),
        callback = lint_buffer,
      })

      -- The event that lazy-loaded this plugin has already fired for the
      -- current buffer, so lint it once after filetype detection settles
      vim.schedule(lint_buffer)
    end,
  },
}
