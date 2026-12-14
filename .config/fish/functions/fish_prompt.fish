function fish_prompt
    if not set -q __fish_prompt_hostname
        set -g __fish_prompt_hostname (uname -n | cut -d . -f 1)
        set -g __fish_prompt_hostcolor (uname -n | md5sum | cut -c1-6)
    end
    set -l char λ
    fish_is_root_user; and set char '#'

    set -l normal (set_color normal)
    set -l white (set_color FFFFFF)
    set -l host (set_color $__fish_prompt_hostcolor)

    set -g __fish_git_prompt_char_stateseparator ' '
    set -g __fish_git_prompt_color 5fdfff
    set -g __fish_git_prompt_color_flags df5f00
    set -g __fish_git_prompt_color_prefix white
    set -g __fish_git_prompt_color_suffix white
    set -g __fish_git_prompt_showdirtystate true
    set -g __fish_git_prompt_showuntrackedfiles true
    set -g __fish_git_prompt_showstashstate true
    set -g __fish_git_prompt_show_informative_status true
    set -g VIRTUAL_ENV_DISABLE_PROMPT true

    echo -n $host'╭─'(set_color df005f)$USER$white' at '(set_color df5f00)$__fish_prompt_hostname$white' in '(set_color 87ff00)(string replace -- $HOME ⌁ $PWD)(set_color 5fdfff)
    fish_git_prompt ' (%s)'
    echo

    echo -n $host'╰'
    if set -q VIRTUAL_ENV
        echo -n '('(set_color 5fdfff)(path basename $VIRTUAL_ENV)$white')'
    end
    echo -n $host'─'$white$char' '$normal
end
