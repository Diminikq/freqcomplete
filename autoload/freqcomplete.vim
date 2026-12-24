" Script uses a word list file

" dictionary file - can be set to a custom file
let s:dict_file = get(g:, 'freqcomplete_dict', '')
" customizable maximum number of suggestions, 15 by default
let s:max_suggestions = get(g:, 'freqcomplete_max_suggestions', 15)
" minimal frequency required to display a suggestion, 2 by default
let s:min_freq = get(g:, 'freqcomplete_min_freq', 2)
" frequency file store location
let s:default_freqs_file = expand('~/.vim/freqcomplete_freqs.json')
let s:freqs_file = expand(get(g:, 'freqcomplete_freqs', s:default_freqs_file))

let s:words = []
let s:freqs = {}

function! s:LoadWords() abort
	" if not loaded and readable, load words
	if empty(s:words) && filereadable(s:dict_file)
		let s:words = sort(readfile(s:dict_file))
	endif

	" if not loaded and readable, load frequencies from JSON
	if empty(s:freqs) && filereadable(s:freqs_file)
		let l:lines = readfile(s:freqs_file)
		let l:json_string = join(l:lines, "\n") 
		let s:freqs = json_decode(l:json_string)
	endif
endfunction

function! s:SaveFreqs() abort
	" safeguard against empty path
	if empty(s:freqs_file)
		return
	endif
	
	" create the directory if not present
	let l:dir = fnamemodify(s:freqs_file, ':h')
	if !isdirectory(l:dir)
		call mkdir(l:dir, 'p')
	endif

	" write to JSON
	let l:json_string = json_encode(s:freqs)
	call writefile([l:json_string], s:freqs_file)
endfunction

