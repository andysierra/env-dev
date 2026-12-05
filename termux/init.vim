" neovim reutiliza la config de vim (~/.vimrc + ~/.vim). Variante Termux de linux-mint/nvim/init.vim.
" Portapapeles de Android vía Termux:API (clipboard=unnamedplus del .vimrc lo usa en y/p).
if executable('termux-clipboard-set')
  let g:clipboard = {
        \ 'name': 'termux',
        \ 'copy':  {'+': 'termux-clipboard-set', '*': 'termux-clipboard-set'},
        \ 'paste': {'+': 'termux-clipboard-get', '*': 'termux-clipboard-get'},
        \ 'cache_enabled': 0 }
endif
set runtimepath^=~/.vim runtimepath+=~/.vim/after
let &packpath=&runtimepath
source ~/.vimrc
