# vim-folds

Vim/Neovim plugin for navigating folds regardless of foldmethod. Browse and jump to folds using fzf, quickfix, location list, or inputlist.

## Installation

Use your favorite plugin manager.

Example: [vim-plug](https://github.com/junegunn/vim-plug)

```vim
Plug 'kis9a/vim-folds'
```

## Features

### Commands

| Command      | Description                                  |
|-------------|----------------------------------------------|
| `:Folds`     | Open fold picker (auto-detect best UI)       |
| `:FoldsFzf`  | Open fold picker using fzf                   |
| `:FoldsQf`   | Open fold list in quickfix                   |
| `:FoldsLoc`  | Open fold list in location list              |
| `:FoldsList` | Open fold picker using inputlist (built-in)  |

`:Folds` auto-detection priority: **fzf > quickfix**.

### Functions

| Function                       | Description                        |
|-------------------------------|------------------------------------|
| `vim_folds#run(opts)`          | Full pipeline: extract → pick → jump |
| `vim_folds#get(opts)`          | Return fold items (no UI)          |
| `vim_folds#format(item, opts)` | Format fold item text              |
| `vim_folds#action(item, opts)` | Jump to fold item                  |

**opts keys** (all optional):

| Key          | Type   | Default     | Description                              |
|-------------|--------|-------------|------------------------------------------|
| `winid`      | Number | current     | Target window                            |
| `picker`     | String | `'auto'`    | `'auto'`/`'fzf'`/`'quickfix'`/`'loclist'`/`'inputlist'` |
| `max_items`  | Number | `2000`      | Max folds to extract                     |
| `scope`      | String | `'all'`     | `'all'` or `'toplevel'`                  |
| `no_cache`   | Bool   | `v:false`   | Skip cache                               |
| `recompute`  | Bool   | `v:false`   | Run `zx` before extract                  |
| `deep_scan`  | Bool   | `v:false`   | Use zM-based complete fold enumeration   |
| `open_method`| String | `''`        | `'split'`, `'vsplit'`, or `'tab'` (action only) |

`vim_folds#format()` priority: user `g:vim_folds_formatter` → `foldtextresult()` (closed folds only) → `getline()` trimmed → fallback.

### Options

| Variable                  | Default   | Description                              |
|--------------------------|-----------|------------------------------------------|
| `g:vim_folds_enabled`     | `1`       | Enable/disable plugin                    |
| `g:vim_folds_max_items`   | `2000`    | Max fold items to extract                |
| `g:vim_folds_scope`       | `'all'`   | `'all'` or `'toplevel'`                 |
| `g:vim_folds_cache`       | `1`       | Enable b:changedtick cache               |
| `g:vim_folds_picker`      | `'auto'`  | Default picker type                      |
| `g:vim_folds_deep_scan`   | `0`       | Use zM-based complete scan (approximate state restoration) |
| `g:vim_folds_formatter`   | (none)    | Custom Funcref(lnum, opts) for fold text |

## Configuration

### Key Mappings (Example)

```vim
nnoremap <silent> <Leader>f :Folds<CR>
```

For more details, see `:help vim-folds`.

## Requirements

- Vim 8.1+ with `+folding` or Neovim

  8.1 rather than 8.0 because reading and running things in another window
  now goes through `win_execute()`. `autoload/vim_folds/winref.vim` is
  vendored from [kis9a/vim-winref](https://github.com/kis9a/vim-winref) under
  this plugin's own autoload namespace; do not edit it here, regenerate it
  with `make vendor` in that checkout. `make test` fails if the copy has been
  edited, and fails if it has gone stale while the vim-winref checkout is
  beside this one.
- Optional: [fzf](https://github.com/junegunn/fzf) for fuzzy finder UI

## LICENSE

MIT
