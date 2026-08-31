scriptencoding utf-8

let s:save_cpo = &cpoptions
set cpoptions&vim

" Auto-detect best available picker and use it.
" Priority: fzf -> quickfix (quickfix is always available in Vim)
function! vim_folds#internal#picker#auto(items, Callback) abort
  if vim_folds#deps#plugin#has_fzf()
    call vim_folds#internal#picker#fzf(a:items, a:Callback)
  else
    call vim_folds#internal#picker#quickfix(a:items, a:Callback)
  endif
endfunction

" Use fzf to select a fold.
function! vim_folds#internal#picker#fzf(items, Callback) abort
  if !vim_folds#deps#plugin#has_fzf()
    echohl WarningMsg
    echomsg '[vim-folds] fzf is not available'
    echohl None
    return
  endif

  let l:items = a:items
  let l:Callback = a:Callback
  let l:lines = []
  for l:item in l:items
    call add(l:lines, printf('%d:%d: %s', l:item.lnum, l:item.level, l:item.text))
  endfor

  let l:wrapped = vim_folds#deps#plugin#call('fzf#wrap', [{
        \ 'source': l:lines,
        \ 'sink': function('s:fzf_sink', [l:items, l:Callback]),
        \ 'options': '--prompt "Folds> "',
        \ }], {})
  if l:wrapped.ok
    call vim_folds#deps#plugin#call('fzf#run', [l:wrapped.value], {})
  endif
endfunction

function! s:fzf_sink(items, Callback, selection) abort
  let l:parts = split(a:selection, ':')
  if len(l:parts) < 2
    return
  endif
  let l:lnum = str2nr(l:parts[0])
  let l:level = str2nr(l:parts[1])
  for l:item in a:items
    if l:item.lnum ==# l:lnum && l:item.level ==# l:level
      call a:Callback(l:item)
      return
    endif
  endfor
endfunction

" Use quickfix list to display folds.
" Relies on Vim's built-in quickfix <CR> jump (no custom callback).
" @vimlint(EVL103, 1, a:Callback)
function! vim_folds#internal#picker#quickfix(items, Callback) abort
  let l:list = []
  for l:item in a:items
    call add(l:list, {
          \ 'bufnr': l:item.bufnr,
          \ 'lnum': l:item.lnum,
          \ 'text': printf('L%d %s', l:item.level, l:item.text),
          \ })
  endfor
  call setqflist(l:list, 'r')
  copen
endfunction
" @vimlint(EVL103, 0, a:Callback)

" Use location list to display folds.
" Relies on Vim's built-in location list <CR> jump (no custom callback).
" @vimlint(EVL103, 1, a:Callback)
function! vim_folds#internal#picker#loclist(items, Callback) abort
  let l:list = []
  for l:item in a:items
    call add(l:list, {
          \ 'bufnr': l:item.bufnr,
          \ 'lnum': l:item.lnum,
          \ 'text': printf('L%d %s', l:item.level, l:item.text),
          \ })
  endfor
  call setloclist(0, l:list, 'r')
  lopen
endfunction
" @vimlint(EVL103, 0, a:Callback)

" Use inputlist() as fallback picker.
function! vim_folds#internal#picker#inputlist(items, Callback) abort
  " inputlist() waits for a keypress, and there is nobody to press one when
  " there is no terminal attached -- a headless Neovim blocks here until it
  " is killed.  Nothing to pick from means nothing to call back with.
  if !has('ttyin')
    return
  endif

  let l:list = ['Select fold:']
  let l:idx = 0
  for l:item in a:items
    let l:idx += 1
    call add(l:list, printf('%d. L%d [%d] %s', l:idx, l:item.lnum, l:item.level, l:item.text))
  endfor

  let l:choice = inputlist(l:list)
  if l:choice > 0 && l:choice <= len(a:items)
    call a:Callback(a:items[l:choice - 1])
  endif
endfunction

let &cpoptions = s:save_cpo
unlet s:save_cpo
