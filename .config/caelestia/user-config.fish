# source ~/.config/fish/config.fish

abbr cat 'bat'
abbr gcfg 'git --git-dir=$HOME/Laboratory/studio --work-tree=$HOME'
abbr code 'nvim'

# Free up disk space: clear regenerable caches, pacman cache, journal
function clean-disk-space --description 'Free up disk space'
    df -h / | tail -1
    rm -rf ~/.cache/yay ~/.cache/node-gyp ~/.cache/ms-playwright ~/.cache/chromium-headless ~/.cache/google-chrome ~/.cache/jdtls
    npm cache clean --force 2>/dev/null
    sudo paccache -rk1
    sudo journalctl --vacuum-size=100M
    df -h / | tail -1
end
