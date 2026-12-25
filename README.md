# freqcomplete

**freqcomplete** is a Vim plugin (primarily for, though not limited to, `.txt`
and `.md` files) that learns from what you type and ranks autocomplete
suggestions by frequency. Only ASCII characters are supported.

## Options

Set any of these in yout `vimrc` using `let g:<name> = <value>`:

* `freqcomplete_dict` - Path to a dictionary word list. Useful against "cold
start" - 'counts' list is seeded with the dictionary words with minimum count set.
* `freqcomplete_counts` - Path to the JSON counts file (`~/.vim/freqcomplete_counts.json` by default).
* `freqcomplete_max_suggestions` - Maximum number of suggested autocompletions (`15` by default).
* `freqcomplete_min_count` - Minimum number of occurrences a word must have
  to qualify as a suggestion (`2` by default). Useful to prevent typos as
suggestions.

### Example `vimrc`

```vim
let g:freqcomplete_dict = '/usr/share/dict/words'
let g:freqcomplete_counts = '~/.vim/freqcomplete_counts.json'
let g:freqcomplete_max_suggestions = 15
let g:freqcomplete_min_count = 2
