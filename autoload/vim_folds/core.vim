scriptencoding utf-8

let s:save_cpo = &cpoptions
set cpoptions&vim

" vim_folds#core#extract({opts}) abort
"   Extract fold items from the specified window.
"
"   opts.winid      (Number, optional)  - target window, default: current
"   opts.max_items  (Number, default: 2000) - max folds to return
"   opts.scope      (String, 'all'|'toplevel', default: 'all')
"   opts.recompute  (Bool, default: v:false) - execute zx before extraction
"   opts.no_cache   (Bool, default: v:false) - skip cache lookup/store
"   opts.deep_scan  (Bool, default: v:false) - use zM-based complete scan
"
"   Returns a List of FoldItem dicts.
function! vim_folds#core#extract(opts) abort
  " ------- guard: folding feature -----------------------------------------
  if !has('folding')
    echohl WarningMsg
    echomsg '[vim-folds] +folding feature is not available'
    echohl None
    return []
  endif

  " ------- resolve options -------------------------------------------------
  let l:winid     = get(a:opts, 'winid', win_getid())
  let l:max_items = get(a:opts, 'max_items', 2000)
  let l:scope     = get(a:opts, 'scope', 'all')
  let l:recompute = get(a:opts, 'recompute', v:false)
  let l:no_cache  = get(a:opts, 'no_cache', v:false)
  let l:deep_scan = get(a:opts, 'deep_scan', v:false)

  let l:bufnr = winbufnr(l:winid)
  if l:bufnr ==# -1
    echohl WarningMsg
    echomsg '[vim-folds] invalid winid: ' . l:winid
    echohl None
    return []
  endif

  " ------- recompute folds if requested ------------------------------------
  if l:recompute
    call vim_folds#winref#execute(l:winid, 'normal! zx')
  endif

  " ------- collect fold method & window state -------------------------------
  let l:tick       = getbufvar(l:bufnr, 'changedtick', -1)
  let l:foldmethod = vim_folds#winref#eval(l:winid, '&foldmethod', {'default': ''})
  let l:foldlevel  = vim_folds#winref#eval(l:winid, '&foldlevel', {'default': 0})
  let l:is_diff    = vim_folds#winref#eval(l:winid, '&diff', {'default': 0})

  " ------- cache check -----------------------------------------------------
  if !l:no_cache
    let l:cached = vim_folds#internal#cache#get(l:bufnr, l:tick, l:foldmethod, l:foldlevel)
    if !empty(l:cached)
      if l:scope ==# 'toplevel'
        return filter(copy(l:cached), 'v:val.level == 1')
      endif
      return l:cached
    endif
  endif

  " ------- diff warning ----------------------------------------------------
  if l:foldmethod ==# 'diff' && !l:is_diff
    echohl WarningMsg
    echomsg '[vim-folds] foldmethod is "diff" but diff mode is not active'
    echohl None
  endif

  " ------- scan folds -------------------------------------------------------
  let l:items = s:scan_folds(l:winid, l:bufnr, l:foldmethod, l:max_items, l:deep_scan)

  " ------- store cache ----------------------------------------------------
  if !l:no_cache
    call vim_folds#internal#cache#set(l:bufnr, l:tick, l:items, l:foldmethod, l:foldlevel)
  endif

  " ------- scope filter ---------------------------------------------------
  if l:scope ==# 'toplevel'
    return filter(copy(l:items), 'v:val.level == 1')
  endif

  return l:items
endfunction

" vim_folds#core#format_item({lnum}, {opts}) abort
"   Format fold text for display.
"
"   Priority:
"     1. g:vim_folds_formatter Funcref (user override)
"     2. foldtextresult(lnum) - non-empty only when fold is closed
"     3. getline(lnum) trimmed
"     4. printf('[fold] %d', lnum)
function! vim_folds#core#format_item(lnum, opts) abort
  " user override
  if exists('g:vim_folds_formatter') && type(g:vim_folds_formatter) == v:t_func
    return call(g:vim_folds_formatter, [a:lnum, a:opts])
  endif

  " foldtextresult (non-empty only when fold at lnum is closed)
  let l:ftr = foldtextresult(a:lnum)
  if l:ftr !=# ''
    return l:ftr
  endif

  " trimmed line content
  let l:line = getline(a:lnum)
  if exists('*trim')
    let l:line = trim(l:line)
  else
    let l:line = substitute(l:line, '^\s*\(.\{-}\)\s*$', '\1', '')
  endif
  if l:line !=# ''
    return l:line
  endif

  " fallback
  return printf('[fold] %d', a:lnum)
endfunction

" vim_folds#core#action({item}, {opts}) abort
"   Jump to fold item.
"
"   opts.open_method  (String, optional) - 'split', 'vsplit', or 'tab'
function! vim_folds#core#action(item, opts) abort
  let l:open_method = get(a:opts, 'open_method', '')

  if l:open_method ==# 'split'
    execute 'split'
  elseif l:open_method ==# 'vsplit'
    execute 'vsplit'
  elseif l:open_method ==# 'tab'
    execute 'tabnew'
  endif

  " Jump to the fold line, make visible, and center
  call cursor(a:item.lnum, 1)
  normal! zv
  normal! zz
endfunction

" ---------------------------------------------------------------------------
"  Internal: fold scanning
"
"  Default (side-effect-free):
"    Uses foldlevel() transitions and foldclosed() to detect fold boundaries
"    without modifying fold state. May miss consecutive same-level folds
"    that have no level-0 gap between them (e.g. adjacent marker folds).
"
"  Deep scan (opt-in via deep_scan=1):
"    Closes all folds (zM), walks line-by-line detecting fold boundaries,
"    then opens one level at a time. Complete enumeration but temporarily
"    modifies fold state. Top-level closed folds are saved and re-closed
"    after scanning; nested fold state may not be fully restored.
" ---------------------------------------------------------------------------

" Window-switching wrapper
function! s:scan_folds(winid, bufnr, method, max_items, deep) abort
  if a:winid ==# win_getid()
    return s:do_scan(a:bufnr, a:method, a:max_items, a:deep)
  endif

  " Switch to target window, scan, switch back
  let l:cur = win_getid()
  let l:winnr = win_id2win(a:winid)
  if l:winnr ==# 0
    return []
  endif
  execute l:winnr . 'wincmd w'
  let l:result = s:do_scan(a:bufnr, a:method, a:max_items, a:deep)
  let l:back = win_id2win(l:cur)
  if l:back !=# 0
    execute l:back . 'wincmd w'
  endif
  return l:result
endfunction

function! s:do_scan(bufnr, method, max_items, deep) abort
  if a:deep
    return s:scan_folds_deep(a:bufnr, a:method, a:max_items)
  endif
  return s:scan_folds_level(a:bufnr, a:method, a:max_items)
endfunction

" ---------------------------------------------------------------------------
"  Default scan: foldlevel transitions + foldclosed detection
"  (side-effect-free)
" ---------------------------------------------------------------------------
function! s:scan_folds_level(bufnr, method, max_items) abort
  let l:items = []
  let l:max = line('$')

  " Check foldenable; if off, no folds to find
  if !&l:foldenable
    return []
  endif

  let l:prev_level = 0
  let l:lnum = 1
  while l:lnum <= l:max && len(l:items) < a:max_items
    " Check for closed fold first (always accurate, side-effect-free)
    let l:fc = foldclosed(l:lnum)
    if l:fc ==# l:lnum
      let l:level = foldlevel(l:lnum)
      let l:fce = foldclosedend(l:lnum)
      call add(l:items, {
            \ 'winid':    win_getid(),
            \ 'bufnr':    a:bufnr,
            \ 'lnum':     l:lnum,
            \ 'level':    l:level,
            \ 'end_lnum': l:fce,
            \ 'text':     vim_folds#core#format_item(l:lnum, {}),
            \ 'method':   a:method,
            \ 'closed':   v:true,
            \ })
      let l:prev_level = l:level
      " Skip past closed fold region (inner folds are hidden)
      let l:lnum = l:fce + 1
      continue
    endif

    " For open folds: detect by foldlevel increase
    let l:level = foldlevel(l:lnum)
    if l:level > 0 && l:level > l:prev_level
      call add(l:items, {
            \ 'winid':    win_getid(),
            \ 'bufnr':    a:bufnr,
            \ 'lnum':     l:lnum,
            \ 'level':    l:level,
            \ 'end_lnum': -1,
            \ 'text':     vim_folds#core#format_item(l:lnum, {}),
            \ 'method':   a:method,
            \ 'closed':   v:false,
            \ })
    endif
    let l:prev_level = l:level
    let l:lnum += 1
  endwhile

  return l:items
endfunction

" ---------------------------------------------------------------------------
"  Deep scan: zM-based complete enumeration (has side effects)
" ---------------------------------------------------------------------------
function! s:scan_folds_deep(bufnr, method, max_items) abort
  let l:items = []
  let l:save = winsaveview()
  let l:max = line('$')

  " Check foldenable; if off, no folds to find
  if !&l:foldenable
    return []
  endif

  " Save which folds were originally closed (top-level visible only)
  let l:orig_closed = s:get_closed_folds(l:max)

  " Close all folds to expose fold boundaries via foldclosed()
  silent! normal! zM

  " Walk lines: foldclosed(lnum)==lnum means fold starts here
  let l:lnum = 1
  let l:warned = 0
  while l:lnum <= l:max
    if len(l:items) >= a:max_items
      if !l:warned
        echohl WarningMsg
        echomsg printf('[vim-folds] max_items (%d) reached; results truncated', a:max_items)
        echohl None
        let l:warned = 1
      endif
      break
    endif

    if foldclosed(l:lnum) ==# l:lnum
      let l:lvl = foldlevel(l:lnum)
      let l:end_ln = foldclosedend(l:lnum)

      let l:item = {
            \ 'winid':    win_getid(),
            \ 'bufnr':    a:bufnr,
            \ 'lnum':     l:lnum,
            \ 'level':    l:lvl,
            \ 'end_lnum': l:end_ln,
            \ 'text':     vim_folds#core#format_item(l:lnum, {}),
            \ 'method':   a:method,
            \ 'closed':   s:was_originally_closed(l:orig_closed, l:lnum),
            \ }
      call add(l:items, l:item)

      " Open ONE level to reveal nested folds
      let l:before = foldclosed(l:lnum)
      try
        execute l:lnum . 'foldopen'
      catch
      endtry
      " Safety: if fold didn't open, skip past it to avoid infinite loop
      if foldclosed(l:lnum) ==# l:before
        let l:lnum = l:end_ln + 1
      endif
      " Otherwise, don't advance: re-check lnum for inner folds
    else
      let l:lnum += 1
    endif
  endwhile

  " Restore fold state
  call s:restore_fold_state(l:orig_closed)
  call winrestview(l:save)

  return l:items
endfunction

" ---------------------------------------------------------------------------
"  Fold state save/restore helpers (used by deep scan only)
" ---------------------------------------------------------------------------

" Record which fold-start lines were closed in the current state.
function! s:get_closed_folds(max) abort
  let l:closed = []
  let l:lnum = 1
  while l:lnum <= a:max
    if foldclosed(l:lnum) ==# l:lnum
      call add(l:closed, l:lnum)
      let l:lnum = foldclosedend(l:lnum) + 1
    else
      let l:lnum += 1
    endif
  endwhile
  return l:closed
endfunction

function! s:was_originally_closed(orig_closed, lnum) abort
  for l:cl in a:orig_closed
    if l:cl ==# a:lnum
      return v:true
    endif
  endfor
  return v:false
endfunction

" Restore fold state: open all, then re-close what was originally closed.
function! s:restore_fold_state(orig_closed) abort
  silent! normal! zR
  for l:lnum in a:orig_closed
    try
      execute l:lnum . 'foldclose'
    catch
    endtry
  endfor
endfunction

let &cpoptions = s:save_cpo
unlet s:save_cpo
