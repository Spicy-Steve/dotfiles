if status is-interactive
    # Commands to run in interactive sessions can go here
    set fish_greeting ""
    if type -q cowsay
        cowsay -f stegosaurus "Cool Stegosaurus" \U0001F447
    else if type -q fastfetch
        fastfetch
    end


    # abbr
    abbr -a editfish "nvim ~/.config/fish/config.fish"
    
    # pacman
    abbr -a update "sudo pacman -Syu"
    abbr -a remove "sudo pacman -Rns"
    abbr -a search "pacman -Ss"
    abbr -a list "pacman -Qs"

    # git
    abbr -a gstat "git status"
    abbr -a gca "git commit -a"
    abbr -a gcm "git commit -m"
    abbr -a gcma "git commit -am"
    abbr -a gitget "git fetch && git pull"

    # apps
    abbr -a nv "nvim"
    abbr -a ff "fastfetch"
    abbr -a omp "oh-my-posh"
    abbr -a kw "kwrite"

    oh-my-posh init fish --config ~/.dotfiles/config/spicysteve.omp.json | source
end
