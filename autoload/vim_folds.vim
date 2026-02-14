scriptencoding utf-8

let s:save_cpo = &cpoptions
set cpoptions&vim

" ---------------------------------------------------------------------------
" vim_folds#run  --  Full pipeline: preflight -> extract -> pick -> action
" ---------------------------------------------------------------------------
function! vim_folds#run(opts) abort
  " Preflight: Vim must be compiled with +folding
  if !has('folding')
    echohl WarningMsg
    echomsg '[vim-folds] This Vim was compiled without +folding support.'
    echohl None
    return
  endif

  " Respect the enabled flag
  if !get(g:, 'vim_folds_enabled', 1)
    return
  endif

  " Merge user opts with global defaults
  let l:opts = s:merge_defaults(a:opts)

  " Extract fold items
  let l:items = vim_folds#core#extract(l:opts)

  " Nothing found
  if empty(l:items)
    echohl WarningMsg
    echomsg '[vim-folds] No folds found.'
    echohl None
    return
  endif

  " Build action callback (curries opts into the callback)
  let l:Callback = function('s:action_callback', [l:opts])

  " Determine which picker to use
  let l:picker = get(l:opts, 'picker', 'auto')

  " Dispatch to the chosen picker
  if l:picker ==# 'fzf'
    call vim_folds#internal#picker#fzf(l:items, l:Callback)
  elseif l:picker ==# 'quickfix'
    call vim_folds#internal#picker#quickfix(l:items, l:Callback)
  elseif l:picker ==# 'loclist'
    call vim_folds#internal#picker#loclist(l:items, l:Callback)
  elseif l:picker ==# 'inputlist'
    call vim_folds#internal#picker#inputlist(l:items, l:Callback)
  elseif l:picker ==# 'auto'
    call vim_folds#internal#picker#auto(l:items, l:Callback)
  else
    echohl ErrorMsg
    echomsg '[vim-folds] Unknown picker: ' . l:picker
    echohl None
  endif
endfunction

" ---------------------------------------------------------------------------
" vim_folds#get  --  Return FoldItem list (no picker, no action)
" ---------------------------------------------------------------------------
function! vim_folds#get(opts) abort
  if !has('folding')
    return {'ok': v:false, 'items': [], 'error': 'no +folding'}
  endif

  let l:opts = s:merge_defaults(a:opts)
  let l:items = vim_folds#core#extract(l:opts)
  return {'ok': v:true, 'items': l:items, 'error': ''}
endfunction

" ---------------------------------------------------------------------------
" vim_folds#format  --  Format a single FoldItem for display
" ---------------------------------------------------------------------------
function! vim_folds#format(item, opts) abort
  return vim_folds#core#format_item(a:item.lnum, a:opts)
endfunction

" ---------------------------------------------------------------------------
" vim_folds#action  --  Execute the default action on a FoldItem
" ---------------------------------------------------------------------------
function! vim_folds#action(item, opts) abort
  let l:resolved = a:item

  " If item is a string (e.g. from fzf sink), resolve it back to a FoldItem
  if type(a:item) == v:t_string
    let l:resolved = s:resolve_string_item(a:item, a:opts)
    if empty(l:resolved)
      return
    endif
  endif

  call vim_folds#core#action(l:resolved, a:opts)
endfunction

" ===========================================================================
" Script-local helpers
" ===========================================================================

" ---------------------------------------------------------------------------
" s:action_callback  --  Callback adapter for pickers (receives curried opts)
"   Called as Callback(item) by pickers, expanded to core#action(item, opts)
" ---------------------------------------------------------------------------
function! s:action_callback(opts, item) abort
  call vim_folds#core#action(a:item, a:opts)
endfunction

" ---------------------------------------------------------------------------
" s:merge_defaults  --  Merge a user opts dict with global default values
" ---------------------------------------------------------------------------
function! s:merge_defaults(opts) abort
  let l:opts = copy(type(a:opts) == v:t_dict ? a:opts : {})

  if !has_key(l:opts, 'max_items')
    let l:opts.max_items = get(g:, 'vim_folds_max_items', 2000)
  endif

  if !has_key(l:opts, 'scope')
    let l:opts.scope = get(g:, 'vim_folds_scope', 'all')
  endif

  " g:vim_folds_cache=1 (default) means caching ON, so no_cache=0.
  " Invert: no_cache = !cache
  if !has_key(l:opts, 'no_cache')
    let l:opts.no_cache = !get(g:, 'vim_folds_cache', 1)
  endif

  if !has_key(l:opts, 'picker')
    let l:opts.picker = get(g:, 'vim_folds_picker', 'auto')
  endif

  if !has_key(l:opts, 'deep_scan')
    let l:opts.deep_scan = get(g:, 'vim_folds_deep_scan', 0)
  endif

  return l:opts
endfunction

" ---------------------------------------------------------------------------
" s:resolve_string_item  --  Parse a display string back into a FoldItem
" ---------------------------------------------------------------------------
function! s:resolve_string_item(str, opts) abort
  let l:match = matchstr(a:str, '^\s*\zs\d\+')
  if empty(l:match)
    echohl WarningMsg
    echomsg '[vim-folds] Could not parse selection: ' . a:str
    echohl None
    return {}
  endif

  let l:lnum = str2nr(l:match)

  let l:items = vim_folds#core#extract(s:merge_defaults(a:opts))
  for l:item in l:items
    if get(l:item, 'lnum', -1) == l:lnum
      return l:item
    endif
  endfor

  return {'lnum': l:lnum, 'level': 0, 'text': ''}
endfunction

let &cpoptions = s:save_cpo
unlet s:save_cpo
