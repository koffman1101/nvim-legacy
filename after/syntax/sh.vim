" Fix Vim 7.4 syntax/sh.vim shNoQuote swallowing quotes in *"..."* & support VAR+=(...)
if exists("b:is_bash") || get(g:, "is_bash", 0)
  silent! syn clear shNoQuote
  syn match shNoQuote contained '[^ \t"'`\\$()[\]{};|&<>]\+'
  syn match shVarAssign "\<[a-zA-Z_][a-zA-Z0-9_]*+=" nextgroup=shArray,shDoubleQuote,shSingleQuote,shCmdSubRegion
endif
