let s:suite = themis#suite('vim_folds_core')
let s:assert = themis#helper('assert')

function! s:suite.before_each() abort
  " Avoid "Press ENTER" prompts from echomsg in headless mode
  set cmdheight=10
  " Create a fresh buffer with marker folds for testing
  enew!
  setlocal foldmethod=marker
  call setline(1, [
        \ '# Section 1 {{{',
        \ 'content 1',
        \ '}}}',
        \ '# Section 2 {{{',
        \ '## Sub 2.1 {{{',
        \ 'content 2.1',
        \ '}}}',
        \ 'content 2',
        \ '}}}',
        \ '# Section 3 {{{',
        \ 'content 3',
        \ '}}}',
        \ ])
  " Ensure folds are computed
  normal! zR
endfunction

function! s:suite.after_each() abort
  bwipeout!
endfunction

" ===========================================================================
"  Default scan (side-effect-free, foldlevel transitions)
" ===========================================================================

" Test: default extract returns list of FoldItem dicts
function! s:suite.test_extract_returns_list() abort
  let items = vim_folds#core#extract({'no_cache': v:true})
  call s:assert.is_list(items)
  call s:assert.true(len(items) > 0)
endfunction

" Test: each item has required keys
function! s:suite.test_extract_item_has_required_keys() abort
  let items = vim_folds#core#extract({'no_cache': v:true})
  for item in items
    call s:assert.true(has_key(item, 'winid'))
    call s:assert.true(has_key(item, 'bufnr'))
    call s:assert.true(has_key(item, 'lnum'))
    call s:assert.true(has_key(item, 'level'))
    call s:assert.true(has_key(item, 'text'))
    call s:assert.true(has_key(item, 'method'))
  endfor
endfunction

" Test: default scan (open folds) detects foldlevel transitions
"   With all folds open, level-based scan detects: Section 1 (L1, 0->1)
"   and Sub 2.1 (L5, 1->2). Consecutive same-level folds are missed.
function! s:suite.test_default_scan_open_folds() abort
  let items = vim_folds#core#extract({'no_cache': v:true})
  call s:assert.equals(len(items), 2)
  call s:assert.equals(items[0].lnum, 1)
  call s:assert.equals(items[0].level, 1)
  call s:assert.equals(items[1].lnum, 5)
  call s:assert.equals(items[1].level, 2)
endfunction

" Test: default scan finds closed folds accurately
function! s:suite.test_default_scan_closed_folds() abort
  normal! zM
  let items = vim_folds#core#extract({'no_cache': v:true})
  " When all folds are closed, foldclosed() detects top-level folds
  call s:assert.true(len(items) >= 3)
  call s:assert.equals(items[0].lnum, 1)
  call s:assert.true(items[0].closed)
endfunction

" Test: default scan has no side effects on fold state
function! s:suite.test_default_scan_no_side_effects() abort
  " Open all folds, record state
  normal! zR
  " Close Section 1 only
  1foldclose
  let before_closed = foldclosed(1)
  let before_open = foldclosed(4)
  " Extract (default, side-effect-free)
  call vim_folds#core#extract({'no_cache': v:true})
  " Verify fold state is unchanged
  call s:assert.equals(foldclosed(1), before_closed)
  call s:assert.equals(foldclosed(4), before_open)
endfunction

" Test: method is 'marker'
function! s:suite.test_extract_method_is_marker() abort
  let items = vim_folds#core#extract({'no_cache': v:true})
  call s:assert.equals(items[0].method, 'marker')
endfunction

" ===========================================================================
"  Deep scan (zM-based complete enumeration)
" ===========================================================================

" Test: deep_scan finds all 4 marker folds
function! s:suite.test_deep_scan_marker_fold_count() abort
  let items = vim_folds#core#extract({'deep_scan': v:true, 'no_cache': v:true})
  " Should find: Section 1 (L1), Section 2 (L4), Sub 2.1 (L5), Section 3 (L10)
  call s:assert.equals(len(items), 4)
endfunction

" Test: deep_scan fold levels are correct
function! s:suite.test_deep_scan_fold_levels() abort
  let items = vim_folds#core#extract({'deep_scan': v:true, 'no_cache': v:true})
  " Section 1: level 1, Section 2: level 1, Sub 2.1: level 2, Section 3: level 1
  call s:assert.equals(items[0].level, 1)
  call s:assert.equals(items[1].level, 1)
  call s:assert.equals(items[2].level, 2)
  call s:assert.equals(items[3].level, 1)
endfunction

" Test: deep_scan fold lnum positions are correct
function! s:suite.test_deep_scan_fold_lnums() abort
  let items = vim_folds#core#extract({'deep_scan': v:true, 'no_cache': v:true})
  call s:assert.equals(items[0].lnum, 1)
  call s:assert.equals(items[1].lnum, 4)
  call s:assert.equals(items[2].lnum, 5)
  call s:assert.equals(items[3].lnum, 10)
endfunction

" Test: deep_scan toplevel scope filters correctly
function! s:suite.test_deep_scan_toplevel_scope() abort
  let items = vim_folds#core#extract({'scope': 'toplevel', 'deep_scan': v:true, 'no_cache': v:true})
  call s:assert.equals(len(items), 3)
  for item in items
    call s:assert.equals(item.level, 1)
  endfor
endfunction

" Test: max_items truncation
function! s:suite.test_extract_max_items() abort
  silent let items = vim_folds#core#extract({'max_items': 2, 'deep_scan': v:true, 'no_cache': v:true})
  call s:assert.equals(len(items), 2)
endfunction

" ===========================================================================
"  Format
" ===========================================================================

" Test: format_item returns non-empty string
function! s:suite.test_format_item() abort
  let text = vim_folds#core#format_item(1, {})
  call s:assert.is_string(text)
  call s:assert.true(len(text) > 0)
endfunction

" Test: format_item fallback for empty line
function! s:suite.test_format_item_fallback() abort
  " Add an empty line with a fold
  enew!
  setlocal foldmethod=marker
  call setline(1, ['{{{', '}}}'])
  normal! zR
  let text = vim_folds#core#format_item(1, {})
  call s:assert.is_string(text)
  call s:assert.true(len(text) > 0)
  bwipeout!
endfunction

" ===========================================================================
"  Cache
" ===========================================================================

" Test: cache stores and retrieves items
function! s:suite.test_cache_basic() abort
  let bufnr = bufnr('%')
  let tick = getbufvar(bufnr, 'changedtick')
  let items = [{'lnum': 1, 'level': 1, 'text': 'test'}]

  call vim_folds#internal#cache#set(bufnr, tick, items)
  let cached = vim_folds#internal#cache#get(bufnr, tick)
  call s:assert.equals(len(cached), 1)
  call s:assert.equals(cached[0].lnum, 1)
endfunction

" Test: cache miss on different changedtick
function! s:suite.test_cache_miss_on_tick_change() abort
  let bufnr = bufnr('%')
  let tick = getbufvar(bufnr, 'changedtick')
  let items = [{'lnum': 1, 'level': 1, 'text': 'test'}]

  call vim_folds#internal#cache#set(bufnr, tick, items)
  let cached = vim_folds#internal#cache#get(bufnr, tick + 1)
  call s:assert.equals(len(cached), 0)
endfunction

" Test: cache clear
function! s:suite.test_cache_clear() abort
  let bufnr = bufnr('%')
  let tick = getbufvar(bufnr, 'changedtick')
  call vim_folds#internal#cache#set(bufnr, tick, [{'lnum': 1}])
  call vim_folds#internal#cache#clear()
  let cached = vim_folds#internal#cache#get(bufnr, tick)
  call s:assert.equals(len(cached), 0)
endfunction

" Test: cache returns deep copy (mutation safety)
function! s:suite.test_cache_deepcopy() abort
  let bufnr = bufnr('%')
  let tick = getbufvar(bufnr, 'changedtick')
  let items = [{'lnum': 1, 'level': 1, 'text': 'test'}]

  call vim_folds#internal#cache#set(bufnr, tick, items)
  let cached1 = vim_folds#internal#cache#get(bufnr, tick)
  let cached1[0].lnum = 999
  let cached2 = vim_folds#internal#cache#get(bufnr, tick)
  " cached2 should be unaffected by mutation of cached1
  call s:assert.equals(cached2[0].lnum, 1)
endfunction

" Test: cache invalidates on foldmethod change
function! s:suite.test_cache_foldmethod_invalidation() abort
  let bufnr = bufnr('%')
  let tick = getbufvar(bufnr, 'changedtick')
  let items = [{'lnum': 1, 'level': 1, 'text': 'test'}]

  call vim_folds#internal#cache#set(bufnr, tick, items, 'marker', 0)
  " Same tick but different foldmethod -> miss
  let cached = vim_folds#internal#cache#get(bufnr, tick, 'indent', 0)
  call s:assert.equals(len(cached), 0)
  " Same tick and same foldmethod -> hit
  let cached = vim_folds#internal#cache#get(bufnr, tick, 'marker', 0)
  call s:assert.equals(len(cached), 1)
endfunction

" ===========================================================================
"  Public API
" ===========================================================================

" Test: vim_folds#get returns expected structure
function! s:suite.test_get_returns_dict() abort
  let result = vim_folds#get({})
  call s:assert.true(has_key(result, 'ok'))
  call s:assert.true(has_key(result, 'items'))
  call s:assert.true(has_key(result, 'error'))
  call s:assert.true(result.ok)
  call s:assert.is_list(result.items)
endfunction

" Test: vim_folds#format delegates to core#format_item
function! s:suite.test_format_delegates() abort
  let item = {'lnum': 1, 'level': 1, 'text': 'test'}
  let text = vim_folds#format(item, {})
  call s:assert.is_string(text)
  call s:assert.true(len(text) > 0)
endfunction

" Test: vim_folds#action jumps to correct line
function! s:suite.test_action_jumps() abort
  let item = {'lnum': 4, 'level': 1, 'text': 'Section 2'}
  call vim_folds#action(item, {})
  call s:assert.equals(line('.'), 4)
endfunction

" ===========================================================================
"  Other foldmethods
" ===========================================================================

" Test: indent foldmethod
function! s:suite.test_extract_indent_foldmethod() abort
  enew!
  setlocal foldmethod=indent
  setlocal shiftwidth=2
  call setline(1, [
        \ 'top level',
        \ '  indented 1',
        \ '  indented 2',
        \ 'top level 2',
        \ '  indented 3',
        \ ])
  normal! zR
  let items = vim_folds#core#extract({'no_cache': v:true})
  call s:assert.is_list(items)
  for item in items
    call s:assert.equals(item.method, 'indent')
  endfor
  bwipeout!
endfunction

" ===========================================================================
"  Options
" ===========================================================================

" Test: no_cache option forces re-extraction
function! s:suite.test_no_cache_flag() abort
  let items1 = vim_folds#core#extract({'no_cache': v:true})
  let items2 = vim_folds#core#extract({'no_cache': v:true})
  call s:assert.equals(len(items1), len(items2))
endfunction

" Test: recompute option (should not error)
function! s:suite.test_recompute_no_error() abort
  let items = vim_folds#core#extract({'recompute': v:true, 'no_cache': v:true})
  call s:assert.is_list(items)
endfunction

" ===========================================================================
"  Deps
" ===========================================================================

" Test: deps plugin has_fzf returns bool
function! s:suite.test_deps_has_fzf() abort
  let result = vim_folds#deps#plugin#has_fzf()
  call s:assert.true(type(result) == v:t_number)
endfunction

" Test: deps plugin call with missing function
function! s:suite.test_deps_plugin_call_missing() abort
  let result = vim_folds#deps#plugin#call('nonexistent#func', [], {})
  call s:assert.false(result.ok)
  call s:assert.true(result.error =~# 'missing dependency')
endfunction

" ===========================================================================
"  Compat
" ===========================================================================

" Test: compat notify does not error
function! s:suite.test_compat_notify_info() abort
  silent call vim_folds#compat#notify('[test] info message', 'info')
endfunction

function! s:suite.test_compat_notify_warn() abort
  silent call vim_folds#compat#notify('[test] warn message', 'warn')
endfunction

function! s:suite.test_compat_notify_error() abort
  silent call vim_folds#compat#notify('[test] error message', 'error')
endfunction

" ===========================================================================
"  Commands
" ===========================================================================

" Test: command#run does not error
function! s:suite.test_command_run() abort
  silent call vim_folds#command#run()
endfunction

" Test: command#run_fzf does not error (fzf may not be available)
function! s:suite.test_command_run_fzf() abort
  silent call vim_folds#command#run_fzf()
endfunction

" Test: command#run_qf does not error
function! s:suite.test_command_run_qf() abort
  silent call vim_folds#command#run_qf()
  " Clean up quickfix
  cclose
endfunction

" Test: command#run_loc does not error
function! s:suite.test_command_run_loc() abort
  silent call vim_folds#command#run_loc()
  " Clean up loclist
  lclose
endfunction

" Test: command#run_list does not error in non-interactive mode
function! s:suite.test_command_run_list() abort
  " inputlist() returns 0 in non-interactive mode, so this just tests no crash
  silent call vim_folds#command#run_list()
endfunction
