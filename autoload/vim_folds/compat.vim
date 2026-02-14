scriptencoding utf-8

let s:save_cpo = &cpoptions
set cpoptions&vim

function! vim_folds#compat#has_nvim() abort
  return has('nvim')
endfunction

function! vim_folds#compat#notify(msg, level) abort
  if a:level ==# 'error'
    echohl ErrorMsg
    echom a:msg
    echohl None
  elseif a:level ==# 'warn'
    echohl WarningMsg
    echom a:msg
    echohl None
  else
    if vim_folds#compat#has_nvim() && exists('*nvim_notify')
      " nvim_notify level: 1=ERROR, 2=WARN, 3=INFO, 4=DEBUG
      call nvim_notify(a:msg, 3, {})
    else
      echom a:msg
    endif
  endif
endfunction

function! vim_folds#compat#win_execute(winid, cmd) abort
  if exists('*win_execute')
    call win_execute(a:winid, a:cmd)
  else
    let l:cur = win_getid()
    let l:winnr = win_id2win(a:winid)
    if l:winnr ==# 0
      return
    endif
    execute l:winnr . 'wincmd w'
    execute a:cmd
    let l:back = win_id2win(l:cur)
    if l:back !=# 0
      execute l:back . 'wincmd w'
    endif
  endif
endfunction

function! vim_folds#compat#win_eval(winid, expr) abort
  if a:winid ==# win_getid()
    return eval(a:expr)
  endif
  if exists('*win_execute')
    call win_execute(a:winid, 'let g:_vim_folds_tmp = ' . a:expr)
    let l:result = g:_vim_folds_tmp
    unlet! g:_vim_folds_tmp
    return l:result
  else
    let l:cur = win_getid()
    let l:winnr = win_id2win(a:winid)
    if l:winnr ==# 0
      return 0
    endif
    execute l:winnr . 'wincmd w'
    let l:result = eval(a:expr)
    let l:back = win_id2win(l:cur)
    if l:back !=# 0
      execute l:back . 'wincmd w'
    endif
    return l:result
  endif
endfunction

let &cpoptions = s:save_cpo
unlet s:save_cpo
