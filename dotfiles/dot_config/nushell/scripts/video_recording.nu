const RECORDING_FONT_SIZE = 26
const RECORDING_BLUR_RADIUS = 0
const OBS_OUTPUT_WIDTH = 1280
const GHOSTTY_CONFIG = "~/.config/ghostty/config"

const CAVA_MARGIN_BOTTOM = 96

def cava-panel [] {
    [
        "kitty +kitten panel"
        "--edge=bottom"
        "--layer=bottom"
        "--lines=760px"
        $"--margin-bottom=($CAVA_MARGIN_BOTTOM)px"
        "--focus-policy=not-allowed"
        "--override background_opacity=0"
        "--override window_padding_width=0"
        "/opt/homebrew/bin/cava"
    ]
    | str join " "
}

export def cavabg [] {
    bash -c (cava-panel)
}

def ghostty-font-size [] {
    open --raw ($GHOSTTY_CONFIG | path expand)
    | lines
    | parse --regex '^font-size\s*=\s*(?<size>\S+)'
    | get -o 0.size
}

def set-ghostty-font-size [size] {
    let config = ($GHOSTTY_CONFIG | path expand)

    open --raw $config
    | str replace --regex --multiline '^font-size\s*=.*$' $"font-size = ($size)"
    | save --force $config

    do -i { ^pkill -USR2 -a -x ghostty }
}

def ghostty-blur-radius [] {
    open --raw ($GHOSTTY_CONFIG | path expand)
    | lines
    | parse --regex '^background-blur-radius\s*=\s*(?<blur>\S+)'
    | get -o 0.blur
}

def set-ghostty-blur-radius [blur] {
    let config = ($GHOSTTY_CONFIG | path expand)
    let content = (open --raw $config)

    let updated = if ($content | lines | any {|line| $line =~ '^background-blur-radius\s*=' }) {
        $content | str replace --regex --multiline '^background-blur-radius\s*=.*$' $"background-blur-radius = ($blur)"
    } else {
        $"($content)\nbackground-blur-radius = ($blur)\n"
    }

    $updated | save --force $config

    do -i { ^pkill -USR2 -a -x ghostty }
}

def emacs-font-height [] {
    let result = (
        do { ^emacsclient --eval "my/font-height" }
        | complete
    )

    if $result.exit_code == 0 {
        $result.stdout | str trim
    } else {
        null
    }
}

def set-emacs-font-height [height] {
    ^emacsclient --eval $"\(progn \(setq my/font-height ($height)\) \(dolist \(frame \(frame-list\)\) \(my/setup-fonts-to-frame frame\)\)\)" | ignore
}

def rift [...args] {
    let result = (^rift-cli execute ...$args | complete)

    if $result.exit_code != 0 {
        print -e $"rift-cli execute ($args | str join ' ') failed \(($result.exit_code)\): ($result.stderr | str trim)"
        return false
    }

    true
}

def start-cava-panel [] {
    ^bash -c $"nohup (cava-panel) >/dev/null 2>&1 & echo $!"
    | str trim
}

def recording-gaps [size: record, padding_px: int] {
    let output_height = $OBS_OUTPUT_WIDTH * 9 / 16
    if $padding_px < 0 or 2 * $padding_px >= $output_height {
        error make {msg: "Padding must be non-negative and less than half the OBS output height"}
    }

    let scale = ([($size.width / $OBS_OUTPUT_WIDTH) ($size.height / $output_height)] | math min)
    let padding = $padding_px * $scale
    let horizontal = (($size.width - $OBS_OUTPUT_WIDTH * $scale) / 2 + $padding | math round)
    let vertical = (($size.height - $output_height * $scale) / 2 + $padding | math round)
    [$vertical $horizontal $vertical $horizontal]
}

export def main [
    --padding: int = 12
] {
    let state_file = "/tmp/rift-recording-state"

    let recording = ($state_file | path exists)

    if not $recording {
        let size = (^rift-cli query displays | from json | where is_active_context | first | get frame.size)
        let gaps = (recording-gaps $size $padding)
        if not (rift config set-outer-gaps ...$gaps) { return }

        let state = {
            ghostty_font_size: (ghostty-font-size)
            ghostty_blur_radius: (ghostty-blur-radius)
            emacs_font_height: (emacs-font-height)
            cava_pid: (start-cava-panel)
        }

        $state | to nuon | save --force $state_file

        if $state.ghostty_font_size != null {
            set-ghostty-font-size $RECORDING_FONT_SIZE
        }

        if $state.ghostty_blur_radius != null {
            set-ghostty-blur-radius $RECORDING_BLUR_RADIUS
        }

        if $state.emacs_font_height != null {
            set-emacs-font-height $RECORDING_FONT_SIZE
        }
    } else {
        if not (rift config set-outer-gaps 14 24 24 24) { return }

        let state = (
            open --raw $state_file
            | from nuon
            | default {}
        )

        if ($state.ghostty_font_size? | is-not-empty) {
            set-ghostty-font-size $state.ghostty_font_size
        }

        if ($state.ghostty_blur_radius? | is-not-empty) {
            set-ghostty-blur-radius $state.ghostty_blur_radius
        }

        if ($state.emacs_font_height? | is-not-empty) {
            set-emacs-font-height $state.emacs_font_height
        }

        if ($state.cava_pid? | is-not-empty) {
            do -i { ^kill $state.cava_pid }
        }

        rm $state_file
    }
}

def macos-windows [] {
    ^rift-cli query workspaces
    | from json
    | each {|ws|
        $ws.windows
        | each {|win|
            $win | insert workspace $ws.name
        }
    }
    | flatten
}

export def resize [
    --title: string
    --app: string
    --width: int = 460
    --height: int = 790
    --center
] {
    mut windows = (macos-windows)

    if $title != null {
        $windows = (
            $windows
            | where {|w|
                $w.title
                | default ""
                | str contains -i $title
            }
        )
    }

    if $app != null {
        $windows = (
            $windows
            | where {|w|
                $w.app_name
                | str contains -i $app
            }
        )
    }

    if ($windows | is-empty) {
        print "No matching windows found"
        return
    }

    let interactive = (
        ($app == null and $title == null) or (($windows | length) > 1)
    )

    let selected = if $interactive {
        let choice = (
            $windows
            | enumerate
            | each {|it|
                let w = $it.item
                let title = ($w.title | default "")
                $"($it.index)\t[($w.workspace)] ($w.app_name) — ($title)"
            }
            | str join "\n"
            | ^fzf --delimiter '\t' --with-nth '2..' --prompt 'Window > '
            | complete
        )

        if $choice.exit_code != 0 {
            return
        }

        let index = (
            $choice.stdout
            | str trim
            | split row "\t"
            | first
            | into int
        )

        $windows | get $index
    } else {
        $windows | first
    }

    if not $selected.is_floating {
        print "Warning: Rift may override the size of a tiled window"
    }

    let window_id = ($selected.id | to json -r)

    let focus = (
        ^rift-cli execute window focus --window-id $window_id --window-server-id $selected.window_server_id
        | complete
    )

    if $focus.exit_code != 0 {
        print $focus.stderr
        return
    }

    mut focused = false

    for _ in 1..20 {
        let matches = (
            macos-windows
            | where {|w|
                $w.is_focused and ($w.window_server_id == $selected.window_server_id)
            }
        )

        if ($matches | is-not-empty) {
            $focused = true
            break
        }

        sleep 50ms
    }

    if not $focused {
        print "Failed to focus the selected window"
        return
    }

    ^osascript -l JavaScript -e '
        function run(argv) {
            const [pid, width, height, center, marginBottom] = argv;
            const se = Application("System Events");

            const apps = se.applicationProcesses.whose({
                unixId: Number(pid)
            })();

            if (apps.length === 0) {
                throw new Error("Application not found");
            }

            const app = apps[0];

            if (!app.frontmost()) {
                throw new Error("Application is not focused");
            }

            const win = app.windows[0];

            win.size = [
                Number(width),
                Number(height)
            ];

            if (center === "true") {
                ObjC.import("CoreGraphics");

                const display = $.CGMainDisplayID();
                const bounds = $.CGDisplayBounds(display);
                const size = win.size();

                win.position = [
                    Math.round(
                        bounds.origin.x +
                        (bounds.size.width - size[0]) / 2
                    ),
                    Math.round(
                        bounds.origin.y +
                        bounds.size.height -
                        Number(marginBottom) -
                        size[1]
                    )
                ];
            }

            return JSON.stringify({
                app: app.name(),
                title: win.name(),
                size: win.size(),
                position: win.position()
            });
        }
    ' $selected.id.pid $width $height ($center | into string) $CAVA_MARGIN_BOTTOM
    | from json
}




export def iphone-wallpaper [
  --ratio: string = "3024:1964"
  --blur: int = 3
  --width: int = 640
  --cache: int = 150
] {
  let camera = (
    ^system_profiler SPCameraDataType -json
      | from json
      | get SPCameraDataType
      | where {|it| $it._name =~ '(?i)iphone' }
      | get -o 0
  )

  if ($camera | is-empty) {
    error make { msg: "iPhone camera not found" }
  }

  print $"Using ($camera._name), blur: ($blur)"

  let filters = [
    "setpts=PTS-STARTPTS"
    "fps=30"
    $"scale=($width):-2"
    "format=yuv420p"
    $"gblur=sigma=($blur):steps=2"
  ] | str join ","

  let ffmpeg_args = [
    "-hide_banner"
    "-loglevel" "warning"
    "-f" "avfoundation"
    "-pixel_format" "nv12"
    "-framerate" "30"
    "-i" $"($camera._name):none"
    "-an"
    "-vf" $filters
    "-c:v" "libx264"
    "-preset" "ultrafast"
    "-tune" "zerolatency"
    "-g" "30"
    "-bf" "0"
    "-muxdelay" "0"
    "-flush_packets" "1"
    "-f" "mpegts"
    "pipe:1"
  ]

  let vlc_args = [
    "--video-wallpaper"
    "--no-audio"
    "--drop-late-frames"
    "--skip-frames"
    "--no-video-title-show"
    "--demux=ts"
    $"--file-caching=($cache)"
    $"--crop=($ratio)"
    "-"
  ]

  ^ffmpeg ...$ffmpeg_args | ^/Applications/VLC.app/Contents/MacOS/VLC ...$vlc_args
}
