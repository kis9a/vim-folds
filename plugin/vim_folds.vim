scriptencoding utf-8

if exists('g:loaded_vim_folds')
  finish
endif
let g:loaded_vim_folds = 1

let s:save_cpo = &cpoptions
set cpoptions&vim

" Default options
if !exists('g:vim_folds_enabled')
  let g:vim_folds_enabled = 1
endif

" Default max items for fold extraction (performance guard)
if !exists('g:vim_folds_max_items')
  let g:vim_folds_max_items = 2000
endif

" Default scope: 'all' or 'toplevel'
if !exists('g:vim_folds_scope')
  let g:vim_folds_scope = 'all'
endif

" Default cache enabled
if !exists('g:vim_folds_cache')
  let g:vim_folds_cache = 1
endif

" Default picker: 'auto', 'fzf', 'quickfix', 'loclist', 'inputlist'
if !exists('g:vim_folds_picker')
  let g:vim_folds_picker = 'auto'
endif

" Use deep scan (zM-based complete enumeration, has side effects)
if !exists('g:vim_folds_deep_scan')
  let g:vim_folds_deep_scan = 0
endif

" Commands
command! -nargs=0 Folds     call vim_folds#command#run()
command! -nargs=0 FoldsFzf  call vim_folds#command#run_fzf()
command! -nargs=0 FoldsQf   call vim_folds#command#run_qf()
command! -nargs=0 FoldsLoc  call vim_folds#command#run_loc()
command! -nargs=0 FoldsList call vim_folds#command#run_list()

let &cpoptions = s:save_cpo
unlet s:save_cpo
