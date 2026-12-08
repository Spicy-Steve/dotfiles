if status is-interactive
    # Commands to run in interactive sessions can go here
    set fish_greeting ""
    cowsay -f stegosaurus "Cool Stegosaurus" \U0001F447

    # abbr
    abbr -a editfish "nvim ~/.config/fish/config.fish"

    abbr -a update "sudo pacman -Syu"
    abbr -a remove "sudo pacman -Rns"
    abbr -a search "pacman -Ss"

    abbr -a nv "nvim"
    abbr -a ff "fastfetch"
    abbr -a omp "oh-my-posh"

    oh-my-posh init fish --config ~/.dotfiles/config/spicysteve.omp.json | source
end
