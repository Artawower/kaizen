$env.EDITOR = "emacs-terminal"
$env.VISUAL = "emacs-terminal"
$env.JJ_EDITOR = "emacs-terminal"
$env.LSP_USE_PLISTS = "true"
$env.DOTNET_CLI_TELEMETRY_OPTOUT = "1"
$env.DOTNET_ROLL_FORWARD = "Major"
$env.config.table.mode = "none"
$env.LS_COLORS = "rs=0:di=01;34:ln=01;36:mh=00:pi=40;33:so=01;35:do=01;35:bd=40;33;01:cd=40;33;01:or=40;31;01:mi=00:su=37;41:sg=30;43:ca=00:tw=30;42:ow=34;42:st=37;44:ex=01;32"
$env.PIG_USE_PI_DIRS = "1"

if (sys host | get name) == "Darwin" {
    if "XDG_RUNTIME_DIR" not-in $env {
        let runtime_dir = ($env.HOME | path join ".local/run")
        if not ($runtime_dir | path exists) {
            mkdir $runtime_dir
            ^chmod 700 $runtime_dir
        }
        $env.XDG_RUNTIME_DIR = $runtime_dir
    }
    if "EMACS_SOCKET_NAME" not-in $env {
        $env.EMACS_SOCKET_NAME = $"/tmp/emacs(^id -u | str trim)/server"
    }
    $env.DOTNET_ROOT = "/usr/local/share/dotnet"
    let sdk = ($env.HOME | path join "Library/Android/sdk")
    $env.ANDROID_SDK_ROOT = $sdk
    $env.ANDROID_HOME = $sdk
}

if (sys host | get name) == "Linux" {
    $env.FREETYPE_PROPERTIES = "cff:no-stem-darkening=0 autofitter:no-stem-darkening=0"
    if "LD_LIBRARY_PATH" in $env {
        hide-env LD_LIBRARY_PATH
    }
    $env.__EGL_VENDOR_LIBRARY_FILENAMES = "/usr/share/glvnd/egl_vendor.d/50_mesa.json"
    $env.__GLX_VENDOR_LIBRARY_NAME = "mesa"
    $env.LIBGL_DRIVERS_PATH = "/usr/lib64/dri"
    $env.GBM_BACKENDS_PATH = "/usr/lib64/gbm"
    $env.VDPAU_DRIVER_PATH = "/usr/lib64/vdpau"
    $env.VK_ICD_FILENAMES = "/usr/share/vulkan/icd.d/asahi_icd.aarch64.json"
    $env.VK_LAYER_PATH = "/usr/share/vulkan/explicit_layer.d:/usr/share/vulkan/implicit_layer.d"
    $env.XDG_DATA_DIRS = (($env.XDG_DATA_DIRS? | default "") | split row (char esep) | where {|path| $path != "" and not ($path starts-with "/nix/store") and not ($path starts-with "/opt/homebrew/") and not ($path | str contains "/Library/")})
        | append ["/usr/local/share" "/usr/share" ($env.HOME | path join ".local/share/flatpak/exports/share") "/var/lib/flatpak/exports/share"]
        | uniq
    if "QT_PLUGIN_PATH" in $env {
        hide-env QT_PLUGIN_PATH
    }
}

let extra_paths = [
    "/usr/local/bin"
    ($env.HOME | path join ".local/bin")
    ($env.HOME | path join "bin")
    ($env.HOME | path join ".config/bin")
    ($env.HOME | path join ".config/scripts")
    ($env.HOME | path join ".local/share/mise/shims")
    ($env.HOME | path join ".local/share/uv/tools")
    ($env.HOME | path join ".cargo/bin")
    ($env.HOME | path join "go/bin")
    ($env.HOME | path join ".go/bin")
    ($env.HOME | path join ".steel/bin")
    ($env.HOME | path join ".local/share/steel/bin")
]
let platform_paths = if (sys host | get name) == "Darwin" {
    let sdk = ($env.HOME | path join "Library/Android/sdk")
    ["/opt/homebrew/sbin" "/opt/homebrew/bin" "/opt/homebrew/opt/libpq/bin"
        ($env.HOME | path join ".orbstack/bin")
        ($sdk | path join "cmdline-tools/latest/bin") ($sdk | path join "platform-tools")]
} else { ["/usr/sbin" "/usr/bin" "/usr/local/bin"] }
$env.PATH = ($platform_paths | append $extra_paths | append $env.PATH | uniq)

mkdir $nu.cache-dir
if (which carapace | is-empty) {
    "" | save --force $"($nu.cache-dir)/carapace.nu"
} else {
    ^carapace _carapace nushell | save --force $"($nu.cache-dir)/carapace.nu"
}
if (which atuin | is-empty) {
    "" | save --force $"($nu.cache-dir)/atuin.nu"
} else {
    ^atuin init nu --disable-up-arrow | save --force $"($nu.cache-dir)/atuin.nu"
}
if (which zoxide | is-empty) {
    "" | save --force $"($nu.cache-dir)/zoxide.nu"
} else {
    ^zoxide init nushell | save --force $"($nu.cache-dir)/zoxide.nu"
}
if (which mise | is-empty) {
    "" | save --force $"($nu.cache-dir)/mise.nu"
} else {
    ^mise activate nu | save --force $"($nu.cache-dir)/mise.nu"
}

let kaizen = ($env.HOME | path join ".local/bin/kaizen")
if ($kaizen | path exists) and ($env.HOME | path join ".config/kaizen/config.toml" | path exists) {
    let custom = (^$kaizen env | complete)
    if $custom.exit_code == 0 {
        $custom.stdout | from json | load-env
    } else {
        print --stderr $custom.stderr
    }
}

let secrets_file = ($env.HOME | path join ".config/kaizen/secrets.env")
if ($secrets_file | path exists) {
    open --raw $secrets_file
    | lines
    | parse --regex '^(?<name>[A-Za-z_][A-Za-z0-9_]*)=(?<value>.*)$'
    | reduce --fold {} {|secret, secrets| $secrets | upsert $secret.name $secret.value }
    | load-env
}
