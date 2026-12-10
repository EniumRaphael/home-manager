{
  config,
  pkgs,
  lib,
  gpgFingerprint,
  ...
}:

let
  cfg = config.shell.enable;
in
{
  config = lib.mkIf cfg {

    home = {
      packages = with pkgs; [
        cowsay
        perl
        direnv
        eza
        gnupg
        pinentry-tty
        nix-output-monitor
        lolcat
        wget
        zoxide
        unzip
      ];
    };

    services = {
      gpg-agent = lib.mkIf (gpgFingerprint != null) {
        enable = true;
        enableSshSupport = true;
        pinentry.package = pkgs.pinentry-tty;
      };
      ssh-agent.enable = gpgFingerprint == null;
    };

    programs = {
      fzf = {
        enable = true;
        enableZshIntegration = true;
      };
      fastfetch = {
        enable = true;
      };
      zoxide = {
        enable = true;
      };
      direnv = {
        enable = true;
        silent = true;
        nix-direnv = {
          enable = true;
        };
      };
      bat = {
        enable = true;
        config.theme = "Catppuccin Mocha";
      };
      zsh = {
        enable = true;
        completionInit = ''
          autoload -U compinit
          compinit
        '';
        syntaxHighlighting.enable = true;
        autosuggestion.enable = true;
        historySubstringSearch.enable = true;
        history = {
          append = true;
          expireDuplicatesFirst = false;
          extended = false;
          findNoDups = true;
          ignoreAllDups = true;
          ignoreDups = true;
          ignoreSpace = true;
          path = "${config.home.homeDirectory}/.zsh_history";
          save = 5000;
          share = true;
          size = 5000;
        };
        enableCompletion = true;
        autocd = true;
        shellAliases = {
          "cls" = "clear";
          "vim" = "nvim";
          "nrs" = "sudo nixos-rebuild switch --flake /etc/nixos#$(hostname) |& nom";
          "hms" = "home-manager switch --flake ~/.config/home-manager#$(hostname) |& nom";
          "ls" = "eza -h --icons=always";
          "ll" = "ls -l";
          "l" = "ls -l";
          "la" = "ls -la";
          "vg" =
            "valgrind --leak-check=full --show-leak-kinds=all --trace-children=yes --track-fds=yes --track-origins=yes --show-reachable=yes";
          "ssh" = "TERM=xterm-256color ssh";
        };
        plugins = [
          {
            name = "fzf-tab";
            src = "${pkgs.zsh-fzf-tab}/share/fzf-tab";
          }
          {
            name = "nix-zsh-completions";
            src = "${pkgs.nix-zsh-completions}/share/zsh/plugins/nix";
          }
        ];
        envExtra = ''
          [ -f "$HOME/.zvars"  ] && source "$HOME/.zvars";
          [ -f "$HOME/.nix-profile/etc/profile.d/nix.sh" ]  && source "$HOME/.nix-profile/etc/profile.d/nix.sh"
          [ -f "$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh" ] && source "$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh"
          [ -e '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh' ] && source '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh'
          [ -f /etc/zshenv ] && source /etc/zshenv
        '';
        initContent = lib.mkMerge [
          (lib.mkAfter ''
            fzf_tab_preview() {
              if [[ -d $path ]]; then
                ${pkgs.eza}/bin/eza --icons=always --color=always "$1"
              else
                ${pkgs.bat}/bin/bat -p --color=always "$1"
              fi
            }
          '')
          (lib.mkAfter ''
            zstyle ':completion:*' list-colors "''${(s.:.)LS_COLORS}"
            zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
            zstyle ':completion:*' menu no

            bindkey '^R' fzf-history-widget
            bindkey '^[[1;5C' forward-word
            bindkey '^[[1;5D' backward-word
            bindkey '^[Oc' forward-word
            bindkey '^[Od' backward-word
            bindkey '^[[1;2D' beginning-of-line
            bindkey '^[[1;2C' end-of-line
            bindkey '^[[1;3D' beginning-of-line
            bindkey '^[[1;3C' end-of-line
            bindkey "\e[3;5~" kill-word
            bindkey '^H' backward-kill-word
            bindkey -r '^['

            autoload -Uz zmv
            autoload -U edit-command-line
            zle -N edit-command-line
            bindkey '^x^e' edit-command-line
          '')
        ];
        loginExtra = ''
          eval "$(${pkgs.direnv}/bin/direnv hook zsh)"
          eval "$(${pkgs.starship}/bin/starship init zsh)"
        '';
        sessionVariables = {
          PATH = "$HOME/.nix-profile/bin:$HOME/.local/bin:/Library/Developer/CommandLineTools/Library/PrivateFrameworks/LLDB.framework/Versions/A/Resources/debugserver:$PATH";
          MANPAGER = "/bin/sh -c 'col -bx | bat -l man --style=plain --paging=always'";
          MANROFFOPT = "-c";
          EDITOR = "nvim";
          FZF_CTRL_R_OPTS = "--layout reverse --bind='ctrl-y:execute-silent(echo -n {2..} | ${
            if pkgs.stdenv.hostPlatform.isDarwin then "pbcopy" else "${pkgs.wl-clipboard}/bin/wl-copy"
          })+abort' --header='Ctrl-Y pour copier'";
        };
      };
    };
  };
}
