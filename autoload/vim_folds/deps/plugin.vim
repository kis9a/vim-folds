scriptencoding utf-8

let s:save_cpo = &cpoptions
set cpoptions&vim

" @vimlint(EVL103, 1, a:opts)
function! vim_folds#deps#plugin#call(FuncName, args, opts) abort
  if type(a:FuncName) != v:t_string || empty(a:FuncName)
    return {'ok': v:false, 'value': v:null, 'error': 'FuncName must be a non-empty string'}
  endif

  if !exists('*' . a:FuncName)
    return {'ok': v:false, 'value': v:null, 'error': 'missing dependency: ' . a:FuncName}
  endif

  try
    let l:result = call(a:FuncName, a:args)
    return {'ok': v:true, 'value': l:result, 'error': ''}
  catch
    return {'ok': v:false, 'value': v:null, 'error': v:exception}
  endtry
endfunction
" @vimlint(EVL103, 0, a:opts)

function! vim_folds#deps#plugin#has_fzf() abort
  return exists('*fzf#run')
endfunction

let &cpoptions = s:save_cpo
unlet s:save_cpo
