use scripts/project.nu *
use scripts/sr.nu *
use scripts/video_recording.nu *
use scripts/ytd.nu *


$env.config = ($env.config | merge {
    edit_mode: vi
    buffer_editor: ["emacsclient", "-nw"]
    history: {file_format: sqlite, isolation: true}
    completions: {algorithm: fuzzy, sort: smart, case_sensitive: false}
    render_right_prompt_on_last_line: true
})

$env.config.keybindings ++= (["char_/" "char_."] | each {|keycode|
    {name: $"history_hint_complete_($keycode)", modifier: control, keycode: $keycode, mode: [emacs vi_normal vi_insert], event: {send: historyhintcomplete}}
})
$env.config.keybindings ++= (["char_;" "char_з"] | each {|keycode|
    {name: $"history_hint_word_complete_($keycode)", modifier: control, keycode: $keycode, mode: [emacs vi_normal vi_insert], event: {send: historyhintwordcomplete}}
})

source $"($nu.cache-dir)/carapace.nu"
if $env.config.completions.external.completer != null {
    let external_completer = $env.config.completions.external.completer
    $env.config.completions.external.completer = {|place|
        let result = (do $external_completer $place)
        if ($result | is-empty) {
            null
        } else {
            $result
        }
    }
}

source $"($nu.cache-dir)/atuin.nu"
$env.config.keybindings ++= ($env.config.keybindings
    | where name == atuin
    | update name atuin_ru
    | update keycode char_ы)
source ~/.config/nushell/aliases.nu
source ~/.config/nushell/shorthands.nu
source ~/.config/nushell/task-runner.nu
alias vl = jjui


# Disable banner
$env.config.show_banner = false

use ($nu.cache-dir | path join mise.nu)
$env.config.hooks.pre_prompt = (($env.config.hooks.pre_prompt? | default []) ++ [{||
    if (which direnv | is-not-empty) {
        direnv export json | from json | default {} | load-env
    }
}])

if (which starship | is-not-empty) {
    $env.PROMPT_COMMAND = {|| starship prompt --cmd-duration $env.CMD_DURATION_MS --status $env.LAST_EXIT_CODE}
    $env.PROMPT_COMMAND_RIGHT = {|| starship prompt --right}
    $env.PROMPT_INDICATOR = ""
    $env.PROMPT_INDICATOR_VI_INSERT = ""
    $env.PROMPT_INDICATOR_VI_NORMAL = ""
}

let tty = (^tty | complete)
if $tty.exit_code == 0 {
    $env.GPG_TTY = ($tty.stdout | str trim)
}

source $"($nu.cache-dir)/zoxide.nu"
alias pp = zi
