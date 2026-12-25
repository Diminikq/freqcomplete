" freqcomplete: suggests completions based on how often you use a word.
" Counts are stored in a JSON file, seeded from an optional word list.
" New words are saved too, including typos. To reduce these as suggestions, 
" set 'g:freqcomplete_min_count' (see below) to at least 2 (or learn to type :) ).
" Only ASCII characters are supported.
"
" These may be customized:
"	g:freqcomplete_dict - word list used for seeding (default: none)
"	g:freqcomplete_counts - counts file (default: '~/.vim/freqcomplete_counts.json')
"	g:freqcomplete_max_suggestions - menu length (default: 15)
"	g:freqcomplete_min_count - count needed to qualify as a suggestion (default: 2)


" ###################### files ######################
" dictionary file
let s:dict_file = expand(get(g:, 'freqcomplete_dict', ''))
" counts file store location
let s:default_counts_file = expand('~/.vim/freqcomplete_counts.json')
let s:counts_file = expand(get(g:, 'freqcomplete_counts', s:default_counts_file))

" ###################### suggestion parameters ######################
" maximum number of suggestions
let s:max_suggestions = get(g:, 'freqcomplete_max_suggestions', 15)
" minimal count required to display
let s:min_count = get(g:, 'freqcomplete_min_count', 2)

" ###################### helper variables ######################
let s:words = []
let s:counts = {}

let s:last_prefix = ''
" matches cache
let s:last_matches = []

" ###################### functions ######################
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
		" populate counts with words from the dictionary
		" count is set to min_count so they can be suggested right away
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
	" load saved words from counts, sorted to allow binary search
	let s:words = sort(keys(s:counts))
endfunction

function! s:CountWord() abort
	" get the last word before the cursor
	let l:before = strpart(getline('.'), 0, col('.') - 1)
	let l:word = matchstr(l:before, '\k\+$')

	" record it if it has at least two letters, all alhabetical
	if l:word =~# '^\a\{2,}$'
		call s:Record(tolower(l:word))
	endif
endfunction

function! s:Record(word) abort
	" if not present yet, insert 'word' to the corresponding position
	" (to maintain sorted-ness)
	if !has_key(s:counts, a:word)
		call insert(s:words, a:word, s:LowerBound(s:words, a:word))
	endif
	" increment its occurrence in counts
	let s:counts[a:word] = get(s:counts, a:word, 0) + 1
	let s:last_prefix = '' " reset prefix
endfunction

" index of the first item >= target (len(list) if there is none)
" list must be sorted case-sensitively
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

" get up to 'max_suggestions' words matching the prefix
function! s:GetTopMatches(prefix) abort
	if empty(s:words) || strlen(a:prefix) < 2
		return []
	endif

	" if possible, reuse the previous matches
	if !empty(s:last_prefix) && stridx(a:prefix, s:last_prefix) == 0
		if a:prefix !=# s:last_prefix
			call filter(s:last_matches, 'stridx(v:val, a:prefix) == 0')
		endif
	" else search through 's:words'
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

