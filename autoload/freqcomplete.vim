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

	for l:word in readfile(dict_file)
		if !empty(l:word)
			let s:counts[l:word] = s:min_count;
		endif
	endfor
	call s:SaveCounts()
endfunction

function! s:Init() abort
	call s:LoadCounts()
	if empty(s:counts_file)
		call s:SeedCounts()
	endif
	let s:words = sort(keys(s:counts))
endfunction

