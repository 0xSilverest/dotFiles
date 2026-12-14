set -gx EDITOR nvim
set -gx VISUAL nvim
set -gx PAGER 'less -R'
set -gx TERMINAL kitty
set -gx QT_QPA_PLATFORMTHEME qt6ct
set -e NODE_OPTIONS

set -gx SDKMAN_DIR $HOME/.sdkman
set -gx JAVA_HOME $SDKMAN_DIR/candidates/java/current
set -l graal_dirs $SDKMAN_DIR/candidates/java/*-graalce
if set -q graal_dirs[1]
    set -gx GRAALVM_HOME $graal_dirs[-1]
end

set -gx PNPM_HOME $HOME/.local/share/pnpm

fish_add_path -g $PNPM_HOME/bin $JAVA_HOME/bin $HOME/.cargo/bin
fish_add_path -ga $HOME/bin $HOME/.local/bin $HOME/.local/share/coursier/bin $HOME/.yarn/bin $HOME/.npm-global/bin $HOME/.opencode/bin

test -r $HOME/.opam/opam-init/init.fish; and source $HOME/.opam/opam-init/init.fish >/dev/null 2>&1

set -gx NNN_BMS 'd:~/Documents;u:~/Cam Uploads;D:~/Downloads/'
set -gx NNN_SSHFS 'sshfs -o follow_symlinks'
set -gx NNN_FCOLORS 0404040000000600010F0F02
set -gx NNN_TRASH 1
set -gx NNN_FIFO /tmp/nnn.fifo
set -gx NNN_PLUG 'z:fzopen;j:autojump;p:preview-tui;t:preview-tui-ext;n:!neovide;'

if status is-interactive
    command -q zoxide; and zoxide init fish | source
end

function fish_command_not_found
    if command -q cnf
        cnf $argv[1]
    else
        __fish_default_command_not_found_handler $argv
    end
end

function ls --wraps eza
    command eza $argv
end

function ll --wraps eza
    command eza -l $argv
end

function la --wraps eza
    command eza -al $argv
end

function cat --wraps bat
    command bat $argv
end

function ssh --wraps ssh
    command kitty +kitten ssh $argv
end

function reboot
    command systemctl reboot $argv
end

function shutdown
    command systemctl poweroff $argv
end
