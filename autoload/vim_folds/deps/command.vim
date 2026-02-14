scriptencoding utf-8

let s:save_cpo = &cpoptions
set cpoptions&vim

" vim_folds#deps#command#run({argv}, {opts}) abort
"   Run an external command.  Currently unused by the plugin core;
"   provided for extensions and future use.
"
"   Prefers list-form systemlist() (Vim 8.0.902+/Neovim) and falls back
"   to shellescape + string join on older builds.
function! vim_folds#deps#command#run(argv, opts) abort
  if type(a:argv) != v:t_list || empty(a:argv)
    return {'ok': v:false, 'code': -1, 'stdout': [], 'stderr': ['argv must be a non-empty list']}
  endif

  if !executable(a:argv[0])
    return {'ok': v:false, 'code': -1, 'stdout': [], 'stderr': ['command not found: ' . a:argv[0]]}
  endif

  " Support stub injection for testing
  if exists('g:vim_folds_cmd_runner')
    try
      let l:result = call(g:vim_folds_cmd_runner, [a:argv, a:opts])
      return l:result
    catch
      return {'ok': v:false, 'code': -1, 'stdout': [], 'stderr': [v:exception]}
    endtry
  endif

  try
    " Prefer list-form systemlist (avoids shell escaping issues)
    if v:version >= 802 || has('nvim')
      let l:output = systemlist(a:argv)
    else
      let l:cmd = join(map(copy(a:argv), 'shellescape(v:val)'), ' ')
      let l:output = systemlist(l:cmd)
    endif
    let l:code = v:shell_error
    if l:code == 0
      return {'ok': v:true, 'code': 0, 'stdout': l:output, 'stderr': []}
    else
      return {'ok': v:false, 'code': l:code, 'stdout': [], 'stderr': l:output}
    endif
  catch
    return {'ok': v:false, 'code': -1, 'stdout': [], 'stderr': [v:exception]}
  endtry
endfunction

let &cpoptions = s:save_cpo
unlet s:save_cpo
