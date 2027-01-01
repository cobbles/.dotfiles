#!/usr/bin/env bats
# Checks a machine after setup: bats tests/smoke.bats

@test "zsh starts without errors" {
    run script -qec "zsh -i -c 'exit 0'" /dev/null
    [ "$status" -eq 0 ]
    [ -z "$output" ]
}

@test "zsh plugins are loaded" {
    run zsh -i -c 'typeset -f _zsh_autosuggest_start >/dev/null && (( ${+ZSH_HIGHLIGHT_VERSION} ))'
    [ "$status" -eq 0 ]
}

@test "zsh prompt shows which machine this is" {
    run zsh -i -c 'print -P -- "$PROMPT"'
    [ "$status" -eq 0 ]
    [[ $output == *"$(hostname) "*➜* ]]
}

@test "tmux loads the dracula theme" {
    tmux -L bats -f ~/.tmux.conf new-session -d
    run tmux -L bats show -gv status-left
    tmux -L bats kill-server
    [[ $output == *'#[bg='* ]]
}

@test "nvim installs its plugins" {
    run nvim --headless "+Lazy! restore" +qa
    [ "$status" -eq 0 ]
}

@test "nvim starts without errors" {
    run nvim --headless +qa
    [ "$status" -eq 0 ]
    [[ $output != *Error* ]]
}

@test "nvim detects helm chart templates" {
    chart="$BATS_TEST_TMPDIR/chart"
    mkdir -p "$chart/templates"
    touch "$chart/Chart.yaml"
    printf 'kind: {{ .Values.kind }}\n' > "$chart/templates/deploy.yaml"
    # write to a file: on a fresh machine treesitter also prints parser downloads to stdout
    filetype="$BATS_TEST_TMPDIR/filetype"
    nvim --headless "$chart/templates/deploy.yaml" "+call writefile([&filetype], '$filetype')" +qa
    [ "$(cat "$filetype")" = "helm" ]
}

@test "configs link into this checkout" {
    repo=$(cd "$BATS_TEST_DIRNAME/.." && pwd)
    [ "$(readlink -f ~/.zshrc)" = "$repo/home/zsh/.zshrc" ]
    [ "$(readlink -f ~/.tmux.conf)" = "$repo/home/tmux/.tmux.conf" ]
    [ "$(readlink -f ~/.config/nvim)" = "$repo/home/nvim/.config/nvim" ]
    [ "$(readlink -f ~/.config/herdr/config.toml)" = "$repo/home/herdr/.config/herdr/config.toml" ]
    [ "$(readlink -f ~/.config/herdr/plugins/config/persiyanov.reviewr/config.toml)" = "$repo/home/herdr/.config/herdr/plugins/config/persiyanov.reviewr/config.toml" ]
    [ "$(readlink -f ~/.local/bin/t)" = "$repo/home/bin/.local/bin/t" ]
}

@test "~/.config and ~/.local are real directories" {
    [ ! -L ~/.config ]
    [ ! -L ~/.local ]
    [ ! -L ~/.local/bin ]
    # herdr installs plugins here, so it must not link back into the repo
    [ ! -L ~/.config/herdr/plugins ]
}

@test "t offers ~/work itself as a session option" {
    mkdir -p "$BATS_TEST_TMPDIR/home/personal" "$BATS_TEST_TMPDIR/home/work/project" "$BATS_TEST_TMPDIR/bin"
    printf '#!/bin/sh\ncat > "%s"\n' "$BATS_TEST_TMPDIR/choices" > "$BATS_TEST_TMPDIR/bin/fzf"
    chmod +x "$BATS_TEST_TMPDIR/bin/fzf"
    HOME="$BATS_TEST_TMPDIR/home" PATH="$BATS_TEST_TMPDIR/bin:$PATH" run ~/.local/bin/t
    [ "$status" -eq 0 ]
    grep -qx "$BATS_TEST_TMPDIR/home/work" "$BATS_TEST_TMPDIR/choices"
    grep -qx "$BATS_TEST_TMPDIR/home/work/project" "$BATS_TEST_TMPDIR/choices"
}

@test "herdr config is valid, puts tabs at the bottom and toggles reviewr with prefix+f" {
    command -v herdr > /dev/null || skip "herdr isn't installed"
    config="$BATS_TEST_DIRNAME/../home/herdr/.config/herdr/config.toml"
    run herdr config check
    [ "$status" -eq 0 ]
    grep -qx 'tab_bar_position = "bottom"' "$config"
    grep -A3 -x 'key = "prefix+f"' "$config" | grep -qx 'command = "persiyanov.reviewr.toggle"'
}

@test "reviewr opens as an overlay" {
    grep -qx 'toggle_placement = "overlay"' "$BATS_TEST_DIRNAME/../home/herdr/.config/herdr/plugins/config/persiyanov.reviewr/config.toml"
}

# a fake herdr that logs its calls and prints $1 for `herdr plugin list --json`
herdr_stub() {
    mkdir -p "$BATS_TEST_TMPDIR/bin"
    cat > "$BATS_TEST_TMPDIR/bin/herdr" << STUB
#!/bin/sh
echo "herdr \$*" >> "$BATS_TEST_TMPDIR/herdr-calls"
[ "\$1 \$2" = "plugin list" ] && echo '$1'
exit 0
STUB
    chmod +x "$BATS_TEST_TMPDIR/bin/herdr"
    touch "$BATS_TEST_TMPDIR/herdr-calls"
}

herdr_plugins="$BATS_TEST_DIRNAME/../home/bin/.local/bin/herdr-plugins"

@test "herdr-plugins installs reviewr at its pinned commit when it's missing" {
    herdr_stub '{"result":{"plugins":[]}}'
    PATH="$BATS_TEST_TMPDIR/bin:$PATH" run "$herdr_plugins"
    [ "$status" -eq 0 ]
    grep -qE '^herdr plugin install persiyanov/herdr-reviewr --ref [0-9a-f]{40} --yes$' "$BATS_TEST_TMPDIR/herdr-calls"
}

@test "herdr-plugins leaves reviewr alone when its pinned commit is installed" {
    commit=$(grep -oE '[0-9a-f]{40}' "$herdr_plugins")
    herdr_stub "{\"plugin_id\":\"persiyanov.reviewr\",\"resolved_commit\":\"$commit\"}"
    PATH="$BATS_TEST_TMPDIR/bin:$PATH" run "$herdr_plugins"
    [ "$status" -eq 0 ]
    ! grep -q 'plugin install' "$BATS_TEST_TMPDIR/herdr-calls"
}

@test "herdr-plugins reinstalls reviewr when another commit is installed" {
    herdr_stub '{"plugin_id":"persiyanov.reviewr","resolved_commit":"0000000000000000000000000000000000000000"}'
    PATH="$BATS_TEST_TMPDIR/bin:$PATH" run "$herdr_plugins"
    [ "$status" -eq 0 ]
    grep -qx 'herdr plugin uninstall persiyanov.reviewr' "$BATS_TEST_TMPDIR/herdr-calls"
    grep -q '^herdr plugin install persiyanov/herdr-reviewr ' "$BATS_TEST_TMPDIR/herdr-calls"
}
