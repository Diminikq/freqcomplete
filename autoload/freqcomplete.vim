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
