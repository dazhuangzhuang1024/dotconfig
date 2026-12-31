local ok, ts = pcall(require, 'nvim-treesitter')
if not ok then
    return
end

ts.setup({
    install_dir = vim.fn.stdpath('data') .. '/site',
})

local ensure_installed = {
    'bash', 'c', 'comment', 'cpp', 'diff', 'dockerfile',
    'git_rebase', 'gitattributes', 'gitcommit', 'gitignore',
    'go', 'gomod', 'html', 'json', 'llvm', 'lua', 'make',
    'markdown', 'markdown_inline', 'ocaml', 'pymanifest',
    'python', 'requirements', 'rust', 'scala', 'scheme',
    'toml', 'vim', 'vimdoc', 'xml', 'yaml',
}

local installed = {}
for _, lang in ipairs(ts.get_installed()) do
    installed[lang] = true
end
local missing = vim.tbl_filter(function(lang)
    return not installed[lang]
end, ensure_installed)
if #missing > 0 and vim.fn.executable('tree-sitter') == 1 then
    ts.install(missing)
end

local disabled_langs = {
    c = true,
    rust = true,
}

local function enable_ts_fold(buf)
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
        if not vim.wo[win].diff then
            vim.wo[win][0].foldmethod = 'expr'
            vim.wo[win][0].foldexpr = 'v:lua.vim.treesitter.foldexpr()'
        end
    end
end

local ts_group = vim.api.nvim_create_augroup('UserTreesitter', { clear = true })

vim.api.nvim_create_autocmd('FileType', {
    group = ts_group,
    callback = function(ev)
        local ft = vim.bo[ev.buf].filetype
        local lang = vim.treesitter.language.get_lang(ft) or ft
        if not lang or lang == '' then
            return
        end

        if not disabled_langs[lang] then
            if pcall(vim.treesitter.start, ev.buf, lang) then
                enable_ts_fold(ev.buf)
                vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
            end
        end
    end,
})

vim.api.nvim_create_autocmd('BufWinEnter', {
    group = ts_group,
    callback = function(ev)
        if vim.treesitter.highlighter.active[ev.buf] then
            enable_ts_fold(ev.buf)
        end
    end,
})
