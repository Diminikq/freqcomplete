" Script uses a word list file

" dictionary file - can be set to a custom file
let s:dict_file = expand(get(g:, 'freqcomplete_dict', ''))
" customizable maximum number of suggestions, 15 by default
let s:max_suggestions = get(g:, 'freqcomplete_max_suggestions', 15)
" minimal count required to display a suggestion, 2 by default
let s:min_count = get(g:, 'freqcomplete_min_count', 2)
" counts file store location
let s:default_counts_file = expand('~/.vim/freqcomplete_counts.json')
let s:counts_file = expand(get(g:, 'freqcomplete_counts', s:default_counts_file))

let s:words = []
let s:counts = {}

let s:last_prefix = ''
let s:last_matches = []

function! s:LoadCounts() abort
	" if not loaded and readable, load counts from JSON
	if empty(s:counts) && filereadable(s:counts_file)
		let l:lines = readfile(s:counts_file)
		let l:json_string = join(l:lines, "\n") 
		let s:counts = json_decode(l:json_string)
	endif
endfunction

function! s:SaveCounts() abort
	" safeguard against empty path
	if empty(s:counts_file)
		return
	endif
	
	" create the directory if not present
	let l:dir = fnamemodify(s:counts_file, ':h')
	if !isdirectory(l:dir)
		call mkdir(l:dir, 'p')
	endif

	" write to JSON
	let l:json_string = json_encode(s:counts)
	call writefile([l:json_string], s:counts_file)
endfunction

function! s:SeedCounts() abort
	if !filereadable(s:dict_file)
		return
	endif

	for l:line in readfile(s:dict_file)
		let l:word = tolower(get(split(l:line), 0, ''))
		if l:word =~# '^\a\{2,}$'
			let s:counts[l:word] = s:min_count
		endif
	endfor
	call s:SaveCounts()
endfunction

function! s:Init() abort
	call s:LoadCounts()
	" seed if counts is empty
	if empty(s:counts)
		call s:SeedCounts()
	endif
	let s:words = sort(keys(s:counts))
endfunction

function! s:CountWord() abort
	let l:before = strpart(getline('.'), 0, col('.') - 1)
	let l:word = matchstr(l:before, '\k\+$')

	if l:word =~# '^\a\{2,}$'
		call s:Record(tolower(l:word))
	endif
endfunction

function! s:Record(word) abort
	if !has_key(s:counts, a:word)
		call insert(s:words, a:word, s:LowerBound(s:words, a:word))
	endif
	let s:counts[a:word] = get(s:counts, a:word, 0) + 1
	let s:last_prefix = '' " reset prefix
endfunction

function! s:LowerBound(list, target) abort
	let l:lo = 0
	let l:hi = len(a:list)
	while l:lo < l:hi
		let l:mid = l:lo + (l:hi - l:lo) / 2
		if a:list[l:mid] <# a:target
			let l:lo = l:mid + 1
		else
			let l:hi = l:mid	
		endif
	endwhile

	return l:lo
endfunction

function! s:CompareCounts(a, b) abort
	return s:counts[a:b] - s:counts[a:a]
endfunction

function! s:GetTopMatches(prefix) abort
	if empty(s:words) || strlen(a:prefix) < 2
		return []
	endif

	if !empty(s:last_prefix) && stridx(a:prefix, s:last_prefix) == 0
		if a:prefix !=# s:last_prefix
			call filter(s:last_matches, 'stridx(v:val, a:prefix) == 0')
		endif
	else
		let l:start = s:LowerBound(s:words, a:prefix)
		let l:end = s:LowerBound(s:words, a:prefix . '~')
		let s:last_matches = (l:start < l:end) ? s:words[l:start : l:end - 1] : []

		call filter(s:last_matches, 's:counts[v:val] >= s:min_count')
		call sort(s:last_matches, function('s:CompareCounts'))
	endif

	let s:last_prefix = a:prefix
	return s:last_matches[: s:max_suggestions - 1]
endfunction

function! s:ShowSuggestions() abort
	if pumvisible() && complete_info(['selected']).selected != -1
		return
	endif

	let l:before = strpart(getline('.'), 0, col('.') - 1)
	let l:prefix = matchstr(l:before, '\a\+$')
	if strlen(l:prefix) < 2
		return
	endif
	let l:matches = s:GetTopMatches(tolower(l:prefix))
	" build the menu, keep what's typed
	let l:items = map(copy(l:matches), 'l:prefix . strpart(v:val, strlen(l:prefix))')
	" open the menu
	call complete(col('.') - strlen(l:prefix), l:items)
endfunction

" bind functions to events
function! freqcomplete#enable() abort
	augroup freqcomplete_buff
		autocmd! * <buffer>
		autocmd InsertCharPre <buffer> if v:char !~# '\k' | call s:CountWord() | endif
		autocmd InsertLeavePre <buffer> call s:CountWord()
		autocmd TextChangedI,TextChangedP <buffer> call s:ShowSuggestions()
	augroup END

	setlocal completeopt=menu,menuone,noinsert,noselect
	setlocal shortmess+=c
endfunction


call s:Init()
augroup freqcomplete
	autocmd!
	autocmd VimLeavePre * if !empty(s:counts) | call s:SaveCounts() | endif
augroup END

