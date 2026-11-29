#!/usr/bin/env bats
# Checks each NixOS machine's config evaluates (needs nix with flakes): bats tests/nixos.bats

setup() {
    flake="$BATS_TEST_DIRNAME/../nixos"
}

config() {
    nix eval --raw "$flake#nixosConfigurations.$1.config.$2"
}

@test "laptop config builds and is named laptop" {
    run config laptop system.build.toplevel.drvPath
    [ "$status" -eq 0 ]
    [ "$(config laptop networking.hostName)" = laptop ]
}

@test "desktop config builds and is named desktop" {
    grep -q hardwarePlaceholder "$flake/hosts/desktop/hardware-configuration.nix" &&
        skip "desktop still has the placeholder hardware config"
    run config desktop system.build.toplevel.drvPath
    [ "$status" -eq 0 ]
    [ "$(config desktop networking.hostName)" = desktop ]
}

@test "ly is the login manager" {
    [ "$(nix eval "$flake#nixosConfigurations.laptop.config.services.displayManager.ly.enable")" = true ]
    [ "$(nix eval "$flake#nixosConfigurations.desktop.config.services.displayManager.ly.enable")" = true ]
}

@test "helm and yaml language servers are installed" {
    packages=$(nix eval --json "$flake#nixosConfigurations.laptop.config.home-manager.users.tom.home.packages" --apply 'map (p: p.pname or p.name)')
    [[ $packages == *'"helm-ls"'* ]]
    [[ $packages == *'"yaml-language-server"'* ]]
}

@test "tailscale is enabled" {
    [ "$(nix eval "$flake#nixosConfigurations.laptop.config.services.tailscale.enable")" = true ]
    [ "$(nix eval "$flake#nixosConfigurations.desktop.config.services.tailscale.enable")" = true ]
}

@test "home-manager backs up files it would clobber instead of failing" {
    [ "$(config desktop home-manager.backupFileExtension)" = hm-bak ]
    [ "$(nix eval "$flake#nixosConfigurations.desktop.config.home-manager.overwriteBackup")" = true ]
}

@test "gh is installed and git knows who is committing" {
    packages=$(nix eval --json "$flake#nixosConfigurations.laptop.config.home-manager.users.tom.home.packages" --apply 'map (p: p.pname or p.name)')
    [[ $packages == *'"gh"'* ]]
    [ "$(config laptop home-manager.users.tom.programs.git.settings.user.name)" = "Tom Molloy" ]
    [ "$(config laptop home-manager.users.tom.programs.git.settings.user.email)" = cobbles@molloy.cloud ]
}

@test "herdr sessions can be reached from other machines over tailscale ssh" {
    packages=$(nix eval --json "$flake#nixosConfigurations.laptop.config.home-manager.users.tom.home.packages" --apply 'map (p: p.pname or p.name)')
    [[ $packages == *'"herdr"'* ]]
    [[ $(nix eval --json "$flake#nixosConfigurations.desktop.config.services.tailscale.extraSetFlags") == *'"--ssh"'* ]]
}

@test "the adwaita cursor theme is installed and sway uses it" {
    [ "$(config laptop home-manager.users.tom.home.pointerCursor.name)" = Adwaita ]
    [ "$(nix eval "$flake#nixosConfigurations.laptop.config.home-manager.users.tom.home.pointerCursor.package.pname")" = '"adwaita-icon-theme"' ]
    grep -q '^seat \* xcursor_theme Adwaita 24$' "$BATS_TEST_DIRNAME/../home/sway/.config/sway/config"
}

@test "mise is installed and activated in zsh" {
    packages=$(nix eval --json "$flake#nixosConfigurations.laptop.config.home-manager.users.tom.home.packages" --apply 'map (p: p.pname or p.name)')
    [[ $packages == *'"mise"'* ]]
    grep -q 'mise activate zsh' "$BATS_TEST_DIRNAME/../home/zsh/.zshrc"
}

@test "jq is installed" {
    packages=$(nix eval --json "$flake#nixosConfigurations.laptop.config.home-manager.users.tom.home.packages" --apply 'map (p: p.pname or p.name)')
    [[ $packages == *'"jq"'* ]]
}

@test "old boot entries are pruned so /boot doesn't fill up" {
    [ "$(nix eval "$flake#nixosConfigurations.laptop.config.boot.loader.systemd-boot.configurationLimit")" = 10 ]
}

@test "the nix store is garbage collected and deduplicated" {
    [ "$(nix eval "$flake#nixosConfigurations.laptop.config.nix.gc.automatic")" = true ]
    [ "$(nix eval --json "$flake#nixosConfigurations.laptop.config.nix.gc.dates")" = '["weekly"]' ]
    [ "$(config laptop nix.gc.options)" = "--delete-older-than 14d" ]
    [ "$(nix eval "$flake#nixosConfigurations.laptop.config.nix.settings.auto-optimise-store")" = true ]
}

@test "a machine with the placeholder hardware config refuses to build" {
    run nix eval --raw "$flake#nixosConfigurations.laptop" \
        --apply 'c: (c.extendModules { modules = [ { hardwarePlaceholder = true; } ]; }).config.system.build.toplevel.drvPath'
    [ "$status" -ne 0 ]
    [[ $output == *"nixos-generate-config"* ]]
}

@test "reviewr's config is linked from the dotfiles" {
    files=$(nix eval --json "$flake#nixosConfigurations.laptop.config.home-manager.users.tom.xdg.configFile" --apply builtins.attrNames)
    [[ $files == *'"herdr/plugins/config/persiyanov.reviewr/config.toml"'* ]]
}

@test "desktop doesn't wait for its TPM, which its firmware advertises but the kernel can't start" {
    [ "$(nix eval "$flake#nixosConfigurations.desktop.config.systemd.tpm2.enable")" = false ]
    [ "$(nix eval "$flake#nixosConfigurations.laptop.config.systemd.tpm2.enable")" = true ]
}
