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

let &cpoptions = s:save_cpo
unlet s:save_cpo
