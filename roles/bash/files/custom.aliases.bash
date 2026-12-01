# Custom aliases, loaded by bash-it after the enabled alias packs.
# Managed by dev-setup (roles/bash/files/custom.aliases.bash).
# Note: bash-it's `maven` and `git` alias packs already provide the common
# shortcuts (mci, mcp, mct, mdep, gs, ga, gc, gco, gl, gp, ...).
# Only additions that do not exist in those packs live here.

# ---------------------------------------------------------------- Maven
alias mvnq='mvn -q'                                    # quiet
alias mo='mvn -o'                                      # offline
alias mcv='mvn clean verify'
alias mcvnt='mvn clean verify -DskipTests'
alias mcist='mvn clean install -DskipTests'            # compile tests, don't run
alias mpnt='mvn package -DskipTests=true'
alias mdu='mvn versions:display-dependency-updates'
alias mpu='mvn versions:display-plugin-updates'
alias mda='mvn dependency:analyze'
alias mdsrc='mvn dependency:sources'

# Maven service plugin aliases
alias springrun='mvn spring-boot:run'
alias springstop='mvn spring-boot:stop'
alias jettyrun='mvn jetty:run'
alias quarkrun='mvn quarkus:dev'
alias microrun='mvn mn:run'

# Use the project's Maven wrapper when present, otherwise system mvn.
mw() {
	if [[ -x ./mvnw ]]; then ./mvnw "$@"; else mvn "$@"; fi
}

# Run one test class/method: mtest MyTest  |  mtest 'MyTest#method'
mtest() {
	mvn test -Dtest="${1:?usage: mtest TestClass[#method]}" -Dsurefire.failIfNoSpecifiedTests=false "${@:2}"
}

# ------------------------------------------------------------------ Git
alias glg='git log --graph --oneline --decorate --all'
alias gundo='git reset --soft HEAD~1'                  # undo last commit, keep changes staged
alias gamend='git commit --amend --no-edit'
alias gwip='git add -A && git commit --no-verify -m "WIP"'
alias gfp='git fetch --all --prune'
alias gsync='git pull --rebase --autostash'
alias gpfl='git push --force-with-lease'
alias groot='cd "$(git rev-parse --show-toplevel)"'

# Delete local branches already merged into the current branch
# (never deletes the current branch, main, master or develop).
gbclean() {
	git branch --merged | grep -Ev '^\*|^\s*(main|master|develop)\s*$' | xargs -r git branch -d
}

# ---------------------------------------------------------------- General
alias reload='exec "$SHELL" -l'
alias path='echo -e "${PATH//:/\\n}"'
alias ports='ss -tulpn'
alias myip='curl -fsS https://ifconfig.me; echo'
alias dfh='df -h -x tmpfs -x devtmpfs -x squashfs -x overlay'
alias duh='du -sh -- * .[!.]* 2>/dev/null | sort -h'
alias psg='ps aux | grep -v grep | grep -i'

# Brucey bonuses
alias gohome='cd $HOME'
alias work='cd $WORK'
alias personal='cd $PERSONAL'

# SSH hosts
alias aurora='ssh -p 6622 bruce@aurora.local'
