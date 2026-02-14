scriptencoding utf-8

let s:save_cpo = &cpoptions
set cpoptions&vim

" Main entry for :Folds command.
function! vim_folds#command#run() abort
  call vim_folds#run({})
endfunction

" Entry for :FoldsFzf command.
function! vim_folds#command#run_fzf() abort
  call vim_folds#run({'picker': 'fzf'})
endfunction

" Entry for :FoldsQf command.
function! vim_folds#command#run_qf() abort
  call vim_folds#run({'picker': 'quickfix'})
endfunction

" Entry for :FoldsLoc command.
function! vim_folds#command#run_loc() abort
  call vim_folds#run({'picker': 'loclist'})
endfunction

" Entry for :FoldsList command.
function! vim_folds#command#run_list() abort
  call vim_folds#run({'picker': 'inputlist'})
endfunction

let &cpoptions = s:save_cpo
unlet s:save_cpo
