" Detect environment
if has('win32') || has('win64')
  let g:os = 'windows'
elseif has('unix')
  let uname = join(readfile('/proc/version'), ' ')
  if uname =~? 'Microsoft'
    let g:os = 'wsl'
  else
    let g:os = 'linux'
  endif
else
  let g:os = 'unknown'
endif

" Plugins Settings
"vim-plug
call plug#begin('~/.config/nvim/plugged')
Plug 'preservim/nerdtree', { 'on': 'NERDTreeToggle' } "NerdTree. On-demand loading
Plug 'catppuccin/nvim', { 'as': 'catppuccin' } " Theme catppuccin
Plug 'nvim-lualine/lualine.nvim' "lualine (for showing status line)
Plug 'dcampos/nvim-snippy' " nvim snipmate plugin
Plug 'honza/vim-snippets' " default snippets for snippy
Plug 'bruce30262/vim-snippets-custom' "My own custom vim-snippets
Plug 'Vimjas/vim-python-pep8-indent' "Python PEP8 indent
Plug 'roxma/vim-tmux-clipboard' "Tmux vim clipboard
call plug#end()

" General Settings
"Disable nvim changing cursor shape in Insert mode
set guicursor=
"tab and indent related settings
set shiftwidth=4 tabstop=4 expandtab autoindent smartindent
filetype plugin indent on "Detect file type, load their plugins and indent settings
syntax on
"wild mode (auto complete the vim cmd)
set wildmenu wildmode=list:longest,full
"utf-8 encoding ( http://vim.wikia.com/wiki/Working_with_Unicode )
if has("multi_byte")
  set encoding=utf-8
  setglobal fileencoding=utf-8
  set fileencodings=ucs-bom,utf-8,latin1
endif
"Misc
set nu hls cursorline noswapfile splitbelow splitright sidescroll=1

" Key mappings
":map   :noremap  :unmap     Normal, Visual, Select, Operator-pending
":nmap  :nnoremap :nunmap    Normal
":vmap  :vnoremap :vunmap    Visual and Select
":smap  :snoremap :sunmap    Select
":xmap  :xnoremap :xunmap    Visual
":omap  :onoremap :ounmap    Operator-pending
":map!  :noremap! :unmap!    Insert and Command-line
":imap  :inoremap :iunmap    Insert
":lmap  :lnoremap :lunmap    Insert, Command-line, Lang-Arg
":cmap  :cnoremap :cunmap    Command-line
":tmap  :tnoremap :tunmap    Terminal-Job

" Function keys
map <F2> :set spell!<CR><Bar>:echo "Spell check: " . strpart("OffOn", 3 * &spell, 3)<CR>
imap <F2> <esc>:set spell!<CR><Bar>:echo "Spell check: " . strpart("OffOn", 3 * &spell, 3)<CR>
nnoremap <silent> <F5> :NERDTreeToggle<CR>
nmap <F6> :set number! number?<cr>
nmap <F7> gT
nmap <F8> gt
nmap <silent> <F10> <esc>:set list! listchars=tab:>\ ,trail:-,eol:$<CR>
imap <silent> <F10> <esc>:set list! listchars=tab:>\ ,trail:-,eol:$<CR>
nmap <F12> mtgg=G`th 
imap <F12> <ESC><F12>

" snippy
imap <expr> <Tab> snippy#can_expand_or_advance() ? '<Plug>(snippy-expand-or-advance)' : '<Tab>'
imap <expr> <S-Tab> snippy#can_jump(-1) ? '<Plug>(snippy-previous)' : '<S-Tab>'
smap <expr> <Tab> snippy#can_jump(1) ? '<Plug>(snippy-next)' : '<Tab>'
smap <expr> <S-Tab> snippy#can_jump(-1) ? '<Plug>(snippy-previous)' : '<S-Tab>'
xmap <Tab> <Plug>(snippy-cut-text)

" Setup clipboard for Linux and WSL
if g:os ==# 'wsl'
  " For WSL use win32yank.exe
  " `winget install win32yank`, then open a new WSL shell. Should detect
  " win32yank.exe automatically.
  let g:clipboard = {
  \   'name': 'WslClipboard',
  \   'copy': {
  \      '+': ['win32yank.exe', '-i', '--crlf'],
  \      '*': ['win32yank.exe', '-i', '--crlf'],
  \   },
  \   'paste': {
  \      '+': ['win32yank.exe', '-o', '--lf'],
  \      '*': ['win32yank.exe', '-o', '--lf'],
  \   },
  \   'cache_enabled': 0,
  \ }
endif
" Key mapping for copy/paste/cut from system clipboard
map ,y "+y
map ,yy "+yy
map ,p "+p
map ,P "+P
map ,d "+d
map ,dd "+dd
map ,D "+D

" Misc
nnoremap ,s :w<CR>
nnoremap ,, :so $MYVIMRC<CR>

" Color & Theme Settings
colorscheme catppuccin " catppuccin, catppuccin-latte, catppuccin-frappe, catppuccin-macchiato, catppuccin-mocha

"spell check color setting
hi clear SpellBad
hi SpellBad term=underline cterm=underline ctermfg=red
"lualine settings
lua << END
require('lualine').setup({
  options = {
    icons_enabled = true,
      theme = "powerline",
      globalstatus = false,
      refresh = {
        statusline = 500,
        tabline = 500,
        winbar = 500,
    }
  }
})

vim.api.nvim_create_user_command('W', function()
  local fn, opt, uv = vim.fn, vim.bo, vim.uv
  local buf, path, tick = fn.bufnr(), fn.expand('%:p'), vim.b.changedtick
  assert(path ~= '' and opt.bt == '' and not opt.bin and (opt.fenc == '' or opt.fenc == 'utf-8'), 'Expected a UTF-8 file')
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  if (opt.eol or opt.fixeol) and (#lines > 1 or lines[1] ~= '' or fn.wordcount().bytes > 0) then
    lines[#lines + 1] = ''
  end
  local data = table.concat(lines, ({ unix = '\n', dos = '\r\n', mac = '\r' })[opt.ff])
  local fd, out = uv.pipe(), uv.new_pipe(false)
  out:open(fd.write)
  out:write((opt.bomb and '\239\187\191' or '') .. data, function() out:close() end)
  vim.cmd('botright 5new | startinsert')
  local term, pipe = fn.bufnr(), '/proc/' .. fn.getpid() .. '/fd/' .. fd.read
  local cmd = { 'sh', '-c', 'exec sudo tee -- "$1" <"$2" >/dev/null', 'sh', path, pipe }
  fn.jobstart(cmd, { term = true, on_exit = function(_, code)
    uv.fs_close(fd.read)
    if code ~= 0 then return end
    if fn.bufexists(term) == 1 then vim.cmd('bwipeout! ' .. term) end
    if fn.getbufvar(buf, 'changedtick') == tick and vim.api.nvim_buf_get_name(buf) == path then
      vim.bo[buf].modified = false
      vim.cmd('checktime ' .. buf)
    end
  end })
end, {})
END

" Custom command Settings
"vim-plug shortcuts
command! PU PlugUpdate | PlugUpgrade
command! PI PlugInstall
command! PC PlugClean

