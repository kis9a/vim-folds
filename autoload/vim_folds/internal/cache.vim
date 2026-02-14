scriptencoding utf-8

let s:save_cpo = &cpoptions
set cpoptions&vim

" vim_folds#internal#cache#get({bufnr}, {changedtick}, {foldmethod}, {foldlevel}) abort
"   Return cached fold items if the cache key matches, otherwise
"   return an empty list.  Returns a deep copy to avoid mutation.
function! vim_folds#internal#cache#get(bufnr, changedtick, ...) abort
  let l:foldmethod = get(a:, 1, '')
  let l:foldlevel = get(a:, 2, -1)
  let l:cache = getbufvar(a:bufnr, '_vim_folds_cache', {})
  if type(l:cache) != v:t_dict || empty(l:cache)
    return []
  endif
  if get(l:cache, 'tick', -1) !=# a:changedtick
    return []
  endif
  if l:foldmethod !=# '' && get(l:cache, 'foldmethod', '') !=# l:foldmethod
    return []
  endif
  if l:foldlevel >= 0 && get(l:cache, 'foldlevel', -1) !=# l:foldlevel
    return []
  endif
  return deepcopy(get(l:cache, 'items', []))
endfunction

" vim_folds#internal#cache#set({bufnr}, {changedtick}, {items} [, {foldmethod} [, {foldlevel}]]) abort
"   Store fold items in the buffer-local cache variable.
function! vim_folds#internal#cache#set(bufnr, changedtick, items, ...) abort
  let l:entry = {
        \ 'tick': a:changedtick,
        \ 'items': a:items,
        \ }
  if a:0 >= 1
    let l:entry.foldmethod = a:1
  endif
  if a:0 >= 2
    let l:entry.foldlevel = a:2
  endif
  call setbufvar(a:bufnr, '_vim_folds_cache', l:entry)
endfunction

" vim_folds#internal#cache#clear() abort
"   Clear the fold cache for the current buffer.
function! vim_folds#internal#cache#clear() abort
  unlet! b:_vim_folds_cache
endfunction

let &cpoptions = s:save_cpo
unlet s:save_cpo
